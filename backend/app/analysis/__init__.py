"""Measure multiport terminal power with ideal zero-volt current sensors."""
import hashlib
import math
import numpy as np
from ..audio_parts import reading, stimulus
from ..engine import cautions, deck, run_deck
from ..models import component


def instrument(c, base, extra_vectors=()):
    """Insert zero-volt terminal sensors into an already validated deck."""
    lines=['TAPE instrumented circuit']
    nodes=c.nodes()
    vectors=[f'v({n})' for n in nodes]
    indices={}
    for p in c.parts:
        k=p.id[0]
        if k in 'VI':
            source_line = next(line for line in base.splitlines() if line.startswith(p.id+' '))
            tag = p.id
            if k == 'I':
                internal = f'probe_{p.id.lower()}_a'
                if internal in nodes:
                    raise ValueError('Reserved sensor net '+internal)
                tag = f'Vmeter{p.id}a'
                lines.append(f'{tag} {p.a} {internal} 0')
                source_line = source_line.replace(f'{p.id} {p.a} ', f'{p.id} {internal} ', 1)
            lines.append(source_line)
            indices[p.id]=[len(vectors)+1]
            vectors.append(f'i({tag})')
            continue
        if k == 'G':
            lines.append(next(line for line in base.splitlines() if line.startswith(stimulus(p)[0]+' ')))
        copy=p.model_copy()
        indices[p.id]=[]
        if k == 'K':
            continue
        for pin in ('c' if k=='U' else p.pin_keys() if p.c else 'a'):
            internal=f'probe_{p.id.lower()}_{pin}'
            if internal in nodes:
                raise ValueError('Reserved sensor net '+internal)
            tag=f'Vmeter{p.id}{pin}'
            lines.append(f'{tag} {getattr(p,pin)} {internal} 0')
            setattr(copy,pin,internal)
            indices[p.id].append(len(vectors)+1)
            vectors.append(f'i({tag})')
        lines.extend(component(copy))
    save = 'save all '+' '.join(extra_vectors)+'\n' if extra_vectors else ''
    vectors.extend(extra_vectors)
    source='\n'.join(lines)+'\n.control\n'+save+base.split('.control\n')[1].split('wrdata')[0]+(
            'wrdata data '+' '.join(vectors)+'\nquit\n.endc\n.end\n')
    return source, indices


def bjt_region(part, volts, collector):
    """Region from the solved junction voltages. Polarity comes from the model family."""
    sign = -1 if 'pnp' in part.model.lower() else 1
    vbe = sign*(volts[part.b]-volts[part.c])
    vbc = sign*(volts[part.b]-volts[part.a])
    if abs(collector) < 1e-6:
        region = 'cutoff'
    elif vbe > 0 and vbc <= 0:
        region = 'active'
    elif vbe > 0:
        region = 'saturation'
    else:
        region = 'reverse'
    return dict(region=region, vbc_V=volts[part.b]-volts[part.a],
                region_basis='cutoff below 1 µA collector current; otherwise the sign of the '
                             'base-emitter and base-collector voltages')


def operating_point_details(c, probe, options, cancel=None):
    """Measure currents entering external terminals in a separate DC solve."""
    base = deck(c, 'op', probe, options)
    transistors = [p for p in c.parts if p.id[0] == 'Q']
    parameters = ('gm', 'gpi', 'go')
    vectors = [f'@{p.id.lower()}[{parameter}]' for p in transistors for parameter in parameters]
    source, indices = instrument(c, base, vectors)
    rows, log = run_deck(source, cancel)
    if len(rows) != 1:
        raise ValueError('Expected one operating point')
    row = rows[0]
    nodes = c.nodes()
    expected = 1 + len(nodes) + sum(len(value) for value in indices.values()) + len(vectors)
    if len(row) != expected:
        raise ValueError('Unexpected operating point instrumentation columns')
    volts = dict(zip(nodes, row[1:1+len(nodes)], strict=True))
    volts['0'] = 0.0
    parameter_start = expected-len(vectors)
    small_signal = {p.id: dict(zip(parameters, row[parameter_start+3*i:parameter_start+3*i+3], strict=True))
                    for i,p in enumerate(transistors)}
    details = {}
    for p in c.parts:
        if p.id[0] == 'K':
            details[p.id] = dict(available=False, reason='Connector has no internal conducting model')
            continue
        measured = [row[index] for index in indices[p.id]]
        if p.id[0] == 'U':
            currents = {'c': measured[0]}
            power = volts[p.c] * measured[0]
        elif p.c:
            currents = dict(zip(p.pin_keys(), measured, strict=True))
            power = sum(volts[getattr(p, pin)] * value for pin, value in currents.items())
        else:
            currents = {'a': measured[0], 'b': -measured[0]}
            power = (volts[p.a] - volts[p.b]) * measured[0]
        record = dict(available=True, terminal_A=currents, absorbed_W=power)
        if p.id[0] == 'N':
            shown = measured[0] if p.model.lower() == 'ammeter' else volts[p.a]-volts[p.b]
            record['reading'] = reading(p, shown)
        if p.id[0] == 'U':
            record['note'] = 'Ideal controlled source output power; input and supply behavior are not modelled'
        if p.id[0] == 'A':
            record['note'] = 'Generic behavioral amplifier; not a vendor power model'
        if p.id[0] == 'Q':
            record['vbe_V'] = volts[p.b]-volts[p.c]
            record['vce_V'] = volts[p.a]-volts[p.c]
            record['terminal_names'] = {'a':'collector', 'b':'base', 'c':'emitter'}
            record['small_signal_S'] = small_signal[p.id]
            record.update(bjt_region(p, volts, measured[0]))
        details[p.id] = record
    return dict(components=details, voltages=volts, netlist=source,
                sha256=hashlib.sha256(source.encode()).hexdigest(), log=log)


def measure(c, mode, probe, options=None, cancel=None):
    options = options or {}
    c.validate_network()
    if probe not in c.nodes():
        raise ValueError('Choose an output node')
    if mode == 'zout':
        source = deck(c,'ac',probe,options).replace(' AC 1\n',' AC 0\n')
        source = source.replace('.control\n',f'Itestport 0 {probe} AC 1\n.control\n')
        rows, log = run_deck(source,cancel)
        if len(rows)<2:
            raise ValueError('Incomplete output impedance sweep')
        return dict(mode=mode,probe=probe,rows=[[f,math.hypot(a,b),math.degrees(math.atan2(b,a))]
                    for f,a,b in rows],log=log,netlist=source,sha256=hashlib.sha256(source.encode()).hexdigest())
    # Generate the validated source waveforms, keeping every bias source.
    base = deck(c,'tran',probe,options)
    # Every terminal is sampled at every step: large circuits get fewer steps.
    steps = min(20000, 2_560_000//max(1,len(c.parts)))
    if float(options.get('stop',.01))/float(options.get('maxstep',2e-6))>steps:
        raise ValueError(f'Power analysis of this circuit is limited to {steps} requested steps')
    nodes=c.nodes()
    source, indices = instrument(c, base)
    rows,log=run_deck(source,cancel)
    a=np.asarray(rows)
    t=a[:,0]
    if not math.isclose(t[-1],float(options.get('stop',.01)),rel_tol=1e-8) or len(t)<2:
        raise ValueError('Incomplete power transient')
    dt=np.diff(t)
    def integral(y):
        return np.r_[0.,np.cumsum((y[1:]+y[:-1])*.5*dt)]
    def avg(y):
        return float(integral(y)[-1]/(t[-1]-t[0]))
    volts={n:a[:,j+1] for j,n in enumerate(nodes)}
    volts['0']=np.zeros_like(t)
    supplied=np.zeros_like(t)
    absorbed=np.zeros_like(t)
    stats={}
    warnings=[]
    current={}
    curves={}
    for p in c.parts:
        k=p.id[0]
        if k == 'K':
            terminal_voltages = np.stack([volts[n] for n in p.pins()], axis=1)
            peak = float((terminal_voltages.max(axis=1)-terminal_voltages.min(axis=1)).max())
            stats[p.id] = dict(mean_W=0.,peak_W=0.,energy_J=0.,peak_V=peak,peak_A=0.,rms_A=0.)
            curves[p.id] = np.zeros_like(t)
            if p.volts and peak > p.volts:
                warnings.append(f'{p.id} peak_V exceeds entered {p.volts} volts')
            warnings.append(f'{p.id}: connector current is unmodelled; external conductor ratings require bench verification')
            continue
        i=a[:,indices[p.id][0]]
        v=volts[p.a]-volts[p.b]
        power=v*i
        if k=='U':
            v=volts[p.c]
            power=v*i
        elif p.c:
            currents = a[:,indices[p.id]]
            terminals = np.stack([volts[n] for n in p.pins()], axis=1)
            power = np.sum(terminals*currents, axis=1)
        if k == 'A':
            warnings.append(f'{p.id}: ideal behavioral amplifier output and supply currents do not establish vendor power fidelity')
        if k in 'VI':
            supplied-=power
            current[p.id]=-avg(i)
        else:
            absorbed+=power
        curves[p.id]=power
        peak_v = float(abs(v).max())
        peak_i = float(abs(i).max())
        rms_i = math.sqrt(avg(i*i))
        if p.c and k != 'U':
            # Entered generic ratings are conservatively applied to every
            # terminal pair and branch, including the emitter/wiper/return.
            peak_v = float((terminals.max(axis=1)-terminals.min(axis=1)).max())
            peak_i = float(np.abs(currents).max())
            rms_i = max(math.sqrt(avg(branch*branch)) for branch in currents.T)
        terminal_peaks = ({key: float(np.abs(branch).max())
                           for key,branch in zip(p.pin_keys(),currents.T,strict=True)}
                          if p.c and k != 'U'
                          else {'c':peak_i} if k == 'U' else {'a':peak_i,'b':peak_i})
        s=stats[p.id]=dict(mean_W=avg(power),peak_W=float(power.max()),energy_J=float(integral(power)[-1]),
                           peak_V=peak_v,peak_A=peak_i,rms_A=rms_i,
                           terminal_peak_A=terminal_peaks)
        if k == 'N':
            shown = i if p.model.lower() == 'ammeter' else v
            mean = avg(shown)
            s['reading'] = reading(p, mean, math.sqrt(avg(shown*shown)), avg(abs(shown-mean)))
        if k in 'LC':
            stored=.5*p.value*(v*v if k=='C' else i*i)
            s.update(final_stored_J=float(stored[-1]),delta_stored_J=float(stored[-1]-stored[0]))
        if k == 'F':
            lp = p.value
            ls = lp*p.turns_ratio**2
            mutual = p.coupling*math.sqrt(lp*ls)
            primary,secondary = currents[:,0],currents[:,2]
            stored = .5*lp*primary**2 + .5*ls*secondary**2 + mutual*primary*secondary
            heat = p.primary_ohms*primary**2+p.secondary_ohms*secondary**2
            s.update(final_stored_J=float(stored[-1]),delta_stored_J=float(stored[-1]-stored[0]),
                     dissipated_J=float(integral(heat)[-1]))
        if k in 'RP':
            s['dissipated_J']=s['energy_J']
        for field,quantity in [('watts','mean_W'),('volts','peak_V'),('amps','peak_A')]:
            limit=getattr(p,field)
            if limit and s[quantity]>limit:
                warnings.append(f'{p.id} {quantity} exceeds entered {limit} {field}')
    out=volts[probe]
    rms=math.sqrt(avg(out*out))
    peak=float(abs(out).max())
    metrics=dict(supplied_W=avg(supplied),absorbed_W=avg(absorbed),peak_W=float(supplied.max()),
                 energy_J=float(integral(supplied)[-1]),balance_W=avg(supplied-absorbed),
                 rms_V=rms,peak_V=peak,crest=peak/rms if rms else None)
    if options.get('load'):
        load=options['load']
        if load not in stats or not load.startswith('R') or metrics['supplied_W']<=0:
            raise ValueError('Choose a resistive load and positive net input power')
        metrics['efficiency']=stats[load]['mean_W']/metrics['supplied_W']
    if 'capacity_mAh' in options:
        cap=float(options['capacity_mAh'])
        drain=current.get(options.get('battery'),0)
        if not math.isfinite(cap) or cap<=0 or drain<=0:
            raise ValueError('Choose a discharging voltage supply and positive capacity')
        metrics['ideal_hours']=cap/(1000*drain)
    curve=curves[options['part']] if options.get('part') else supplied
    if mode=='energy':
        curve=integral(curve)
    if mode=='headroom':
        lo,hi=float(options['low']),float(options['high'])
        if not math.isfinite(hi-lo) or hi<=lo:
            raise ValueError('Enter low and high voltage bounds')
        curve=np.minimum(out-lo,hi-out)
        metrics['minimum_margin_V']=float(curve.min())
    return dict(mode=mode,probe=probe,rows=np.column_stack((t,curve)).tolist(),metrics=metrics,
                components=stats,source_A=current,warnings=warnings+cautions(log),netlist=source,
                sha256=hashlib.sha256(source.encode()).hexdigest(),log=log)
