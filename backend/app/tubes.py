"""Valves with numbers fitted to the plate curves of a datasheet (see library/components).

koren(...) is one triode on a T part, koren2(...) both sections of a dual triode on an H part,
korenp(...) a pentode or beam tetrode on an H part, tubediode(k= n=) one plate of a vacuum
rectifier on a D part. No grid current, emission spread, warm-up or microphony. A pentode fit
holds near the screen voltage of its curves. Outside the fitted ranges nothing is verified.
"""
import re

_TRIODE = dict(mu=(1, 500), ex=(.5, 3), kg1=(1, 1e6), kp=(1, 1e4), kvb=(0, 1e7),
               cgp=(0, 1e-9), cin=(0, 1e-9), cout=(0, 1e-9))
_CARDS = {'koren': _TRIODE, 'koren2': _TRIODE, 'korenp': dict(_TRIODE, kg2=(1, 1e8)),
          'tubediode': dict(k=(1e-7, 1), n=(.5, 4))}


def family(model):
    name = model.strip().lower().partition('(')[0]
    return name if name in _CARDS and '(' in model else ''


def is_pentode(model):
    return model.strip().lower() == 'pentode' or family(model) == 'korenp'


def base(model):
    """The virtual tube a card stands for: the body and the pins are those."""
    return {'koren2': 'dual-triode', 'korenp': 'pentode'}.get(family(model), model.strip().lower())


def numbers(ref, model):
    name = family(model)
    found = re.fullmatch(r'\w+\(([^()]*)\)', model.strip().lower())
    pairs = [item.partition('=') for item in found[1].split()] if found else []
    limits = _CARDS.get(name, {})
    try:
        values = {key: float(value) for key, _, value in pairs}
    except ValueError:
        values = {}
    if len(pairs) != len(limits) or set(values) != set(limits) or not all(
            low <= values[key] <= high for key, (low, high) in limits.items()):
        raise ValueError(f'{ref}: expected {name}({" ".join(k + "=" for k in limits)}) with values in range')
    return values


def _softplus(x):
    # ln(1+exp(x)) without overflow.
    return f'(ln(1+exp(min({x},50)))+max(({x})-50,0))'


def _triode(n, plate, grid, cathode, d):
    va, vg = f'max(v({plate},{cathode}),0)', f'v({grid},{cathode})'
    inside = f'{d["kp"]:.17g}*(1/{d["mu"]:.17g}+{vg}/sqrt({d["kvb"]:.17g}+{va}*{va}+1e-9))'
    e1 = f'({va}/{d["kp"]:.17g})*{_softplus(inside)}'
    return [f'Bplate{n} {plate} {cathode} I=2*pow(max({e1},0),{d["ex"]:.17g})/{d["kg1"]:.17g}',
            *_capacitors(n, plate, grid, cathode, d)]


def _capacitors(n, plate, grid, cathode, d):
    return [f'C{key}{n} {a} {b} {d[key]:.17g}' for key, a, b in
            (('cgp', grid, plate), ('cin', grid, cathode), ('cout', plate, cathode)) if d[key]]


def netlist(part):
    name, d = family(part.model), numbers(part.id, part.model)
    ref, v = part.id, f'{part.value:.17g}'
    if name == 'tubediode':
        return [f'Btube{ref} {part.a} {part.b} I={d["k"]:.17g}*pow(max(v({part.a},{part.b}),0),{d["n"]:.17g})*{v}']
    sub = 'valve' + ref
    if name == 'koren':
        lines = [f'.subckt {sub} p g k', *_triode(1, 'p', 'g', 'k', d)]
    elif name == 'koren2':
        heater = part.heater_ohms or 42.
        lines = [f'.subckt {sub} p1 g1 k1 h1 h2 p2 g2 k2 ht', *_triode(1, 'p1', 'g1', 'k1', d),
                 *_triode(2, 'p2', 'g2', 'k2', d), f'Rheater1 h1 ht {heater:.17g}', f'Rheater2 h2 ht {heater:.17g}']
    else:
        screen = 'max(v(g2,k),1m)'
        e1 = (f'({screen}/{d["kp"]:.17g})*'
              + _softplus(f'{d["kp"]:.17g}*(1/{d["mu"]:.17g}+v(g1,k)/{screen})'))
        knee = f'atan(max(v(p,k),0)/{max(d["kvb"], 1e-3):.17g})'
        lines = [f'.subckt {sub} p g1 g2 g3 k h1 h2',
                 f'Bplate p k I=2*pow(max({e1},0),{d["ex"]:.17g})/{d["kg1"]:.17g}*{knee}',
                 f'Bscreen g2 k I=pow(max({screen}/{d["mu"]:.17g}+v(g1,k),0),1.5)/{d["kg2"]:.17g}',
                 *_capacitors(1, 'p', 'g1', 'k', d), 'Rg3 g3 k 1G',
                 f'Rheater h1 h2 {part.heater_ohms or 10.:.17g}']
    if part.value != 1:
        lines = [line.replace('I=', f'I={v}*', 1) if line.startswith('B') else line for line in lines]
    return lines + [f'.ends {sub}', f'X{ref} ' + ' '.join(part.pins()) + f' {sub}']
