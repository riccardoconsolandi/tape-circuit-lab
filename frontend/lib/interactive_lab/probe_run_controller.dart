import 'dart:async';

/// A single probe execution: the future producing the result and a callback
/// used to cancel the underlying work.
class ProbeJob {
  final Future<Map<String, dynamic>> result;
  final Future<void> Function() cancel;

  ProbeJob({required this.result, required this.cancel});
}

/// Coordinates probe runs so that only the most recent request can deliver
/// results or errors.
class ProbeRunController {
  final void Function(Map<String, dynamic>) onResult;
  final void Function(Object) onError;

  int _generation = 0;
  ProbeJob? _currentJob;
  bool _disposed = false;

  ProbeRunController({required this.onResult, required this.onError});

  /// Invalidates the previous generation immediately and starts a new job
  /// without awaiting its result.
  Future<void> run(Future<ProbeJob> Function() begin, {int? revision}) async {
    if (_disposed) return;

    final generation = ++_generation;
    _cancelCurrent();

    final ProbeJob job;
    try {
      job = await begin();
    } catch (error) {
      _reportError(generation, error);
      return;
    }

    if (_disposed || generation != _generation) {
      job.result.then<void>((_) {}, onError: (Object _) {});
      _cancelJob(job);
      return;
    }

    _currentJob = job;

    final Future<void> completion = job.result.then<void>(
      (Map<String, dynamic> value) {
        _handleResult(generation, value, revision);
      },
      onError: (Object error) {
        _handleError(generation, error);
      },
    );

    // Never leave a late/stale failure unhandled.
    completion.catchError((Object _) {});
  }

  /// Cancels the current job and drops its results.
  void invalidate() {
    if (_disposed) return;
    _generation++;
    _cancelCurrent();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelCurrent();
  }

  void _cancelCurrent() {
    final ProbeJob? job = _currentJob;
    _currentJob = null;
    if (job != null) _cancelJob(job);
  }

  void _cancelJob(ProbeJob job) {
    try {
      final Future<void> cancelled = job.cancel();
      cancelled.catchError((Object _) {});
    } catch (_) {
      // Cancellation is best-effort; ignore synchronous failures.
    }
  }

  void _handleResult(
    int generation,
    Map<String, dynamic> value,
    int? revision,
  ) {
    if (_disposed || generation != _generation) return;

    if (revision != null) {
      final Object? captured = value['revision'];
      if (captured is! int || captured != revision) {
        _reportError(
          generation,
          StateError(
            'Probe result revision mismatch: expected $revision, got $captured',
          ),
        );
        return;
      }
    }

    onResult(value);
  }

  void _handleError(int generation, Object error) {
    _reportError(generation, error);
  }

  void _reportError(int generation, Object error) {
    if (_disposed || generation != _generation) return;
    onError(error);
  }
}
