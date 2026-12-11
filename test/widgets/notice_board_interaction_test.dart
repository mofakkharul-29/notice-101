import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';
import 'package:notice_101/features/notices/presentation/widgets/debug_controls_sheet.dart';

import 'helpers/fake_notices_repository.dart';
import 'helpers/pump_notice_app.dart';

Future<FakeNoticesRepository> _loaded(
  WidgetTester tester, {
  Duration saveDelay = Duration.zero,
}) async {
  final repo = FakeNoticesRepository(saveDelay: saveDelay);
  await pumpNoticeApp(tester, repository: repo);
  await pumpFor(tester, const Duration(milliseconds: 200));
  return repo;
}

Finder _newBadgeIn(String id) => find.descendant(
  of: find.byKey(NoticeKeys.notice(id)),
  matching: find.text('New'),
);

void main() {
  setUpAll(initTestLocalization);

  testWidgets('opening an unread notice expands inline and marks it read', (
    tester,
  ) async {
    final repo = await _loaded(tester);
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsNothing);
    expect(_newBadgeIn('n_001'), findsOneWidget);

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(milliseconds: 400));

    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);
    expect(
      find.text('The midterm timetable is now on the board outside room 101.'),
      findsOneWidget,
    );
    expect(_newBadgeIn('n_001'), findsNothing);
    expect(find.text('Marked as read'), findsOneWidget);
    expect(find.text('2 unread'), findsOneWidget);
    expect(repo.markReadCalls, 1);

    // Collapse never marks unread.
    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsNothing);
    expect(_newBadgeIn('n_001'), findsNothing);
    expect(repo.markReadCalls, 1);
  });

  testWidgets('only one notice is expanded at a time', (tester) async {
    await _loaded(tester);
    await tester.tap(find.byKey(NoticeKeys.notice('n_003')));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.byKey(NoticeKeys.noticeBody('n_003')), findsOneWidget);

    await tester.tap(find.byKey(NoticeKeys.notice('n_002')));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.byKey(NoticeKeys.noticeBody('n_002')), findsOneWidget);
    expect(find.byKey(NoticeKeys.noticeBody('n_003')), findsNothing);
  });

  testWidgets('while a save is pending, writes are disabled and status shows', (
    tester,
  ) async {
    final repo = await _loaded(
      tester,
      saveDelay: const Duration(milliseconds: 650),
    );

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(milliseconds: 100));

    expect(find.text('Saving…'), findsWidgets);
    final markAll = tester.widget<TextButton>(
      find.byKey(NoticeKeys.markAllRead),
    );
    expect(markAll.onPressed, isNull);

    // A repeat tap on the saving card and a tap on another unread card are
    // ignored: no collapse, no competing save.
    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await tester.tap(find.byKey(NoticeKeys.notice('n_002')));
    await pumpFor(tester, const Duration(milliseconds: 100));
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);
    expect(find.byKey(NoticeKeys.noticeBody('n_002')), findsNothing);

    await pumpFor(tester, const Duration(milliseconds: 700));
    expect(repo.markReadCalls, 1);
    expect(find.text('Marked as read'), findsOneWidget);
  });

  testWidgets('failed save rolls back, shows friendly snackbar, Retry saves '
      'without collapsing', (tester) async {
    final repo = await _loaded(tester);

    // Arm the failure through the clearly-labelled mock controls.
    await tester.tap(find.byKey(NoticeKeys.debugControls));
    await tester.pumpAndSettle();
    expect(find.text('Mock controls'), findsWidgets);
    expect(find.text('Testing only'), findsOneWidget);
    await tester.tap(find.byKey(NoticeKeys.failNextSave));
    await tester.pump();
    Navigator.of(tester.element(find.byType(DebugControlsSheet))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(seconds: 1));

    expect(find.byKey(NoticeKeys.saveErrorSnackbar), findsOneWidget);
    expect(
      find.text("That change didn't save. We've put it back as it was."),
      findsOneWidget,
    );
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);
    expect(_newBadgeIn('n_001'), findsOneWidget);
    expect(find.text('3 unread'), findsOneWidget);
    expect(find.text('Not saved yet. Still unread.'), findsOneWidget);

    await tester.tap(find.byKey(NoticeKeys.retrySave));
    await pumpFor(tester, const Duration(seconds: 1));

    expect(repo.markReadCalls, 2);
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);
    expect(_newBadgeIn('n_001'), findsNothing);
    expect(find.text('2 unread'), findsOneWidget);
    expect(find.byKey(NoticeKeys.saveErrorSnackbar), findsNothing);
  });

  testWidgets('Unread filter pins the open card until leaving the filter', (
    tester,
  ) async {
    await _loaded(tester);

    await tester.tap(find.byKey(NoticeKeys.filterUnread));
    await pumpFor(tester, const Duration(milliseconds: 300));
    expect(find.byKey(NoticeKeys.notice('n_003')), findsNothing);
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);

    await tester.tap(find.byKey(NoticeKeys.filterAll));
    await pumpFor(tester, const Duration(milliseconds: 300));
    await tester.tap(find.byKey(NoticeKeys.filterUnread));
    await pumpFor(tester, const Duration(milliseconds: 300));
    expect(find.byKey(NoticeKeys.notice('n_001')), findsNothing);
    expect(find.byKey(NoticeKeys.notice('n_002')), findsOneWidget);
  });

  testWidgets('Mark all read in Unread shows the caught-up state', (
    tester,
  ) async {
    final repo = await _loaded(tester);
    await tester.tap(find.byKey(NoticeKeys.filterUnread));
    await pumpFor(tester, const Duration(milliseconds: 300));

    await tester.tap(find.byKey(NoticeKeys.markAllRead));
    await pumpFor(tester, const Duration(milliseconds: 400));

    expect(repo.markAllReadCalls, 1);
    expect(find.byKey(NoticeKeys.stateCaughtUp), findsOneWidget);
    expect(find.text("You're all caught up"), findsWidgets);
    final markAll = tester.widget<TextButton>(
      find.byKey(NoticeKeys.markAllRead),
    );
    expect(markAll.onPressed, isNull);

    await tester.tap(find.byKey(NoticeKeys.showAll));
    await pumpFor(tester, const Duration(milliseconds: 300));
    expect(find.byKey(NoticeKeys.notice('n_003')), findsOneWidget);
  });
}
