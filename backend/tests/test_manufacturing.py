"""BOM, wiring, assembly and bench exports from real generated boards."""
import base64
import csv
import io
import json
import re
import struct
import zlib

import pytest
from app.demos import demo
from app.physical import execute
from app.workbench import command


def table(raw):
    """Rows of a CSV without the hazard lines above it."""
    lines = raw.decode().splitlines(keepends=True)
    return csv.DictReader(line for line in lines if not line.startswith('# '))


def made(kind, name='rc'):
    c = demo(name)
    c.layouts[kind] = execute(c, {}, 'generate_' + kind + '_layout', {})
    return c


def export(c, kind, layer, fmt):
    return base64.b64decode(command(c, 'export_physical_layout', dict(kind=kind, layer=layer, format=fmt))['bytes'])


def test_bom_groups_and_counts():
    c = made('breadboard', 'divider')
    rows = command(c, 'generate_bill_of_materials', dict(kind='breadboard'))['items']
    assert sum(r['quantity'] for r in rows) == len(c.parts)
    assert all(r['availability'] and 'price' not in r for r in rows)
    parsed = list(csv.DictReader(io.StringIO(export(c, 'breadboard', 'bom', 'csv').decode())))
    assert sum(int(r['quantity']) for r in parsed) == len(c.parts)
    assert json.loads(export(c, 'breadboard', 'bom', 'json'))['bom']


@pytest.mark.parametrize('kind', ['breadboard', 'perfboard', 'stripboard'])
def test_exports_are_real_documents(kind):
    c = made(kind)
    svg = export(c, kind, 'components', 'svg').decode()
    assert svg.startswith('<svg') and 'R1' in svg and '10 mm bar' in svg
    w_mm = float(re.search(r'width="([\d.]+)mm"', svg).group(1))
    png = export(c, kind, 'components', 'png')
    assert png[:8] == b'\x89PNG\r\n\x1a\n'
    width, height = struct.unpack('>II', png[16:24])
    assert abs(width - w_mm * 300 / 25.4) < 2 and height > 100
    assert b'pHYs' in png and zlib.decompress(png[png.index(b'IDAT') + 4:png.index(b'IEND') - 8])
    pdf = export(c, kind, 'project', 'pdf')
    assert pdf.startswith(b'%PDF-1.4') and pdf.rstrip().endswith(b'%%EOF')
    assert pdf.count(b'/Type /Page ') >= 3


def test_printed_report_is_written_in_words():
    c = made('perfboard')
    pdf = export(c, 'perfboard', 'project', 'pdf')
    text = b''.join(zlib.decompress(s) for s in
                    re.findall(rb'stream\n(.*?)\nendstream', pdf, re.S)).decode('latin-1')
    assert 'R1 \\(quantity 1\\): 10 kohm, tolerance 5 %' in text
    assert '1. Prepare the perfboard' in text and 'V1.a, pin 1' in text
    for raw in ('index:', 'kind:', 'operation:', 'refs:', "{'"):
        assert raw not in text


def test_markdown_parts_list_is_written_in_words():
    text = export(made('perfboard'), 'perfboard', 'bom', 'md').decode()
    assert '- R1 (quantity 1): 10 kohm, tolerance 5 %' in text and '{' not in text


def test_stripboard_cuts_are_drawn_from_graph():
    c = made('stripboard')
    b = c.layouts['stripboard']
    assert b['cuts']
    drawn = export(c, 'stripboard', 'copper', 'svg')
    assert b'MIRRORED' in drawn and drawn.count(b'stroke="#d6264a"') >= 2
    cut = b['cuts'].pop()
    with pytest.raises(ValueError, match='Assembly blocked.*Short'):
        export(c, 'stripboard', 'copper', 'svg')
    b['cuts'].append(cut)
    assert export(c, 'stripboard', 'copper', 'svg') == drawn


def test_negative_cases():
    c = made('breadboard')
    with pytest.raises(ValueError, match='copper'):
        export(c, 'breadboard', 'copper', 'svg')
    with pytest.raises(ValueError):
        export(c, 'breadboard', 'bogus', 'svg')
    with pytest.raises(ValueError, match='PDF'):
        export(c, 'breadboard', 'project', 'svg')
    b = c.layouts['breadboard']
    b['placements']['R1']['pins']['a'] = b['placements']['R1']['pins']['b']
    with pytest.raises(ValueError, match='Assembly blocked'):
        command(c, 'generate_assembly_instructions', dict(kind='breadboard'))


@pytest.mark.parametrize('name, expected', [
    ('bjt', {'collector': 'Q1.C', 'emitter': 'Q1.E'}), ('tube_amp', {'plate': 'T1.P', 'cathode': 'T1.K'})])
def test_wiring_names_terminals_as_the_drawing_does(name, expected):
    """The internal letter of an emitter is "c": it must never reach the bench."""
    kind = 'turretboard' if name == 'tube_amp' else 'perfboard'
    c = made(kind, name)
    part = next(p for p in c.parts if p.id == next(iter(expected.values())).split('.')[0])
    pins = c.layouts[kind]['placements'][part.id]['pins']
    rows = {r['start']: r for r in table(export(c, kind, 'wiring', 'csv'))}
    for letter, start in zip('ac', expected.values()):
        assert rows[start]['end'] == pins[letter] and rows[start]['node'] == getattr(part, letter)
        assert rows[start]['pin']
    assert not {f'{part.id}.a', f'{part.id}.c'} & set(rows)


@pytest.mark.parametrize('value, unit, text', [
    (1e6, 'ohm', '1 Mohm'), (22e-6, 'F', '22 uF'), (4.7e-10, 'F', '470 pF'), (1000, 'ohm', '1 kohm'),
    (9, 'V', '9 V'), (0, 'V', '0 V'), (1, 'x', ''), (2, 'x', '×2'), (100000, 'V/V', '100 kV/V'),
    (999.9999999999999, 'ohm', '1 kohm')])
def test_printed_values_use_prefixes(value, unit, text):
    from app.manufacturing import amount
    assert amount(value, unit) == text


def test_pdf_text_keeps_every_sign():
    from app.manufacturing.render import _pdf_text
    assert _pdf_text('U1.− 90° · ×2 1 kΩ (a)') == b'U1.- 90\xb0 \xb7 \xd72 1 kohm \\(a\\)'


def test_component_drawing_names_the_leads_that_must_not_be_swapped():
    """C, B and E are read from the layout: the collector letter sits on the collector's hole."""
    c = made('perfboard', 'bjt')
    b = c.layouts['perfboard']
    pl = b['placements']['Q1']
    x = {k: b['holes'][h][0] for k, h in pl['pins'].items()}
    y = {k: b['holes'][h][1] for k, h in pl['pins'].items()}
    svg = export(c, 'perfboard', 'components', 'svg').decode()
    drawn = {}
    for tx, ty, name in re.findall(r'<text x="([\d.]+)" y="([\d.]+)"[^>]*>([CBE])</text>', svg):
        drawn.setdefault(name, []).append((float(tx), float(ty)))
    at = {}
    axis, along = (x, 0) if len(set(x.values())) == 3 else (y, 1)
    for terminal, name in zip('abc', 'CBE'):
        # Column letters of the board use the same glyphs, at the top margin.
        row = [p for p in drawn[name] if p[1] > 12 or along]
        at[terminal] = row[-1][along]
    order = sorted('abc', key=axis.get)
    assert sorted('abc', key=at.get) == order
    assert at[order[1]] - at[order[0]] == pytest.approx(2.54 * (axis[order[1]] - axis[order[0]]), abs=.01)


def test_reports_of_a_dangerous_circuit_open_with_its_hazards():
    from app.manufacturing.render import render
    circuit = demo('tube_amp')
    board = execute(circuit, None, 'generate_turretboard_layout', dict(kind='turretboard'))
    for layer in ('project', 'bom', 'assembly'):
        raw = render(board, layer, 'pdf', {'Assembly': [{'text': 'x'}]}, ['Hazard: tube circuit'])
        first = raw.index(b'stream\n') + 7
        assert b'Hazard warnings' in zlib.decompress(raw[first:raw.index(b'\nendstream', first)])
    text = base64.b64decode(command(circuit, 'export_physical_layout',
                                     dict(kind='turretboard', layer='bom', format='md'))['bytes']).decode()
    assert text.split('\n')[2].startswith('**Hazard')


def test_every_export_of_a_dangerous_circuit_carries_its_hazards():
    circuit = demo('tube_amp')
    circuit.layouts['turretboard'] = execute(circuit, None, 'generate_turretboard_layout', dict(kind='turretboard'))
    for layer in ('components', 'jumpers', 'drill'):
        assert 'Hazard: tube circuit' in export(circuit, 'turretboard', layer, 'svg').decode()
        raw = export(circuit, 'turretboard', layer, 'pdf')
        first = raw.index(b'stream\n') + 7
        assert b'Hazard: tube circuit' in zlib.decompress(raw[first:raw.index(b'\nendstream', first)])
        width, height = struct.unpack('>II', export(circuit, 'turretboard', layer, 'png')[16:24])
        assert height > width * .5
    for layer in ('bom', 'wiring', 'drill'):
        assert export(circuit, 'turretboard', layer, 'csv').decode().startswith('# Hazard: tube circuit')
    for layer in ('bom', 'netlist'):
        data = json.loads(export(circuit, 'turretboard', layer, 'json'))
        assert list(data)[0] == 'hazards' and data['hazards'][0].startswith('Hazard: tube')


def test_exports_of_a_safe_circuit_are_as_before():
    circuit = made('perfboard')
    assert 'Hazard' not in export(circuit, 'perfboard', 'components', 'svg').decode()
    assert list(json.loads(export(circuit, 'perfboard', 'netlist', 'json'))) == ['netlist']
    assert export(circuit, 'perfboard', 'wiring', 'csv').decode().startswith('operation,')


def test_a_report_is_printed_with_the_sentences_the_editor_sends():
    circuit = made('perfboard')
    ask = dict(kind='perfboard', layer='project', format='pdf')
    answer = command(circuit, 'export_physical_layout', dict(ask, phrases=True))
    assert 'Parts list' in answer['phrases'] and '{refs} (quantity {quantity}): {value}' in answer['phrases']
    assert {s['text'] for s in answer['steps']} <= set(answer['phrases'])
    words = {p: 'Elenco parti' if p == 'Parts list' else p for p in answer['phrases']}
    raw = base64.b64decode(command(circuit, 'export_physical_layout', dict(ask, words=words))['bytes'])
    pages = [zlib.decompress(body) for body in re.findall(rb'>>\nstream\n(.*?)\nendstream', raw, re.S)]
    assert any(b'Elenco parti' in page for page in pages)
    with pytest.raises(ValueError):
        command(circuit, 'export_physical_layout', dict(ask, words={'a': 1}))


def test_the_pixel_letters_spell_accents_and_colons():
    from app.manufacturing.render import GLYPHS, _plain
    assert _plain('Pericolo: il foro è ≈ l’1') == "PERICOLO: IL FORO E' ≈ L'1"
    assert ':' in GLYPHS and "'" in GLYPHS


def test_a_received_sentence_is_never_evaluated():
    from app.manufacturing.words import Words
    assert Words({'x {value}': '{value.__class__} {value}'})('x {value}', value=3) == '{value.__class__} 3'


def test_assembly_text_has_no_repeated_hole_or_double_full_stop():
    circuit = demo('tube_amp')
    board = execute(circuit, None, 'generate_turretboard_layout', dict(kind='turretboard'))
    circuit.layouts['turretboard'] = board
    for step in command(circuit, 'generate_assembly_instructions', dict(kind='turretboard'))['steps']:
        assert '..' not in step['text']
        if step['kind'] == 'continuity' and len(set(step['holes'])) > 1:
            assert len(step['holes']) == len(set(step['holes']))


def assert_pixel_labels_do_not_overlap(prims):
    # Independent ink bounds based on the 300 dpi bitmap cells.
    boxes = []
    for _, x, y, name, size, _, anchor in (p for p in prims if p[0] == 'text'):
        cell = round(size * 300 / 25.4 / 5)
        advance = len(name) * 4 * cell
        left = int(x * 300 / 25.4 - advance * {'start': 0, 'middle': .5, 'end': 1}[anchor])
        bottom = int(y * 300 / 25.4)
        box = (left, bottom - 5 * cell, left + advance - cell, bottom)
        for other, (l, t, r, b) in boxes:
            assert not (box[0] < r and l < box[2] and box[1] < b and t < box[3]), (name, other)
        boxes.append((name, box))


@pytest.mark.parametrize('kind', ['stripboard', 'perfboard', 'breadboard'])
def test_crowded_component_names_and_grid_headings(kind):
    from app.manufacturing.render import scene

    package = made('perfboard').layouts['perfboard']['placements']['R1']['package']
    board = dict(kind=kind, pitch_mm=2.54, dimensions_mm=(5.08, 5.08),
                 holes={'A1': (0, 0), 'A2': (0, 1), 'B1': (1, 0), 'B2': (1, 1)},
                 groups=[], cuts=[], jumpers=[], solders=[], placements={
                     **{f'V{i}': dict(external=True, pin_order=['a'], pins={'a': 'A1'})
                        for i in range(1, 61)},
                     **{f'R{i}': dict(external=False, package=package, pin_order=['a', 'b'],
                                    pins={'a': 'A1', 'b': 'B1'})
                        for i in (1, 2)},
                 })
    width, height, prims = scene(board, 'components')
    names = [p[3] for p in prims if p[0] == 'text']
    assert sorted(names) == sorted(['A', 'B', '1', '2', 'R1', 'R2', '10 mm bar, pitch 2.54 mm']
                                   + [f'V{i}.1' for i in range(1, 61)])
    assert width > 60 and height > 29.08  # The left column fills before using the footer.
    assert_pixel_labels_do_not_overlap(prims)
    x = prims[0][1]
    assert x > 6
    assert any(p[0] == 'line' and p[1:5] == pytest.approx((x, 20.08, x + 10, 20.08)) for p in prims)


@pytest.mark.parametrize('layer', ['components', 'solder', 'drill'])
def test_turret_labels_do_not_overlap(layer):
    from app.manufacturing.render import scene

    board = made('turretboard', 'tube_amp').layouts['turretboard']
    _, _, prims = scene(board, layer)
    assert_pixel_labels_do_not_overlap(prims)


def test_large_drawing_pdf_fits_a4_and_warns_about_the_scale():
    from app.manufacturing.render import pdf, scale_bar

    prims = scale_bar(6, 290, '10 mm') + [('text', 20, 100, 'R1', .9, '#ffffff', 'start')]
    raw = pdf([('draw', 260, 310, prims)])
    body = zlib.decompress(re.search(rb'>>\nstream\n(.*?)\nendstream', raw, re.S)[1])
    match = re.search(rb'([0-9.]+) ([0-9.]+) m ([0-9.]+) \2 l S', body)
    assert b'/MediaBox [0 0 595 842]' in raw
    assert float(match[3]) - float(match[1]) == pytest.approx(10 * 555 / 260, abs=.01)
    assert b'NOT 1:1: scaled to 75 % to fit A4.' in body
    assert b'/F1 3.00 Tf' in body


def test_mirrored_solder_headings_are_drawn_once_at_the_right_edge():
    from app.manufacturing.render import scene

    board = dict(kind='stripboard', pitch_mm=2.54, dimensions_mm=(5.08, 5.08),
                 holes={'A1': (0, 0), 'A2': (0, 1), 'B1': (1, 0), 'B2': (1, 1)},
                 groups=[], cuts=[], jumpers=[], solders=[], placements={})
    _, _, prims = scene(board, 'solder')
    headings = [(p[1], p[2], p[3]) for p in prims if p[0] == 'text' and p[3].isdigit()]
    assert [name for _, _, name in headings] == ['1', '2']
    assert [x for x, _, _ in headings] == pytest.approx([12.28, 12.28])
    assert [y for _, y, _ in headings] == pytest.approx([7.77, 10.31])


def test_crowded_labels_use_the_nearest_margin_in_anchor_row_order():
    from app.manufacturing.render import BASE, place_labels, scale_bar

    prims = [('rect', 6., 6., 48., 44., BASE['board'], BASE['ink'], .3)]
    prims += scale_bar(6., 55., '10 mm bar')
    anchors = {'L2': (16., 30.), 'R2': (44., 29.), 'L1': (17., 28.), 'R1': (43., 27.)}
    # These pad bounds force the nearby search to give way to the margins.
    prims += [('circle', x, y, 13., BASE['pin'], None, 0) for x, y in anchors.values()]
    labels = [(('text', x, y, name, 1.3, BASE['paper'], 'start'), (x, y))
              for name, (x, y) in anchors.items()]

    width, height, drawing = place_labels(prims, labels, 60., 62., 50., 2.54, 30.)

    offset = drawing[0][1] - 6.
    assert offset > 0 and width > 60 + offset
    assert height == 62.
    positions = {p[3]: p[1:3] for p in drawing if p[0] == 'text'}
    for first, last in [('L1', 'L2'), ('R1', 'R2')]:
        assert positions[first][0] == pytest.approx(positions[last][0])
        assert positions[first][1] < positions[last][1]
    for name, (_, y) in anchors.items():
        assert abs(positions[name][1] - y) < 2
    assert positions['L1'][0] < offset
    assert positions['R1'][0] > offset + 60
    assert ('line', offset + 6, 55., offset + 16, 55., BASE['paper'], .5) in drawing
    assert_pixel_labels_do_not_overlap(drawing)


def test_cut_outline_tracks_the_board_origin_after_left_margin_growth(monkeypatch):
    from app.manufacturing import render as renderer
    from app.physical.board_cut import propose

    board = made('perfboard').layouts['perfboard']
    plan = propose(board, {})
    # Stand in for a scene whose board rectangle has shifted 10 mm right.
    monkeypatch.setattr(renderer, 'scene', lambda *_: (
        80., 90., [('rect', 16., 6., 40., 40., '#ffffff', '#ffffff', 0)],
    ))
    exported = renderer.render_cut(board, plan, 'svg').decode()
    first_dash = re.search(r'<line x1="([\d.]+)" y1="([\d.]+)"', exported)
    x0, y0, _, _ = plan['outline_grid']
    assert float(first_dash[1]) == pytest.approx(16 + (x0 + .5) * 2.54, abs=.001)
    assert float(first_dash[2]) == pytest.approx(6 + (y0 + .5) * 2.54, abs=.001)
