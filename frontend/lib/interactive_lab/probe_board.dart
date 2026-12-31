import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart';

import '../design_system/error_text.dart';
import '../design_system/signal_sources.dart';
import 'probe_panel.dart';

typedef ProbeSend =
    Future<dynamic> Function(String op, Map<String, dynamic> data);

const Set<String> _ignoredPartKeys = {
  'x',
  'y',
  'vertical',
  'reversed',
  'provenance',
  'tolerance',
  'watts',
  'volts',
  'amps',
  'gang',
};

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

class ProbeEntry {
  ProbeEntry({
    required this.id,
    required this.component,
    required this.terminal,
    required this.position,
    required this.size,
  });

  final int id;
  final String component;
  final String terminal;

  String get title => '$component · $terminal';

  ProbeStatus status = ProbeStatus.pending;
  Map<String, dynamic>? result;
  String? error;
  Offset position;
  Size size;

  /// Time view measures a transient, frequency view the AC transfer.
  bool timeView = false;

  /// Node the output is compared with; null compares with the source's node.
  String? reference;

  int generation = 0;
  String? signature;
  String? jobId;
}

class ProbeBoard extends ChangeNotifier {
  ProbeBoard({
    required ProbeSend send,
    this.poll = const Duration(milliseconds: 90),
  }) : _send = send;

  final ProbeSend _send;
  final Duration poll;

  final List<ProbeEntry> _entries = <ProbeEntry>[];
  int _nextId = 0;

  int _revision = 0;
  Map<String, dynamic>? _circuit;
  bool _disposed = false;
  bool _busy = false;
  Timer? _pollTimer;
  Completer<void>? _pause;

  List<ProbeEntry> get entries => List<ProbeEntry>.unmodifiable(_entries);

  // ---------------------------------------------------------------- circuit

  List<Map<String, dynamic>> _partsOf(Map<String, dynamic> circuit) {
    final raw = circuit['parts'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  Map<String, dynamic>? _partOf(
    Map<String, dynamic> circuit,
    String component,
  ) {
    for (final part in _partsOf(circuit)) {
      if (part['id'] == component) return part;
    }
    return null;
  }

  Map<String, dynamic>? _sourceOf(Map<String, dynamic> circuit, bool timeView) {
    final settings = _asMap(circuit['analysis_settings']);
    final mode = _asMap(settings[timeView ? 'tran' : 'ac']);
    final wanted = mode['source'];
    final sources = _partsOf(circuit).where((part) {
      final id = part['id'];
      return id is String && RegExp('^[VIG]').hasMatch(id);
    });
    if (wanted != null && wanted != '') {
      for (final source in sources) {
        if (source['id'] == wanted) return source;
      }
      return null;
    }
    return signalFirst(sources).firstOrNull?.cast<String, dynamic>();
  }

  /// Every node of the circuit but ground.
  List<String> get nodes {
    final circuit = _circuit;
    if (circuit == null) return const [];
    final found = <String>{
      for (final part in _partsOf(circuit))
        for (final key in 'abcdefghijklmnopqr'.split(''))
          if (part[key] case final String node when node != '0') node,
    };
    return found.toList()..sort();
  }

  /// The source driving [entry], whose node is the default reference.
  Map<String, dynamic>? sourceFor(ProbeEntry entry) =>
      _circuit == null ? null : _sourceOf(_circuit!, entry.timeView);

  void setReference(int id, String? node) {
    final entry = _entry(id);
    if (entry == null || entry.reference == node) return;
    entry.reference = node;
    _cancelJob(entry);
    _evaluate(entry);
    _notify();
    _requestPump();
  }

  String? _signatureOf(
    String node,
    String? sourceId,
    Map<String, dynamic> circuit, [
    String? reference,
  ]) {
    final settings = circuit['analysis_settings'];
    final ac = settings is Map ? settings['ac'] : null;
    final tran = settings is Map ? settings['tran'] : null;
    final sorted = _partsOf(circuit).map((part) {
      final copy = <String, dynamic>{};
      for (final key in part.keys.toList()) {
        if (!_ignoredPartKeys.contains(key)) copy[key] = part[key];
      }
      return copy;
    }).toList()..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));
    try {
      return jsonEncode(<dynamic>[
        node,
        reference,
        sourceId,
        ac,
        tran,
        circuit['mains'],
        sorted,
      ]);
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------------- add

  static const _panelSize = Size(280, 200);

  /// First place of a two-column stack that covers no open panel.
  Offset _freeSpot() {
    for (var i = 0; i < 6; i++) {
      final spot = Offset(16 + 292.0 * (i % 2), 16 + 212.0 * (i ~/ 2));
      final area = spot & _panelSize;
      if (!_entries.any((e) => (e.position & e.size).overlaps(area))) {
        return spot;
      }
    }
    final step = 16 + 24.0 * _entries.length;
    return Offset(step, step);
  }

  ProbeEntry? add(String component, String terminal) {
    if (_disposed) return null;
    final circuit = _circuit;
    if (circuit == null) return null;

    final part = _partOf(circuit, component);
    if (part == null) return null;
    final node = part[terminal];
    if (node is! String) return null;

    for (final entry in _entries) {
      if (entry.component == component && entry.terminal == terminal) {
        return entry;
      }
    }
    if (_entries.length >= 6) return null;

    final entry = ProbeEntry(
      id: ++_nextId,
      component: component,
      terminal: terminal,
      position: _freeSpot(),
      size: _panelSize,
    );
    _entries.add(entry);
    _evaluate(entry);
    _notify();
    _requestPump();
    return entry;
  }

  void _evaluate(ProbeEntry entry) {
    final circuit = _circuit!;
    final part = _partOf(circuit, entry.component);
    final node = part?[entry.terminal];
    final source = _sourceOf(circuit, entry.timeView);
    final sourceId = source?['id'] as String?;

    entry.generation++;
    entry.result = null;
    entry.error = null;
    entry.signature = node is String
        ? _signatureOf(node, sourceId, circuit, entry.reference)
        : null;

    if (node == '0') {
      entry.status = ProbeStatus.failed;
      entry.error = 'Ground cannot be measured';
      return;
    }
    if (source == null) {
      entry.status = ProbeStatus.failed;
      final settings = _asMap(circuit['analysis_settings']);
      final mode = _asMap(settings[entry.timeView ? 'tran' : 'ac']);
      entry.error = mode['source'] != null && mode['source'] != ''
          ? 'Configured stimulus source is unavailable'
          : 'No stimulus source to use as input';
      return;
    }
    if (source['a'] == '0') {
      entry.status = ProbeStatus.failed;
      entry.error = 'Source positive node is ground';
      return;
    }
    if (source['b'] != '0') {
      entry.status = ProbeStatus.failed;
      entry.error = 'Differential source input is not supported';
      return;
    }
    if (entry.reference != null && !nodes.contains(entry.reference)) {
      entry.status = ProbeStatus.failed;
      entry.error = 'Reference node no longer exists';
      return;
    }
    entry.status = ProbeStatus.pending;
  }

  // ---------------------------------------------------------------- update

  void update(int revision, Map<String, dynamic> circuit) {
    if (_disposed) return;
    final sameRevision = _circuit != null && revision == _revision;
    _revision = revision;
    _circuit = circuit;

    var changed = false;
    for (final entry in _entries.toList()) {
      final part = _partOf(circuit, entry.component);
      if (part == null || !part.containsKey(entry.terminal)) {
        close(entry.id);
        continue;
      }
      final node = part[entry.terminal];
      final signature = node is String
          ? _signatureOf(
              node,
              _sourceOf(circuit, entry.timeView)?['id'] as String?,
              circuit,
              entry.reference,
            )
          : null;
      if ((entry.status == ProbeStatus.ready ||
              entry.status == ProbeStatus.pending) &&
          signature != null &&
          signature == entry.signature) {
        continue;
      }
      if (entry.status == ProbeStatus.failed && sameRevision) continue;
      _cancelJob(entry);
      _evaluate(entry);
      changed = true;
    }

    if (changed) {
      _notify();
      _requestPump();
    }
  }

  // ------------------------------------------------------------- mutations

  void close(int id) {
    if (_disposed) return;
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0) return;
    final entry = _entries.removeAt(index);
    _cancelJob(entry);
    _notify();
  }

  void clear() {
    for (final entry in _entries.toList()) {
      close(entry.id);
    }
  }

  void move(int id, Offset delta) {
    final entry = _entry(id);
    if (entry == null) return;
    final dx = entry.position.dx + delta.dx;
    final dy = entry.position.dy + delta.dy;
    entry.position = Offset(dx >= 0 ? dx : 0.0, dy >= 0 ? dy : 0.0);
    _notify();
  }

  void resize(int id, Offset delta) {
    final entry = _entry(id);
    if (entry == null) return;
    final w = entry.size.width + delta.dx;
    final h = entry.size.height + delta.dy;
    entry.size = Size(w.clamp(160.0, 640.0), h.clamp(110.0, 480.0));
    _notify();
  }

  ProbeEntry? _entry(int id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  void toggleView(int id) {
    final entry = _entry(id);
    if (entry == null) return;
    entry.timeView = !entry.timeView;
    _cancelJob(entry);
    _evaluate(entry);
    _notify();
    _requestPump();
  }

  /// Both nodes solved in one transient. Saved transient settings win over the
  /// default four cycles of a 1 kHz sine at the source amplitude.
  Map<String, dynamic> _transientOptions(
    Map<String, dynamic> saved,
    String node,
    Map<String, dynamic> source,
    String? reference,
  ) {
    final input = reference ?? source['a'] as String;
    final frequency = (saved['frequency'] as num?)?.toDouble() ?? 1000.0;
    final stop = (saved['stop'] as num?)?.toDouble() ?? 4 / frequency;
    return <String, dynamic>{
      'waveform': 'sine',
      'amplitude': source['value'],
      ...saved,
      'frequency': frequency,
      'stop': stop,
      'maxstep': (saved['maxstep'] as num?)?.toDouble() ?? stop / 2000,
      'source': source['id'],
      'probes': input == node ? [node] : [input, node],
    };
  }

  /// Panel arrangement for saving: no electrical data.
  List<Map<String, dynamic>> layout() => [
    for (final entry in _entries)
      <String, dynamic>{
        'component': entry.component,
        'terminal': entry.terminal,
        'x': entry.position.dx,
        'y': entry.position.dy,
        'width': entry.size.width,
        'height': entry.size.height,
        'time': entry.timeView,
        if (entry.reference != null) 'reference': entry.reference,
      },
  ];

  /// Reopens saved panels on the current circuit and measures them again.
  /// Panels whose terminal no longer exists are dropped.
  void restore(List<dynamic> saved) {
    final circuit = _circuit;
    if (_disposed || circuit == null) return;
    for (final item in saved) {
      if (item is! Map || _entries.length >= 6) continue;
      final component = item['component'];
      final terminal = item['terminal'];
      if (component is! String || terminal is! String) continue;
      if (_partOf(circuit, component)?[terminal] is! String) continue;
      if (_entries.any(
        (e) => e.component == component && e.terminal == terminal,
      )) {
        continue;
      }
      double number(String key, double fallback) =>
          (item[key] as num?)?.toDouble() ?? fallback;
      final entry =
          ProbeEntry(
              id: ++_nextId,
              component: component,
              terminal: terminal,
              position: Offset(number('x', 16), number('y', 16)),
              size: Size(number('width', 280), number('height', 200)),
            )
            ..timeView = item['time'] == true
            ..reference = item['reference'] is String
                ? item['reference'] as String
                : null;
      _entries.add(entry);
      _evaluate(entry);
    }
    _notify();
    _requestPump();
  }

  // ------------------------------------------------------------- execution

  Future<void> _requestPump() async {
    if (_busy || _disposed) return;
    _busy = true;
    try {
      ProbeEntry? entry;
      while (!_disposed && (entry = _nextEntry()) != null) {
        await _run(entry!);
      }
    } finally {
      _busy = false;
    }
  }

  ProbeEntry? _nextEntry() {
    for (final entry in _entries) {
      if (entry.status == ProbeStatus.pending && entry.jobId == null) {
        return entry;
      }
    }
    return null;
  }

  bool _alive(ProbeEntry entry, int generation) {
    return !_disposed &&
        _entries.contains(entry) &&
        entry.generation == generation;
  }

  Future<void> _cancel(String job) async {
    try {
      await _send('cancel', <String, dynamic>{'job': job});
    } catch (_) {
      // cancellation is best effort
    }
  }

  /// Cancels the job an entry currently owns; clearing the id first means the
  /// worker will not cancel it a second time.
  void _cancelJob(ProbeEntry entry) {
    final job = entry.jobId;
    if (job == null) return;
    entry.jobId = null;
    _cancel(job);
  }

  Future<void> _wait() {
    final done = _pause = Completer<void>();
    _pollTimer = Timer(poll, done.complete);
    return done.future;
  }

  Future<void> _run(ProbeEntry entry) async {
    final generation = entry.generation;
    final revision = _revision;
    final circuit = _circuit!;
    final node = _partOf(circuit, entry.component)?[entry.terminal];
    final source = _sourceOf(circuit, entry.timeView);
    final settings = circuit['analysis_settings'];
    final timeView = entry.timeView;
    final reference = entry.reference;
    final saved = _asMap(
      settings is Map ? settings[timeView ? 'tran' : 'ac'] : null,
    );

    try {
      var reply = _asMap(
        await _send('start', <String, dynamic>{
          'revision': revision,
          'mode': timeView ? 'tran' : 'ac_transfer',
          'probe': node,
          'options': timeView
              ? _transientOptions(saved, node as String, source!, reference)
              : <String, dynamic>{
                  ...saved,
                  'input_node': reference ?? source?['a'],
                  'source': source?['id'],
                },
        }),
      );
      final job = reply['job'] as String?;
      final running = reply['status'] == 'running' && job != null;
      if (!_alive(entry, generation)) {
        // Superseded before the job id was known: only this worker can cancel.
        if (running) await _cancel(job);
        return;
      }
      if (running) entry.jobId = job;
      while (reply['status'] == 'running' && job != null) {
        await _wait();
        // Superseded or closed: whoever did it already sent the cancel.
        if (!_alive(entry, generation)) return;
        reply = _asMap(await _send('job', <String, dynamic>{'job': job}));
        if (!_alive(entry, generation)) return;
      }
      _settle(entry, reply, revision);
    } catch (error) {
      if (!_alive(entry, generation)) return;
      entry.jobId = null;
      entry.status = ProbeStatus.failed;
      entry.error = errorText(error);
      entry.result = null;
      _notify();
    }
  }

  void _settle(ProbeEntry entry, Map<String, dynamic> reply, int revision) {
    entry.jobId = null;
    final status = reply['status'];
    if (status == 'done') {
      final result = _asMap(reply['result']);
      if (result['revision'] != revision) {
        entry.status = ProbeStatus.failed;
        entry.error = 'Stale result for revision $revision';
        entry.result = null;
      } else {
        entry.status = ProbeStatus.ready;
        entry.result = result;
        entry.error = null;
      }
    } else {
      entry.status = ProbeStatus.failed;
      entry.result = null;
      final error = reply['error'];
      entry.error = error != null
          ? error.toString()
          : (status?.toString() ?? 'unknown');
    }
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  // --------------------------------------------------------------- dispose

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _pollTimer?.cancel();
    _pollTimer = null;
    // Release the worker so it can see that the board is gone.
    if (_pause?.isCompleted == false) _pause!.complete();
    _entries.forEach(_cancelJob);
    super.dispose();
  }
}
