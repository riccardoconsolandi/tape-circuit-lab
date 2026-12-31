"""Whitelisted SPICE cards. Never interpolate untrusted SPICE text into a deck."""
import math
import re
from . import ics
from .model_text import SCALE, parameters  # noqa: F401
from . import spice_import, tubes

# Numerical DC parameter subsets from E. Hellen's UNCG teaching examples.
# No third-party model file included. No assertion of vendor validation.
SOURCE = 'https://home.uncg.edu/~ehhellen/spice_stuff.html'
DC = {
    '2n3904': 'is=6.734e-15 bf=416.4 vaf=74.03 ikf=.06678 ne=1.259 ise=6.734e-15 br=.7371',
    '2n2222': 'is=14.34e-15 bf=255.9 vaf=74.03 ikf=.2847 ne=1.307 ise=14.34e-15 br=6.092',
}
# Illustrative parameters chosen to show the typical behaviour of each type.
# They describe no manufacturer's device.
GENERIC_SOURCE = 'TAPE Circuit Lab illustrative parameters, not a commercial device'
GENERIC = {
    'D': {
        'zener-5v1': 'd(is=1e-14 rs=5 bv=5.1 ibv=5e-3)',
        'led-red': 'd(is=1e-20 n=1.8 rs=3 eg=1.9)',
        'schottky': 'd(is=1e-7 n=1.05 rs=.5 eg=.69 xti=2)',
        'germanium': 'd(is=2e-7 n=1.3 rs=7 eg=.67)',
        'silicon-signal': 'd(is=2.5e-9 n=1.75 rs=.6 cjo=4e-12 tt=6e-9)',
        'rectifier': 'd(is=4e-9 n=1.8 rs=.05 cjo=25e-12 tt=5e-6)',
        'schottky-power': 'd(is=1e-5 n=1.05 rs=.1 eg=.69 xti=2 cjo=150e-12)',
        'varicap': 'd(is=1e-14 rs=1 cjo=45e-12 vj=.75 m=.5)',
        'zener-3v3': 'd(is=1e-14 rs=5 bv=3.3 ibv=5e-3)',
        'zener-4v7': 'd(is=1e-14 rs=5 bv=4.7 ibv=5e-3)',
        'zener-6v2': 'd(is=1e-14 rs=5 bv=6.2 ibv=5e-3)',
        'zener-9v1': 'd(is=1e-14 rs=5 bv=9.1 ibv=5e-3)',
        'zener-12v': 'd(is=1e-14 rs=5 bv=12 ibv=5e-3)',
        'zener-15v': 'd(is=1e-14 rs=5 bv=15 ibv=5e-3)',
        'zener-24v': 'd(is=1e-14 rs=5 bv=24 ibv=5e-3)',
        'led-infrared': 'd(is=2.1e-15 n=1.5 rs=2 eg=1.4)',
        'led-orange': 'd(is=5e-21 n=1.8 rs=4 eg=2)',
        'led-yellow': 'd(is=3.1e-21 n=2 rs=8 eg=2.1)',
        'led-green': 'd(is=3.1e-21 n=2 rs=8 eg=2.2)',
        'led-blue': 'd(is=1.4e-22 n=2.5 rs=10 eg=2.7)',
        'led-white': 'd(is=1.4e-22 n=2.5 rs=10 eg=2.7)',
    },
    'Q': {
        'germanium-pnp': 'pnp(is=1e-8 bf=80 vaf=40 eg=.67)',
        'germanium-npn': 'npn(is=1e-8 bf=80 vaf=40 eg=.67)',
    },
}
FAMILIES = {'Q': ('npn','pnp'), 'D': ('d',), 'J': ('njf','pjf'), 'M': ('nmos','pmos')}
PARAMS = {
    'D': 'is n rs cjo vj m tt bv ibv eg xti ikf fc kf af',
    'Q': 'is bf br nf nr ne vaf ikf ise rc re rb cje cjc tf tr xti eg '
         'nc isc var ikr irb rbm vje mje vjc mjc xcjc xtf vtf itf ptf cjs vjs mjs xtb kf af fc',
    'J': 'vto beta lambda rd rs cgs cgd is pb b fc kf af',
    'M': 'vto kp lambda gamma phi rd rs cbd cbs cgso cgdo is pb cgbo cj mj cjsw mjsw js fc kf af',
}
SWITCH_POLES = {'spst':1,'spdt':1,'dpdt':2,'3pdt':3}
# Rotary selectors: one pole, one common (terminal a) and this many positions.
ROTARY = {'rotary4':4,'rotary6':6,'rotary12':12}
OPEN_CONTACT_OHMS = 1e12
PENTODE_PLATE_FARADS = 10e-12
def card(part):
    kind = part.id[0]
    families = FAMILIES[kind]
    name = part.model.strip().lower() or families[0]
    if kind == 'D' and tubes.family(name) == 'tubediode':
        tubes.numbers(part.id, name)
        return name
    if name in families:
        return name
    if name in GENERIC.get(kind, {}):
        return GENERIC[kind][name]
    if kind == 'Q' and name in DC:
        return 'npn(' + DC[name] + ')'
    match = re.fullmatch(r'\.model\s+[\w.-]+\s+([a-z]+)\s*\(([^()]+)\)',name,re.ASCII)
    if not match or match[1] not in families or not part.provenance.strip():
        raise ValueError('Unknown model or missing source. Use .model NAME TYPE(key=value ...) with provenance')
    params = parameters(match[2], PARAMS[kind].split())
    return match[1]+'('+' '.join(f'{k}={v:.17g}' for k,v in params.items())+')'


def switch_contacts(part):
    '''Resistive quasi-static contact state. Open paths retain 1 TΩ numerically.'''
    kind = part.model.lower() or 'spst'
    if kind in ROTARY:
        # The position runs from 0, the first contact, to 1, the last one.
        chosen = round(part.position*(ROTARY[kind]-1))
        common, *ways = part.pins()
        return [(n+1,common,way,part.value if n==chosen else OPEN_CONTACT_OHMS)
                for n,way in enumerate(ways)]
    on = part.position >= .5
    terminals = part.pins()
    if kind == 'spst':
        return [(1,*terminals,part.value if on else OPEN_CONTACT_OHMS)]
    contacts = []
    for pole in range(SWITCH_POLES[kind]):
        common,left,right = terminals[3*pole:3*pole+3]
        contacts.extend(((2*pole+1,common,left,OPEN_CONTACT_OHMS if on else part.value),
                         (2*pole+2,common,right,part.value if on else OPEN_CONTACT_OHMS)))
    return contacts


def dual_opamp(part):
    '''Generic DC/audio teaching model with explicit supplies (not a vendor model).

    Conventional dual DIP numbering: OUT1,-IN1,+IN1,V-,+IN2,-IN2,OUT2,V+.
    1 GΩ input bias paths, 1 MΩ idle rail resistance, 100 Ω output resistance.
    The two behavioral current stages source/sink from the actual rails.
    No frequency compensation, current limit, input range, slew or vendor fit.
    '''
    h, d, stages = ics.layout_nets(part)
    ref = part.id
    gain = f'{part.value:.17g}'
    lines = [f'R{ref}idle {h} {d} 1Meg']
    lines += [f'R{ref}nc{n} {node} {d} 1Gig' for n,node in
              enumerate((part.pins()[i] for i in ics.layout(part)['spare']),1) if node != d]
    for n,(out,minus,plus) in enumerate(stages,1):
        for j,node in enumerate((minus,plus),1):
            if node != d:
                lines.append(f'R{ref}in{n}{j} {node} {d} 1Gig')
        # Differential transconductance establishes the small-signal gain.
        # Apply rail limiting at the OUTPUT (monotonic equation under
        # feedback), avoiding hard clipping of the high-gain input expression.
        command = (f'(({gain}*v({plus},{minus})+v({h},{d})/2-v({out},{d}))/100'
                   f'-1e6*max(v({out},{h}),0)+1e6*max(v({d},{out}),0))')
        # Smooth complementary current splitting; the tiny cross-current
        # removes the non-differentiability at zero for AC linearization.
        magnitude = f'sqrt(({command})^2+1e-18)'
        if out != h:
            lines.append(f'B{ref}up{n} {h} {out} I=({command}+{magnitude})/2')
        if out != d:
            lines.append(f'B{ref}down{n} {out} {d} I=({magnitude}-{command})/2')
    return lines


def transformer(part):
    '''Generic coupled inductors with positive series copper resistances.'''
    lp = part.value
    ls = lp*part.turns_ratio**2
    if not math.isfinite(ls):
        raise ValueError('Transformer secondary inductance exceeds numerical range')
    name = 'transformer'+part.id
    return [f'.subckt {name} pa pb sa sb',
            f'Rpri pa p_int {part.primary_ohms:.17g}',
            f'Rsec sa s_int {part.secondary_ohms:.17g}',
            f'Lpri p_int pb {lp:.17g}', f'Lsec s_int sb {ls:.17g}',
            f'Kcouple Lpri Lsec {part.coupling:.17g}', f'.ends {name}',
            f'X{part.id} ' + ' '.join(part.pins()) + f' {name}']


def heater_tube(part):
    '''Idealized virtual tube and constant-resistance hot heater only.

    Dual triode uses conventional Noval numbering; 42 Ω per heater half
    approximates the documented 6.3 V/0.3 A or 12.6 V/0.15 A heater.
    Generic pentode uses explicit p,g1,g2,g3,k,h1,h2 (not a vendor pinout),
    suppressor tied to cathode. Plate/screen laws illustrate control and
    saturation only. No warmup, grid current or fitted parameters.
    The pentode has a 10 pF plate-to-cathode capacitance, an illustrative
    order of magnitude for the anode with its socket and wiring. Its plate is
    nearly a current source: without it, an inductive load has no finite
    voltage at a signal edge and transient analysis cannot converge.
    '''
    name = 'heatedtube'+part.id
    scale = f'{part.value:.17g}'
    if part.model.lower() == 'pentode':  # A fitted card goes through tubes.netlist.
        resistance = part.heater_ohms or 10.
        control = 'pow(max(v(g1,k)+v(g2,k)/20,0),1.5)'
        # Positive voltage and control dependence, approximate plateau.
        lines = [f'.subckt {name} p g1 g2 g3 k h1 h2',
                 f'Bplate p k I={scale}*0.001*{control}*tanh(max(v(p,k),0)/20)',
                 f'Cplate p k {PENTODE_PLATE_FARADS:.17g}',
                 f'Bscreen g2 k I={scale}*0.0001*{control}',
                 f'Rheater h1 h2 {resistance:.17g}']
    else:
        resistance = part.heater_ohms or 42.
        lines = [f'.subckt {name} p1 g1 k1 h1 h2 p2 g2 k2 ht',
                 f'Bplate1 p1 k1 I={scale}*0.001*pow(max(v(g1,k1)+v(p1,k1)/100,0),1.5)',
                 f'Bplate2 p2 k2 I={scale}*0.001*pow(max(v(g2,k2)+v(p2,k2)/100,0),1.5)',
                 f'Rheater1 h1 ht {resistance:.17g}',f'Rheater2 h2 ht {resistance:.17g}']
    return lines+[f'.ends {name}',f'X{part.id} '+' '.join(part.pins())+f' {name}']


def component(part):
    k, i = part.id[0], part.id
    a,b,c = part.a,part.b,part.c
    v = f'{part.value:.17g}'
    if k in 'YGN':
        from .audio_parts import component as audio_component
        return audio_component(part)
    if k == 'F':
        return transformer(part)
    if k in 'HTD' and tubes.family(part.model):
        return tubes.netlist(part)
    if k == 'H':
        return heater_tube(part)
    if k == 'A':
        if ics.opamp_parameters(part.model):
            return ics.opamp(part)
        return ics.tl072(part) if part.model.strip().lower() == 'tl072' else dual_opamp(part)
    if k == 'W':
        name = part.model.strip().lower()
        if ics.chips.base(name) in ics.chips.CATALOG:
            return ics.chips.netlist(part)
        return {'that2180': ics.that2180, 'lm3914': ics.lm3914}[name](part)
    if k == 'S':
        # An open contact keeps a huge resistance for the solver only: it is a gap, which makes no noise.
        return [f'R{i}contact{n} {a} {b} {r:.17g}'+(' noisy=0' if r >= OPEN_CONTACT_OHMS else '')
                for n,a,b,r in switch_contacts(part) if a != b]
    if k == 'K':
        # No source, load or path is implicit in a panel connector.
        return []
    if k == 'X':
        return subcircuit(part)[0]
    if k in FAMILIES:
        nodes = {'D':f'{a} {b}', 'M':f'{a} {b} {c} {c}'}.get(k,f'{a} {b} {c}')
        return [f'.model mod{i} {card(part)}', f'{i} {nodes} mod{i} m={v}']
    if k == 'P':
        position = part.position
        if part.law != 'linear':
            from .taper import taper
            position = taper(position,part.law)
        return [f'R{i}a {a} {c} {max(1e-6,part.value*position):.17g}',
                f'R{i}b {c} {b} {max(1e-6,part.value*(1-position)):.17g}']
    if k == 'U':
        return [f'E{i} {c} 0 {a} {b} {v}']
    if k == 'T':
        # Idealized 3/2 power law, mu=100. No grid current or parasitics.
        return [f'.subckt tube{i} p g k',
                f'Bplate p k I={v}*0.001*pow(max(v(g,k)+v(p,k)/100,0),1.5)',
                f'.ends tube{i}', f'X{i} {a} {b} {c} tube{i}']
    return [f'{i} {a} {b} {v}']


def subcircuit(part):
    """Compile a flat three-terminal RLC/VCVS macro and its DC connectivity."""
    if not part.provenance.strip() or part.value != 1:
        raise ValueError('Provide subcircuit provenance and set value to 1')
    lines = [s.lower().split() for s in part.model.splitlines() if s.strip()]
    # The plain three terminal macro of R, L, C and E keeps its strict rules; the rest is an imported one.
    if (lines and len(lines[0]) > 1 and lines[0][0] == '.subckt'
            and (len(lines[0]) != 5 or any(row[0][0] not in 'rlce.+*' for row in lines[1:-1]))):
        return spice_import.compile_model(part)
    if not 3 <= len(lines) <= 66 or len(lines[0]) != 5 or lines[0][0] != '.subckt':
        raise ValueError('Expected .subckt name pin1 pin2 pin3 and 1–64 elements')
    _, name, *pins = lines[0]
    if lines[-1] not in (['.ends'],['.ends',name]) or len(set(pins+['0']))!=4:
        raise ValueError('Invalid subcircuit pins or terminator')
    if not all(re.fullmatch('[a-z0-9_]{1,31}',n) for n in pins+[name]):
        raise ValueError('Invalid subcircuit names')
    local = dict(zip(pins,part.pins()))
    local['0'] = '0'
    ident = 'macro'+part.id
    deck = [f'.subckt {ident} '+ ' '.join(pins)]
    ids, used, edges = set(),set(),[]
    for element,*fields in lines[1:-1]:
        k = element[0]
        if (element in ids or not re.fullmatch('[rlce][a-z0-9_]{1,31}',element)
                or len(fields) != (5 if k == 'e' else 3)):
            raise ValueError('Only unique R, L, C and E elements accepted')
        ids.add(element)
        nodes = fields[:-1]
        if not all(re.fullmatch('[a-z0-9_]{1,31}',n) for n in nodes):
            raise ValueError('Invalid internal node')
        used.update(nodes)
        v = float(fields[-1])
        if not math.isfinite(v) or (k != 'e' and v <= 0):
            raise ValueError('Invalid subcircuit value (use SI decimal or exponent)')
        deck.append(' '.join([element,*nodes,f'{v:.17g}']))
        if k != 'c':
            edges.append({local.get(n,part.id+':'+n) for n in nodes[:2]})
    if not set(pins)<=used:
        raise ValueError('Unused external terminal')
    deck.extend([f'.ends {ident}',part.id+' '+' '.join(part.pins())+' '+ident])
    return deck,edges
