import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tape_circuit_lab/interactive_lab/probe_run_controller.dart';

void main() {
  group('ProbeRunController', () {
    late ProbeRunController controller;
    late List<Map<String, dynamic>> results;
    late List<Object> errors;

    setUp(() {
      results = [];
      errors = [];
      controller = ProbeRunController(
        onResult: (r) => results.add(r),
        onError: (e) => errors.add(e),
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('delivers a successful result exactly once', () async {
      final completer = Completer<Map<String, dynamic>>();

      await controller.run(() async {
        return ProbeJob(result: completer.future, cancel: () async {});
      });

      expect(results, isEmpty);

      completer.complete({'voltage': 3.3});

      // Let microtasks flush so the controller processes the result.
      await Future<void>.delayed(Duration.zero);

      expect(results, hasLength(1));
      expect(results.first, {'voltage': 3.3});
      expect(errors, isEmpty);
    });

    test('delivers an error exactly once', () async {
      final completer = Completer<Map<String, dynamic>>();

      await controller.run(() async {
        return ProbeJob(result: completer.future, cancel: () async {});
      });

      completer.completeError(StateError('probe failure'));

      await Future<void>.delayed(Duration.zero);

      expect(results, isEmpty);
      expect(errors, hasLength(1));
      expect(errors.first, isA<StateError>());
    });

    test('rejects a response with a different captured revision', () async {
      final completer = Completer<Map<String, dynamic>>();
      await controller.run(
        () async => ProbeJob(result: completer.future, cancel: () async {}),
        revision: 7,
      );
      completer.complete({'revision': 6});
      await Future<void>.delayed(Duration.zero);
      expect(results, isEmpty);
      expect(errors, hasLength(1));
    });

    test('superseded job cancel callback is called', () async {
      final firstCancelCompleter = Completer<void>();

      final firstResultCompleter = Completer<Map<String, dynamic>>();
      final secondResultCompleter = Completer<Map<String, dynamic>>();

      // First run
      await controller.run(() async {
        return ProbeJob(
          result: firstResultCompleter.future,
          cancel: () async {
            firstCancelCompleter.complete();
          },
        );
      });

      // Second run supersedes the first
      await controller.run(() async {
        return ProbeJob(
          result: secondResultCompleter.future,
          cancel: () async {
            // The current job may later be cancelled during disposal.
          },
        );
      });

      // The first job should have been cancelled
      await firstCancelCompleter.future;

      // Completing the first job after cancellation must NOT deliver a result
      firstResultCompleter.complete({'stale': true});
      await Future<void>.delayed(Duration.zero);

      expect(
        results,
        isEmpty,
        reason: 'Stale result from cancelled job must not be delivered',
      );

      // The second job is still current
      secondResultCompleter.complete({'fresh': true});
      await Future<void>.delayed(Duration.zero);

      expect(results, hasLength(1));
      expect(results.first, {'fresh': true});
    });

    test('late-start race: obsolete job is cancelled immediately', () async {
      // First run starts a job
      final firstResultCompleter = Completer<Map<String, dynamic>>();
      await controller.run(() async {
        return ProbeJob(
          result: firstResultCompleter.future,
          cancel: () async {},
        );
      });

      // Second run begins — but its begin() resolves late (simulated by
      // a Completer that we complete after the second run() call returns).
      final lateBeginCompleter = Completer<ProbeJob>();
      final lateJobCancelCompleter = Completer<void>();

      final runFuture = controller.run(() async {
        return lateBeginCompleter.future;
      });

      // Third run supersedes the second before its begin() resolves.
      final thirdResultCompleter = Completer<Map<String, dynamic>>();
      await controller.run(() async {
        return ProbeJob(
          result: thirdResultCompleter.future,
          cancel: () async {},
        );
      });

      // Now resolve the second run's begin() — it should be detected as
      // obsolete and cancelled immediately.
      lateBeginCompleter.complete(
        ProbeJob(
          result: Completer<Map<String, dynamic>>().future,
          cancel: () async {
            lateJobCancelCompleter.complete();
          },
        ),
      );

      // Wait for the second run future to complete (it should not throw).
      await runFuture;

      // The late-starting job should have been cancelled
      await lateJobCancelCompleter.future;

      // Only the third job's result should be deliverable
      thirdResultCompleter.complete({'third': true});
      await Future<void>.delayed(Duration.zero);

      expect(results, hasLength(1));
      expect(results.first, {'third': true});
    });

    test('result arriving after invalidate is not delivered', () async {
      final completer = Completer<Map<String, dynamic>>();

      await controller.run(() async {
        return ProbeJob(result: completer.future, cancel: () async {});
      });

      controller.invalidate();

      completer.complete({'after_invalidate': true});
      await Future<void>.delayed(Duration.zero);

      expect(
        results,
        isEmpty,
        reason: 'Result after invalidate must not be delivered',
      );
      expect(errors, isEmpty);
    });

    test('late-starting obsolete job consumes asynchronous errors', () async {
      final start = Completer<ProbeJob>();
      final result = Completer<Map<String, dynamic>>();
      final pending = controller.run(() => start.future);
      controller.invalidate();
      start.complete(ProbeJob(result: result.future, cancel: () async {}));
      await pending;
      result.completeError(StateError('late failure'));
      await Future<void>.delayed(Duration.zero);
      expect(results, isEmpty);
      expect(errors, isEmpty);
    });

    test('result arriving after dispose is not delivered', () async {
      final completer = Completer<Map<String, dynamic>>();

      await controller.run(() async {
        return ProbeJob(result: completer.future, cancel: () async {});
      });

      controller.dispose();

      completer.complete({'after_dispose': true});
      await Future<void>.delayed(Duration.zero);

      expect(
        results,
        isEmpty,
        reason: 'Result after dispose must not be delivered',
      );
      expect(errors, isEmpty);
    });

    test('error arriving after invalidate is not delivered', () async {
      final completer = Completer<Map<String, dynamic>>();

      await controller.run(() async {
        return ProbeJob(result: completer.future, cancel: () async {});
      });

      controller.invalidate();

      completer.completeError(StateError('late error'));
      await Future<void>.delayed(Duration.zero);

      expect(
        errors,
        isEmpty,
        reason: 'Error after invalidate must not be delivered',
      );
    });

    test('multiple controller instances are independent', () async {
      final resultsA = <Map<String, dynamic>>[];
      final resultsB = <Map<String, dynamic>>[];

      final controllerA = ProbeRunController(
        onResult: (r) => resultsA.add(r),
        onError: (e) => resultsA.add(e as Map<String, dynamic>),
      );
      final controllerB = ProbeRunController(
        onResult: (r) => resultsB.add(r),
        onError: (e) => resultsB.add(e as Map<String, dynamic>),
      );

      final completerA = Completer<Map<String, dynamic>>();
      final completerB = Completer<Map<String, dynamic>>();

      await controllerA.run(() async {
        return ProbeJob(result: completerA.future, cancel: () async {});
      });

      await controllerB.run(() async {
        return ProbeJob(result: completerB.future, cancel: () async {});
      });

      // Complete only A
      completerA.complete({'a': 1});
      await Future<void>.delayed(Duration.zero);

      expect(resultsA, hasLength(1));
      expect(resultsA.first, {'a': 1});
      expect(resultsB, isEmpty);

      // Complete B
      completerB.complete({'b': 2});
      await Future<void>.delayed(Duration.zero);

      expect(resultsB, hasLength(1));
      expect(resultsB.first, {'b': 2});

      controllerA.dispose();
      controllerB.dispose();
    });

    test('invalidate cancels the current job', () async {
      final cancelCompleter = Completer<void>();
      final resultCompleter = Completer<Map<String, dynamic>>();

      await controller.run(() async {
        return ProbeJob(
          result: resultCompleter.future,
          cancel: () async {
            cancelCompleter.complete();
          },
        );
      });

      controller.invalidate();

      await cancelCompleter.future;

      // Completing the result after invalidate must not deliver
      resultCompleter.complete({'should_not_appear': true});
      await Future<void>.delayed(Duration.zero);

      expect(results, isEmpty);
    });
  });
}
