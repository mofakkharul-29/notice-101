import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Taps [control] inside the modal bottom sheet found by [sheet], then makes
/// sure the sheet is closed. Shared by the phone journey and the widget
/// regression test so both exercise exactly the same dismissal logic.
///
/// [idle] runs between pumps (real-time delay on device; omit in fake-async
/// widget tests).
Future<void> tapSheetControlAndClose(
  WidgetTester tester, {
  required Finder sheet,
  required Finder control,
  Duration afterTap = const Duration(milliseconds: 200),
  Duration timeout = const Duration(seconds: 10),
  Future<void> Function()? idle,
}) async {
  final sheetElements = sheet.evaluate();
  if (sheetElements.isEmpty) {
    throw TestFailure('Sheet is not open: $sheet');
  }
  // Capture the sheet's own route before tapping. A control such as Reset
  // pops the sheet itself; during its exit animation the sheet widget is
  // still in the tree, so "widget present" must not be taken as "open".
  final route = ModalRoute.of(sheetElements.first);
  if (route == null) throw TestFailure('No route hosts $sheet');

  await tester.tap(control);
  await tester.pump(afterTap);

  // Pop only this sheet, and only while it is still the top route. Never
  // pop by context: if the sheet is already leaving, that would remove the
  // page underneath (the GoRouter root, which then asserts).
  if (route.isCurrent) {
    route.navigator!.pop();
  }

  // Await real dismissal: the route leaves the navigator, then the widget
  // leaves the tree.
  var waited = Duration.zero;
  const step = Duration(milliseconds: 100);
  while (route.isActive || sheet.evaluate().isNotEmpty) {
    if (waited >= timeout) {
      throw TestFailure('Sheet still open after $timeout: $sheet');
    }
    await tester.pump(step);
    if (idle != null) await idle();
    waited += step;
  }
}
