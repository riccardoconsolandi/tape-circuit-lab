"""SPICE libraries of the person: parsed, converted and bundled, never taken as they are.

A file comes from outside. Only element lines of known kinds and the directives .subckt, .model,
.param and .func get into a circuit; an .include is looked for among the files the person gave,
never on the disk. The same rules run again every time a stored model is compiled.
"""
import re

MAX_PINS = 18
MAX_LINES = 4000
MAX_MODEL = 65536
# R C L K, sources, controlled and behavioural sources, semiconductors, switches, lines, instances.
ELEMENTS = 'rclkvieghfbdqjmxswt'
MODEL_TYPES = 'd npn pnp njf pjf nmos pmos vdmos sw csw r c l'.split()
_NODE_MODELS = 'dqjmsw'
_ENCRYPTED = ('$cdnencstart', '<binary file>', 'ltspice encrypted', 'begin pspice encrypted', 'pspice encrypted',
              '.protect', '$encrypt', '**$encrypted_lib')
_UNSAFE = re.compile(r'["`\\]|\b(file|filename|input_file|wavefile|pwlfile|shell|system)\b\s*[=(]')
_NAME = re.compile(r'[a-z0-9_+\-.#$/!]{1,48}')


class Refused(ValueError):
    pass


def encrypted(text):
    low = text.lower()
    strange = sum(1 for c in text[:20000] if ord(c) < 32 and c not in '\t\r\n\f')
    return strange > 20 or any(mark in low for mark in _ENCRYPTED) or bool(re.search(r'^\s*\.prot\b', low, re.M))


def lines_of(text):
    """Logical lines in lower case, without comments."""
    joined = []
    for raw in text.replace('\u00b5', 'u').replace('\u03bc', 'u').splitlines():
        line = re.split(r';|\s\$\s|//\s', raw, maxsplit=1)[0].strip().lower()
        if not line or line.startswith(('*', '$')):
            continue
        if line.startswith('+'):
            if joined:
                joined[-1] += ' ' + line[1:].strip()
        else:
            joined.append(line)
    return joined


class Scope:
    def __init__(self, name='', pins=(), header=''):
        self.name, self.pins, self.header = name, list(pins), header
        self.body, self.params, self.models, self.subckts, self.problems = [], [], {}, {}, []


def _header(line):
    words = line.split()
    if len(words) < 3:
        raise Refused('Subcircuit without pins')
    pins = []
    for word in words[2:]:
        if '=' in word or word.endswith(':'):
            break
        pins.append(word)
    return Scope(words[1], pins, ' '.join(words[2+len(pins):]))


def parse(main, files=None):
    """Definitions of a file and of the given files it includes."""
    files = {re.split(r'[/\\]', k)[-1].lower(): v for k, v in (files or {}).items()}
    top = Scope()
    top.missing, top.ignored, seen = [], {}, set()

    def ignore(word):
        top.ignored[word] = top.ignored.get(word, 0) + 1

    def walk(text, depth):
        if encrypted(text):
            raise Refused('This model file is encrypted or protected: it cannot be used')
        stack, control = [top], False
        lines = lines_of(text)
        if len(lines) > 100_000:
            raise Refused('Model file has too many lines')
        for line in lines:
            word, scope = line.split()[0], stack[-1]
            if control:
                control = word != '.endc'
            elif word == '.control':
                # Only a closed block is skipped whole; a stray line is just ignored.
                control = '.endc' in lines
                ignore(word)
            elif word == '.subckt':
                if len(stack) > 8:
                    raise Refused('Subcircuits nested too deeply')
                stack.append(_header(line))
            elif word == '.ends':
                if len(stack) > 1:
                    done = stack.pop()
                    stack[-1].subckts[done.name] = done
            elif word == '.model':
                words = line.split()
                scope.models[words[1].split('(')[0] if len(words) > 1 else '?'] = line
            elif word in ('.param', '.func'):
                scope.params.append(line)
            elif word in ('.include', '.inc', '.lib'):
                rest = line.split(None, 1)[1].strip() if len(line.split()) > 1 else ''
                quoted = re.match(r'["\']([^"\']+)["\']', rest)
                target = quoted[1] if quoted else (rest.split() or [''])[0]
                base = re.split(r'[/\\]', target)[-1]
                if word == '.lib' and '.' not in base:
                    continue  # The start of a section inside a library: all sections are read.
                if base not in files:
                    ignore(word)
                    if base not in top.missing:
                        top.missing.append(base)
                elif base not in seen and depth < 8:
                    seen.add(base)
                    walk(files[base], depth + 1)
            elif word.startswith('.'):
                if word not in ('.end', '.endl'):
                    ignore(word)
            else:
                (scope.body if len(stack) > 1 else top.body).append(line)
        if len(stack) > 1:
            stack[-1].problems.append('Subcircuit without .ends')
            stack[-2].subckts[stack[-1].name] = stack[-1]

    walk(main, 0)
    return top


def _arguments(text, start):
    """The comma separated arguments of the parenthesis that opens at `start`, and its end."""
    depth, parts, mark = 0, [], start + 1
    for i in range(start, len(text)):
        c = text[i]
        depth += c in '({'
        depth -= c in ')}'
        if c == ',' and depth == 1:
            parts.append(text[mark:i])
            mark = i + 1
        if not depth:
            return parts + [text[mark:i]], i + 1
    raise Refused('Unbalanced parentheses in an expression')


def _functions(expression, changes):
    """PSpice functions that ngspice does not have."""
    for name, count, build in (('if', 3, lambda a: f'(({a[0]}) ? ({a[1]}) : ({a[2]}))'),
                               ('limit', 3, lambda a: f'max({a[1]},min({a[2]},{a[0]}))'),
                               ('stp', 1, lambda a: f'u({a[0]})')):
        for _ in range(200):
            match = re.search(rf'(?<![a-z0-9_.]){name}\s*\(', expression)
            if not match:
                break
            args, end = _arguments(expression, match.end() - 1)
            if len(args) != count:
                raise Refused(f'{name.upper()} expects {count} arguments')
            expression = expression[:match.start()] + build(args) + expression[end:]
            changes.add(f'{name.upper()} rewritten for ngspice')
    return expression


def _element(line, changes):
    if _UNSAFE.search(line):
        raise Refused('A line reads a file or holds quotes: not accepted')
    kind = line[0]
    if kind not in ELEMENTS:
        raise Refused(f'Element not supported: {kind.upper()} ({line.split()[0]})')
    if kind in 'eg':
        found = re.fullmatch(r'(\S+)\s+(\S+)\s+(\S+)\s+value\s*=?\s*\{(.*)\}', line)
        if found:
            changes.add('VALUE sources rewritten as behavioural sources')
            letter = 'v' if kind == 'e' else 'i'
            return f'b{found[1]} {found[2]} {found[3]} {letter}={_functions(found[4], changes)}'
        found = re.fullmatch(r'(\S+)\s+(\S+)\s+(\S+)\s+table\s*\{(.*?)\}\s*=?\s*(\(.*\))', line)
        if found:
            numbers = [n for n in re.split(r'[\s,()=]+', found[5]) if n]
            if len(numbers) < 4 or len(numbers) % 2:
                raise Refused('Unreadable TABLE source')
            points = list(zip(numbers[::2], numbers[1::2]))
            # A table holds its end values; pwl would carry on along the last segment.
            points = [('-1e12', points[0][1]), *points, ('1e12', points[-1][1])]
            changes.add('TABLE sources rewritten as behavioural sources')
            letter = 'v' if kind == 'e' else 'i'
            flat = ','.join(f'{x},{y}' for x, y in points)
            return f'b{found[1]} {found[2]} {found[3]} {letter}=pwl({_functions(found[4], changes)},{flat})'
    return _functions(line, changes) if kind == 'b' or '{' in line else line


def _model(line, changes):
    if _UNSAFE.search(line):
        raise Refused('A line reads a file or holds quotes: not accepted')
    found = re.fullmatch(r'\.model\s+([^\s(]+)\s+([a-z]+)\s*(.*)', line)
    if not found or 'ako:' in line:
        raise Refused('Unreadable or AKO .model line')
    name, family, rest = found.groups()
    family = {'res': 'r', 'cap': 'c', 'ind': 'l'}.get(family, family)
    if family in ('vswitch', 'iswitch'):
        values = dict(re.findall(r'([a-z]+)\s*=\s*([^\s,()]+)', rest))
        unit = 'v' if family == 'vswitch' else 'i'
        on, off = _number(values.get(unit+'on', '1')), _number(values.get(unit+'off', '0'))
        changes.add('PSpice switch turned into an ngspice switch: it snaps instead of changing smoothly')
        return (f'.model {name} {"sw" if unit == "v" else "csw"}(ron={values.get("ron", "1")} '
                f'roff={values.get("roff", "1meg")} {unit}t={(on+off)/2:.6g} {unit}h={abs(on-off)/2:.6g})')
    if family not in MODEL_TYPES:
        raise Refused('Model type not supported: ' + family)
    return f'.model {name} {family} {rest}'.strip()


def _number(text):
    found = re.fullmatch(r'([-+]?[\d.]+(?:e[-+]?\d+)?)(meg|[tgkmunpf])?[a-z]*', text)
    if not found:
        raise Refused('Unreadable number: ' + text)
    scale = dict(t=1e12, g=1e9, meg=1e6, k=1e3, m=1e-3, u=1e-6, n=1e-9, p=1e-12, f=1e-15)
    return float(found[1]) * scale.get(found[2], 1)


def _definition(sub, visible, changes, chain):
    """The lines of one subcircuit with everything it uses defined inside it."""
    if sub.problems:
        raise Refused(sub.problems[0])
    if sub.name in chain or len(chain) > 8:
        raise Refused('A subcircuit uses itself')
    if not 1 <= len(sub.pins) <= MAX_PINS or len(set(sub.pins)) != len(sub.pins):
        raise Refused(f'A subcircuit needs 1 to {MAX_PINS} different pins')
    if any(w.startswith(('optional:', 'text:')) for w in sub.header.split()):
        raise Refused('Optional pins and text parameters are not supported')
    for word in (sub.name, *sub.pins):
        if not _NAME.fullmatch(word):
            raise Refused('Unreadable name: ' + word[:48])
    for extra in (sub.header, *sub.params):
        if _UNSAFE.search(extra):
            raise Refused('A line reads a file or holds quotes: not accepted')
    models = {**visible[0], **sub.models}
    subckts = {**visible[1], **sub.subckts}
    words = {w for line in sub.body for w in re.split(r'[\s(),=]+', line)}
    used_models, used_subckts = {}, {}
    body = []
    for line in sub.body:
        body.append(_element(line, changes))
        tokens = [w for w in line.split() if '=' not in w and not w.endswith(':')]
        if line[0] == 'x':
            target = tokens[-1]
            if target not in subckts:
                raise Refused('Missing subcircuit: ' + target)
            used_subckts[target] = subckts[target]
        elif line[0] in _NODE_MODELS and not any(t in models for t in tokens[3:]):
            raise Refused('Missing .model for ' + tokens[0])
    for name in models:
        if name in words:
            used_models[name] = models[name]
    lines = [f'.subckt {sub.name} {" ".join(sub.pins)} {sub.header}'.strip()]
    lines += [_functions(p, changes) for p in sub.params]
    lines += [_model(m, changes) for m in used_models.values()]
    for child in used_subckts.values():
        lines += _definition(child, (models, subckts), changes, (*chain, sub.name))
    return lines + body + [f'.ends {sub.name}']


def bundle(top, name, order=None):
    """One self-contained model text of the subcircuit `name`, its pins in `order`."""
    sub = top.subckts[name]
    changes = set()
    wrapper = Scope(sub.name, sub.pins, sub.header)
    wrapper.body, wrapper.params, wrapper.problems = sub.body, [*top.params, *sub.params], sub.problems
    wrapper.models, wrapper.subckts = sub.models, sub.subckts
    others = {k: v for k, v in top.subckts.items() if k != name}
    lines = _definition(wrapper, (top.models, others), changes, ())
    if order:
        order = [str(p).strip().lower() for p in order]
        if sorted(order) != sorted(sub.pins):
            raise Refused('The pin order must hold each pin once: ' + ' '.join(sub.pins))
        if order != sub.pins:
            outer = f'{sub.name}_mapped'
            lines = [f'.subckt {outer} {" ".join(order)}', *lines,
                     f'x1 {" ".join(sub.pins)} {sub.name}', f'.ends {outer}']
            changes.add('Pins reordered: ' + ' '.join(order))
    text = '\n'.join(lines)
    if len(text) > MAX_MODEL or len(lines) > MAX_LINES:
        raise Refused('The model and what it uses are too large')
    return text, sorted(changes)


def outer_pins(model):
    """Pin names of a stored model text."""
    lines = lines_of(model)
    return _header(lines[0]).pins if lines and lines[0].startswith('.subckt') else []


def compile_model(part):
    """Deck lines of a stored imported model, checked again, and its DC edges."""
    top = parse(part.model)
    if top.body or top.models or top.params or top.missing or top.ignored or len(top.subckts) != 1:
        raise Refused('Expected one self-contained subcircuit: import it from its file')
    name = next(iter(top.subckts))
    lines = bundle(top, name)[0].split('\n')
    pins = top.subckts[name].pins
    if len(pins) != len(part.pins()):
        raise Refused(f'This model has {len(pins)} pins: the part needs as many')
    ident = 'macro' + part.id
    header = top.subckts[name].header
    deck = [f'.subckt {ident} {" ".join(pins)} {header}'.strip(), *lines[1:-1], f'.ends {ident}',
            f'{part.id} {" ".join(part.pins())} {ident}']
    return deck, [{net, '0'} for net in part.pins()]
