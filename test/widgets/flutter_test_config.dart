import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Applies to every test under test/widgets/: a tap that misses its target
/// (e.g. an offscreen card) fails the test instead of printing a warning.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
