import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_board.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_panel.dart';

/// In-memory stand-in for the jobs API; the test decides when a job ends.
class Backend {
  final starts = <Map<String, dynamic>>[];
  final cancelled = <String>[];
  final jobs = <String, Map<String, dynamic>>{};
  Object? failStart;
  Future<void>? startGate;
  Duration jobDelay = Duration.zero;
  var inFlight = 0, maxInFlight = 0;

  Future<dynamic> send(String op, Map<String, dynamic> data) async {
    if (op == 'start') {
      if (failStart != null) throw failStart!;
      starts.add(data);
      final id = 'j${starts.length}';
      jobs[id] = {'job': id, 'status': 'running', 'revision': data['revision']};
      final reply = jobs[id];
      if (startGate != null) await startGate;
      return reply;
    }
    if (op == 'cancel') {
      cancelled.add(data['job'] as String);
      jobs[data['job']]!['status'] = 'cancelled';
    }
    if (op == 'job') {
      inFlight++;
      if (inFlight > maxInFlight) maxInFlight = inFlight;
      await Future<void>.delayed(jobDelay);
      inFlight--;
    }
    return jobs[data['job']];
  }

  void finish(String id, {int? revision}) {
    jobs[id] = {
      ...jobs[id]!,
      'status': 'done',
      'result': {
        'mode': 'ac_transfer',
        'revision': revision ?? jobs[id]!['revision'],
        'tag': id,
      },
    };
  }

  int get running => jobs.values.where((j) => j['status'] == 'running').length;
}

Map<String, dynamic> circuit({
  double r = 1000,
  int x = 100,
  String notes = '',
  bool capacitor = true,
  bool source = true,
  Map<String, dynamic>? ac,
}) => {
  'notes': notes,
  'layouts': <String, dynamic>{},
  'analysis_settings': {'ac': ?ac},
  'parts': [
    if (source)
      {'id': 'V1', 'a': 'vin', 'b': '0', 'value': 1.0, 'x': 0, 'y': 0},
    {'id': 'R1', 'a': 'vin', 'b': 'out', 'value': r, 'x': x, 'y': 100},
    if (capacitor)
      {'id': 'C1', 'a': 'out', 'b': '0', 'value': 1e-7, 'x': 200, 'y': 100},
  ],
};

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 25));

void main() {
  late Backend backend;
  late ProbeBoard board;

  test(
    'a chosen reference node replaces the source as input and is saved',
    () async {
      final backend = Backend();
      final board = ProbeBoard(
        send: backend.send,
        poll: const Duration(milliseconds: 5),
      )..update(1, circuit());
      addTearDown(board.dispose);
      final entry = board.add('C1', 'a')!;
      await settle();
      expect(backend.starts.last['options']['input_node'], 'vin');
      expect(board.nodes, ['out', 'vin']);

      board.setReference(entry.id, 'out');
      await settle();
      expect(backend.starts.last['options']['input_node'], 'out');
      expect(backend.starts.last['options']['source'], 'V1');
      expect(board.layout().single['reference'], 'out');

      board.setReference(entry.id, null);
      expect(board.layout().single.containsKey('reference'), isFalse);
      board.setReference(entry.id, 'gone');
      expect(entry.error, 'Reference node no longer exists');
    },
  );
  var notified = 0;

  setUp(() {
    backend = Backend();
    board = ProbeBoard(
      send: backend.send,
      poll: const Duration(milliseconds: 2),
    );
    notified = 0;
    board.addListener(() => notified++);
    board.update(3, circuit());
  });

  tearDown(() => board.dispose());

  test('add validates the terminal and does not duplicate', () async {
    expect(board.add('R9', 'a'), isNull);
    expect(board.add('R1', 'c'), isNull);
    final one = board.add('R1', 'b')!;
    expect(board.add('R1', 'b'), same(one));
    expect(board.entries, hasLength(1));
    expect(one.title, 'R1 · b');
    expect(one.size, const Size(280, 200));
  });

  test('measures from the voltage source node to the probed node', () async {
    board.dispose();
    board = ProbeBoard(
      send: backend.send,
      poll: const Duration(milliseconds: 2),
    );
    board.addListener(() => notified++);
    board.update(3, circuit(ac: {'start': 10, 'stop': 1000}));
    final entry = board.add('R1', 'b')!;
    expect(entry.status, ProbeStatus.pending);
    await settle();
    expect(backend.starts.single, {
      'revision': 3,
      'mode': 'ac_transfer',
      'probe': 'out',
      'options': {
        'start': 10,
        'stop': 1000,
        'input_node': 'vin',
        'source': 'V1',
      },
    });
    backend.finish('j1');
    await settle();
    expect(entry.status, ProbeStatus.ready);
    expect(entry.result!['tag'], 'j1');
    expect(notified, greaterThan(0));
  });

  test('uses the source configured separately for AC and transient', () async {
    final network = circuit();
    network['parts'].insert(0, {
      'id': 'V2',
      'a': 'supply',
      'b': '0',
      'value': 9.0,
    });
    network['analysis_settings'] = {
      'ac': {'source': 'V1'},
      'tran': {'source': 'V2'},
    };
    board.update(4, network);
    final entry = board.add('R1', 'b')!;
    await settle();
    expect(backend.starts.last['options']['source'], 'V1');
    expect(backend.starts.last['options']['input_node'], 'vin');
    backend.finish('j1');
    await settle();
    board.toggleView(entry.id);
    await settle();
    expect(backend.starts.last['options']['source'], 'V2');
    expect(backend.starts.last['options']['probes'], ['supply', 'out']);
  });

  test(
    'does not present a differential source as a ground-referenced input',
    () async {
      final network = circuit();
      network['parts'][0]['b'] = 'reference';
      board.update(4, network);
      final entry = board.add('R1', 'b')!;
      await settle();
      expect(entry.status, ProbeStatus.failed);
      expect(entry.result, isNull);
      expect(backend.starts, isEmpty);
    },
  );

  test('does not silently replace a missing configured source', () async {
    board.update(4, circuit(ac: {'source': 'V9'}));
    final entry = board.add('R1', 'b')!;
    await settle();
    expect(entry.status, ProbeStatus.failed);
    expect(entry.result, isNull);
    expect(backend.starts, isEmpty);
  });

  test(
    'default stimulus follows backend ordering, including current sources',
    () async {
      final network = circuit();
      network['parts'].insert(0, {
        'id': 'I1',
        'a': 'current_in',
        'b': '0',
        'value': .001,
      });
      board.update(4, network);
      board.add('R1', 'b');
      await settle();
      expect(backend.starts.single['options']['source'], 'I1');
      expect(backend.starts.single['options']['input_node'], 'current_in');
    },
  );

  test('the time view asks for both nodes in one transient', () async {
    final entry = board.add('R1', 'b')!;
    await settle();
    backend.finish('j1');
    await settle();
    board.toggleView(entry.id);
    expect(entry.status, ProbeStatus.pending);
    expect(entry.result, isNull);
    await settle();
    expect(backend.starts.last['mode'], 'tran');
    expect(backend.starts.last['probe'], 'out');
    expect(backend.starts.last['options'], {
      'waveform': 'sine',
      'amplitude': 1.0,
      'frequency': 1000.0,
      'stop': 0.004,
      'maxstep': 0.000002,
      'source': 'V1',
      'probes': ['vin', 'out'],
    });
    backend.finish('j2');
    await settle();
    expect(entry.result!['tag'], 'j2');
    board.toggleView(entry.id);
    await settle();
    expect(backend.starts.last['mode'], 'ac_transfer');
  });

  test('probing the source node requests it only once', () async {
    final entry = board.add('R1', 'a')!;
    await settle();
    board.toggleView(entry.id);
    await settle();
    expect((backend.starts.last['options'] as Map)['probes'], ['vin']);
  });

  test('a saved arrangement reopens and measures again', () async {
    final entry = board.add('R1', 'b')!;
    board.move(entry.id, const Offset(100, 50));
    board.resize(entry.id, const Offset(20, 10));
    board.toggleView(entry.id);
    final saved = board.layout();
    expect(saved.single, {
      'component': 'R1',
      'terminal': 'b',
      'x': 116.0,
      'y': 66.0,
      'width': 300.0,
      'height': 210.0,
      'time': true,
    });
    board.clear();
    board.restore([
      ...saved,
      ...saved,
      {'component': 'R9', 'terminal': 'a'},
      'junk',
    ]);
    expect(board.entries, hasLength(1));
    expect(board.layout(), saved);
    expect(board.entries.single.status, ProbeStatus.pending);
    await settle();
    expect(backend.starts.last['mode'], 'tran');
  });

  test('impossible measurements fail without calling the backend', () async {
    final ground = board.add('C1', 'b')!;
    expect(ground.status, ProbeStatus.failed);
    expect(ground.error, 'Ground cannot be measured');
    board.update(4, circuit(source: false));
    final none = board.add('R1', 'b')!;
    expect(none.status, ProbeStatus.failed);
    expect(none.error, 'No stimulus source to use as input');
    await settle();
    expect(backend.starts, isEmpty);
  });

  test('runs one backend job at a time', () async {
    final first = board.add('R1', 'b')!;
    final second = board.add('R1', 'a')!;
    await settle();
    expect(backend.starts, hasLength(1));
    expect(second.status, ProbeStatus.pending);
    backend.finish('j1');
    await settle();
    expect(first.status, ProbeStatus.ready);
    expect(backend.starts, hasLength(2));
    backend.finish('j2');
    await settle();
    expect(second.result!['tag'], 'j2');
  });

  test('a layout-only revision keeps the result and its revision', () async {
    final entry = board.add('R1', 'b')!;
    await settle();
    backend.finish('j1');
    await settle();
    board.update(4, circuit(x: 500, notes: 'moved'));
    await settle();
    expect(backend.starts, hasLength(1));
    expect(entry.status, ProbeStatus.ready);
    expect(entry.result!['revision'], 3);
  });

  test('an electrical change hides the old trace and measures again', () async {
    final entry = board.add('R1', 'b')!;
    await settle();
    backend.finish('j1');
    await settle();
    board.update(4, circuit(r: 2000));
    expect(entry.status, ProbeStatus.pending);
    expect(entry.result, isNull);
    await settle();
    expect(backend.starts.last['revision'], 4);
    backend.finish('j2');
    await settle();
    expect(entry.result!['tag'], 'j2');
  });

  test('a superseded job is cancelled and never shown', () async {
    final entry = board.add('R1', 'b')!;
    await settle();
    board.update(4, circuit(r: 2000));
    await settle();
    expect(backend.cancelled, ['j1']);
    expect(backend.starts, hasLength(2));
    expect(backend.running, 1);
    backend.finish('j2');
    await settle();
    expect(entry.result!['tag'], 'j2');
  });

  test('a queued entry starts with the newest revision', () async {
    board.add('R1', 'b');
    final second = board.add('R1', 'a')!;
    await settle();
    board.update(4, circuit(x: 300));
    backend.finish('j1');
    await settle();
    expect(backend.starts.last['revision'], 4);
    backend.finish('j2');
    await settle();
    expect(second.status, ProbeStatus.ready);
  });

  test('closing cancels the job and a queued entry never starts', () async {
    final first = board.add('R1', 'b')!;
    final second = board.add('R1', 'a')!;
    await settle();
    board.close(second.id);
    board.close(first.id);
    await settle();
    expect(board.entries, isEmpty);
    expect(backend.cancelled, ['j1']);
    expect(backend.starts, hasLength(1));
    final third = board.add('C1', 'a')!;
    await settle();
    backend.finish('j2');
    await settle();
    expect(third.status, ProbeStatus.ready);
  });

  test('a deleted component closes its panel', () async {
    board.add('C1', 'a');
    await settle();
    board.update(4, circuit(capacitor: false));
    await settle();
    expect(board.entries, isEmpty);
    expect(backend.cancelled, ['j1']);
  });

  test('errors and revision mismatches are failures, never results', () async {
    backend.failStart = StateError('Revision conflict');
    final entry = board.add('R1', 'b')!;
    await settle();
    expect(entry.status, ProbeStatus.failed);
    expect(entry.error, contains('Revision conflict'));
    backend.failStart = null;
    board.update(4, circuit());
    await settle();
    backend.finish('j1', revision: 1);
    await settle();
    expect(entry.status, ProbeStatus.failed);
    expect(entry.result, isNull);
    board.update(5, circuit());
    await settle();
    backend.jobs['j2'] = {
      'job': 'j2',
      'status': 'failed',
      'error': 'singular matrix',
    };
    await settle();
    expect(entry.error, 'singular matrix');
  });

  test('limits, move and resize bounds', () async {
    board.update(4, {
      'analysis_settings': <String, dynamic>{},
      'parts': [
        for (var i = 1; i <= 8; i++)
          {'id': 'R$i', 'a': '0', 'b': '0', 'value': 1.0},
      ],
    });
    for (var i = 1; i <= 6; i++) {
      expect(board.add('R$i', 'a'), isNotNull);
    }
    expect(board.add('R7', 'a'), isNull);
    final entry = board.entries.first;
    board.move(entry.id, const Offset(-999, 50));
    expect(entry.position.dx, 0);
    expect(entry.position.dy, greaterThan(50));
    board.resize(entry.id, const Offset(-999, -999));
    expect(entry.size, const Size(160, 110));
    board.resize(entry.id, const Offset(9999, 9999));
    expect(entry.size, const Size(640, 480));
  });

  test('dispose cancels the running job and stays silent', () async {
    board.add('R1', 'b');
    await settle();
    final before = notified;
    board.dispose();
    backend.finish('j1');
    await settle();
    expect(backend.cancelled, ['j1']);
    expect(notified, before);
    board = ProbeBoard(send: backend.send);
  });

  test('a job superseded before start replies is still cancelled', () async {
    final gate = Completer<void>();
    backend.startGate = gate.future;
    final entry = board.add('R1', 'b')!;
    await settle();
    board.update(4, circuit(r: 2000));
    backend.startGate = null;
    gate.complete();
    await settle();
    expect(backend.cancelled, ['j1']);
    expect(backend.starts, hasLength(2));
    backend.finish('j2');
    await settle();
    expect(entry.result!['tag'], 'j2');
  });

  test('a slow status reply never overlaps the next poll', () async {
    backend.jobDelay = const Duration(milliseconds: 10);
    final entry = board.add('R1', 'b')!;
    await settle();
    await settle();
    backend.finish('j1');
    await settle();
    expect(backend.maxInFlight, 1);
    expect(entry.status, ProbeStatus.ready);
  });

  test('a failed entry is retried only on a new revision', () async {
    backend.failStart = StateError('All simulation slots busy');
    final entry = board.add('R1', 'b')!;
    await settle();
    backend.failStart = null;
    board.update(3, circuit());
    await settle();
    expect(backend.starts, isEmpty);
    expect(entry.status, ProbeStatus.failed);
    board.update(4, circuit());
    await settle();
    expect(backend.starts, hasLength(1));
  });
}
