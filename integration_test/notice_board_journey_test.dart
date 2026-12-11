// Real-app phone journey: real bootstrap, local mock repository (Dio mock
// adapter, 5 s fetch, ~650 ms save), real SharedPreferences. No backend.
//
// Run on the Android test phone (parent only):
//   flutter test integration_test/notice_board_journey_test.dart -d <device>
//
// Not covered here (manual phone checks): first-load error after a cold start,
// airplane-mode offline/reconnect, and persistence across process restart.
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:notice_101/features/notices/presentation/notice_board_screen.dart';
import 'package:notice_101/features/notices/presentation/notice_board_state.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';
import 'package:notice_101/features/notices/presentation/notices_controller.dart';
import 'package:notice_101/features/notices/presentation/widgets/debug_controls_sheet.dart';
import 'package:notice_101/features/notices/presentation/widgets/preferences_sheet.dart';
import 'package:notice_101/main.dart' as app;

import 'support/readiness.dart';
import 'support/sheet_dismissal.dart';

Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 15),
  String reason = 'condition',
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw TestFailure('Timed out after $timeout waiting for $reason');
}

Future<void> pumpUntilFound(WidgetTester tester, Finder finder) => pumpUntil(
  tester,
  () => finder.evaluate().isNotEmpty,
  reason: finder.toString(),
);

NoticeBoardState boardState(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(NoticeBoardScreen)))
        .read(noticesControllerProvider);

Finder get _listScrollable => find
    .descendant(
      of: find.byKey(NoticeKeys.noticeList),
      matching: find.byType(Scrollable),
    )
    .first;

/// Header, filters and Mark all read scroll with the list; jump to the top
/// so they are on screen (and built) before tapping.
Future<void> scrollToTop(WidgetTester tester) async {
  tester.state<ScrollableState>(_listScrollable).position.jumpTo(0);
  await tester.pump(const Duration(milliseconds: 200));
}

/// Opening one card can push the next below the viewport (and lazily
/// unbuilt). Scroll from the top until the card's centre is hit-testable.
Future<void> scrollToCard(WidgetTester tester, String id) async {
  await scrollToTop(tester);
  await tester.scrollUntilVisible(
    find.byKey(NoticeKeys.notice(id)),
    250,
    scrollable: _listScrollable,
  );
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> tapCard(WidgetTester tester, String id) async {
  await scrollToCard(tester, id);
  await tester.tap(find.byKey(NoticeKeys.notice(id)));
}

Future<void> tapTopControl(WidgetTester tester, Key key) async {
  await scrollToTop(tester);
  await tester.tap(find.byKey(key));
}

Future<void> realTimeIdle() =>
    Future<void>.delayed(const Duration(milliseconds: 100));

/// Opens Mock controls, taps [control] and closes the sheet exactly once
/// (route-aware; Reset closes the sheet itself). See support/.
Future<void> openDebugSheetAndTap(WidgetTester tester, Key control) async {
  await tapTopControl(tester, NoticeKeys.debugControls);
  await pumpUntilReady(tester, find.byKey(control), idle: realTimeIdle);
  await tester.pump(const Duration(milliseconds: 400));
  await tapSheetControlAndClose(
    tester,
    sheet: find.byType(DebugControlsSheet),
    control: find.byKey(control),
    idle: realTimeIdle,
  );
}

Future<void> pullToRefresh(WidgetTester tester) async {
  await scrollToTop(tester);
  await tester.fling(
    find.byKey(NoticeKeys.noticeList),
    const Offset(0, 500),
    1500,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> waitIdle(WidgetTester tester) => pumpUntil(tester, () {
  final s = boardState(tester);
  return s.hasLoaded && !s.isLoading && !s.isRefreshing && !s.isSaving;
}, reason: 'board idle');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // A tap that misses (e.g. an offscreen card) fails instead of warning.
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets('notice board phone journey', (tester) async {
    await tester.pumpWidget(await app.composeApp());

    // 1. Skeleton for the full five-second fetch.
    await pumpUntilFound(tester, find.byKey(NoticeKeys.stateLoading));
    final skeletonSeen = DateTime.now();
    await pumpUntil(
      tester,
      () => find.byKey(NoticeKeys.stateLoading).evaluate().isEmpty,
      reason: 'skeleton to finish',
    );
    final skeletonFor = DateTime.now().difference(skeletonSeen);
    expect(skeletonFor, greaterThan(const Duration(milliseconds: 4500)));

    // Keep only the Locale value; no element survives the locale rebuild.
    final initialLocale = tester.element(find.byType(NoticeBoardScreen)).locale;

    // Start from the original fixtures (phone may hold earlier read flags).
    await openDebugSheetAndTap(tester, NoticeKeys.resetFixtures);
    await waitIdle(tester);

    final unread = [
      for (final n in boardState(tester).notices)
        if (!n.isRead) n.id,
    ];
    expect(unread.length, greaterThanOrEqualTo(2));
    final first = unread[0];
    final second = unread[1];

    // 2. Inline expand marks read and persists through the save.
    await tapCard(tester, first);
    await pumpUntilFound(tester, find.byKey(NoticeKeys.noticeBody(first)));
    await waitIdle(tester);
    expect(
      boardState(tester).notices.firstWhere((n) => n.id == first).isRead,
      isTrue,
    );

    // 3. Failed save rolls back; snackbar Retry saves; body stays open.
    await openDebugSheetAndTap(tester, NoticeKeys.failNextSave);
    await tapCard(tester, second);
    // Mounted is not tappable: wait through the snackbar entrance.
    await pumpUntilReady(
      tester,
      find.byKey(NoticeKeys.retrySave),
      idle: realTimeIdle,
    );
    expect(find.byKey(NoticeKeys.noticeBody(second)), findsOneWidget);
    // The snackbar may cover the card bottom; Retry is outside the list.
    expect(find.byKey(NoticeKeys.retrySave).hitTestable(), findsOneWidget);
    expect(
      boardState(tester).notices.firstWhere((n) => n.id == second).isRead,
      isFalse,
    );
    await tester.tap(find.byKey(NoticeKeys.retrySave));
    await waitIdle(tester);
    expect(
      boardState(tester).notices.firstWhere((n) => n.id == second).isRead,
      isTrue,
    );
    expect(find.byKey(NoticeKeys.noticeBody(second)), findsOneWidget);

    // Collapse (never marks unread), then mark all read → caught up.
    await tapCard(tester, second);
    await tester.pump(const Duration(milliseconds: 400));
    await tapTopControl(tester, NoticeKeys.markAllRead);
    await waitIdle(tester);
    expect(boardState(tester).unreadCount, 0);
    await tapTopControl(tester, NoticeKeys.filterUnread);
    await pumpUntilFound(tester, find.byKey(NoticeKeys.stateCaughtUp));
    await tapTopControl(tester, NoticeKeys.filterAll);
    await tester.pump(const Duration(milliseconds: 400));

    // 4. Refresh failure keeps existing content.
    await openDebugSheetAndTap(tester, NoticeKeys.failNextLoad);
    await pullToRefresh(tester);
    await pumpUntilFound(tester, find.byKey(NoticeKeys.stateRefreshError));
    await scrollToCard(tester, first);
    expect(find.byKey(NoticeKeys.notice(first)), findsOneWidget);
    await waitIdle(tester);

    // 5. Empty fixture response → friendly no-notices state.
    await openDebugSheetAndTap(tester, NoticeKeys.emptyResponse);
    await tester.pump(const Duration(seconds: 1));
    if (find.byKey(NoticeKeys.stateEmpty).evaluate().isEmpty) {
      await waitIdle(tester);
      await pullToRefresh(tester);
    }
    await pumpUntilFound(tester, find.byKey(NoticeKeys.stateEmpty));
    await waitIdle(tester);

    // 6. Language switch (restored afterwards).
    await tapTopControl(tester, NoticeKeys.preferences);
    await pumpUntilReady(
      tester,
      find.byKey(NoticeKeys.languageBn),
      idle: realTimeIdle,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(NoticeKeys.languageBn));
    await pumpUntilFound(tester, find.text('নোটিশ বোর্ড'));
    // Let the locale rebuild settle, then re-find the control (no element
    // captured before the rebuild) and close the sheet route-aware.
    await tester.pump(const Duration(milliseconds: 400));
    await tapSheetControlAndClose(
      tester,
      sheet: find.byType(PreferencesSheet),
      control: find.byKey(
        initialLocale.languageCode == 'bn'
            ? NoticeKeys.languageBn
            : NoticeKeys.languageEn,
      ),
      idle: realTimeIdle,
    );

    // Restore mock data for the next manual session.
    await openDebugSheetAndTap(tester, NoticeKeys.emptyResponse);
    await waitIdle(tester);
    await openDebugSheetAndTap(tester, NoticeKeys.resetFixtures);
    await waitIdle(tester);
    await scrollToCard(tester, first);
    expect(find.byKey(NoticeKeys.notice(first)), findsOneWidget);
  });
}
