import 'package:flutter_test/flutter_test.dart';

/// Pumps until [finder] is ready to tap: mounted AND hit-testable at its
/// centre. A newly mounted widget (e.g. a snackbar action during its
/// entrance animation) is found before it can receive the tap. Shared by the phone journey and
/// widget regression tests.
///
/// [idle] runs between pumps (real-time delay on device; omit in fake-async
/// widget tests).
Future<void> pumpUntilReady(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
  Future<void> Function()? idle,
}) async {
  const step = Duration(milliseconds: 16);
  var waited = Duration.zero;
  final ready = finder.hitTestable();
  while (ready.evaluate().isEmpty) {
    if (waited >= timeout) {
      throw TestFailure('Not ready to tap after $timeout: $finder');
    }
    await tester.pump(step);
    if (idle != null) await idle();
    waited += step;
  }
}
