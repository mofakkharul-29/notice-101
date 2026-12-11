import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/app/preferences/theme_mode_controller.dart';
import 'package:notice_101/core/localization.dart';
import 'package:notice_101/core/theme/app_tokens.dart';
import 'package:notice_101/features/notices/presentation/notice_board_screen.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';

import 'helpers/fake_notices_repository.dart';
import 'helpers/pump_notice_app.dart';

Future<void> _settleLoad(WidgetTester tester) =>
    pumpFor(tester, const Duration(milliseconds: 200));

ThemeData _screenTheme(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(NoticeBoardScreen)));

void main() {
  setUpAll(initTestLocalization);

  testWidgets('Bangla locale localizes chrome, notices and digits', (
    tester,
  ) async {
    await pumpNoticeApp(tester, locale: AppLocales.bangla);
    await _settleLoad(tester);

    expect(find.text('নোটিশ বোর্ড'), findsOneWidget);
    expect(find.text('মধ্যবর্তী পরীক্ষার সময়সূচি প্রকাশিত'), findsOneWidget);
    expect(find.text('অপঠিত'), findsOneWidget);
    expect(find.text('৩টি অপঠিত'), findsOneWidget);
    expect(find.text('Midterm exam schedule published'), findsNothing);

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(
      find.text('মধ্যবর্তী পরীক্ষার সময়সূচি এখন ১০১ নম্বর কক্ষের বাইরে।'),
      findsOneWidget,
    );
    expect(find.text('পঠিত হিসেবে চিহ্নিত'), findsOneWidget);
  });

  testWidgets('time is never invented: non-ISO values are shown as provided', (
    tester,
  ) async {
    final notices = sampleNotices();
    final repo = FakeNoticesRepository(
      notices: [
        notices.first.copyWith(
          publishedAt: 'Sunday morning',
          category: 'robotics',
        ),
      ],
    );
    await pumpNoticeApp(tester, repository: repo);
    await _settleLoad(tester);

    expect(find.text('Sunday morning'), findsOneWidget);
    // Unknown category: provided text, neutral icon, nothing fabricated.
    expect(find.text('robotics'), findsOneWidget);
  });

  testWidgets('saved dark preference applies the dark ink theme', (
    tester,
  ) async {
    await pumpNoticeApp(
      tester,
      storedPreferences: {ThemeModeController.storageKey: 'dark'},
    );
    await _settleLoad(tester);

    final theme = _screenTheme(tester);
    expect(theme.brightness, Brightness.dark);
    expect(theme.extension<AppTokens>()?.card, AppTokens.dark.card);
    expect(theme.scaffoldBackgroundColor, AppTokens.dark.page);
  });

  testWidgets('preferences sheet switches theme (persisted) and language', (
    tester,
  ) async {
    final app = await pumpNoticeApp(tester);
    await _settleLoad(tester);
    expect(_screenTheme(tester).brightness, Brightness.light);

    await tester.tap(find.byKey(NoticeKeys.preferences));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(NoticeKeys.themeDark));
    await tester.pumpAndSettle();
    expect(app.preferences.getString(ThemeModeController.storageKey), 'dark');
    expect(_screenTheme(tester).brightness, Brightness.dark);

    await tester.tap(find.byKey(NoticeKeys.languageBn));
    await tester.pumpAndSettle();
    expect(find.text('পছন্দসমূহ'), findsOneWidget);
    expect(find.text('নোটিশ বোর্ড'), findsOneWidget);
  });

  testWidgets('large Bangla text (2x) lays out without overflow', (
    tester,
  ) async {
    setTextScale(tester, 2);
    await pumpNoticeApp(
      tester,
      locale: AppLocales.bangla,
      logicalSize: const Size(360, 780),
    );
    await _settleLoad(tester);
    expect(tester.takeException(), isNull);

    // Large text pushes the card below the fold: scroll it into view first.
    // Missed taps are fatal (test/widgets/flutter_test_config.dart).
    final card = find.byKey(NoticeKeys.notice('n_001'));
    await tester.ensureVisible(card);
    await tester.pump();
    expect(card.hitTestable(), findsOneWidget);
    await tester.tap(card);
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    // The tap really opened the card, and the opened body fits on screen.
    final body = find.byKey(NoticeKeys.noticeBody('n_001'));
    expect(body, findsOneWidget);
    expect(
      find.text('মধ্যবর্তী পরীক্ষার সময়সূচি এখন ১০১ নম্বর কক্ষের বাইরে।'),
      findsOneWidget,
    );
    await tester.ensureVisible(body);
    await tester.pump();
    final bodyRect = tester.getRect(body);
    expect(bodyRect.left, greaterThanOrEqualTo(0));
    expect(bodyRect.right, lessThanOrEqualTo(360));
    expect(bodyRect.top, greaterThanOrEqualTo(0));
    expect(bodyRect.bottom, lessThanOrEqualTo(780));
    expect(tester.takeException(), isNull);

    // The header scrolled away with the content; scroll back to reach it.
    final preferences = find.byKey(NoticeKeys.preferences);
    await tester.scrollUntilVisible(
      preferences,
      -200,
      scrollable: find
          .descendant(
            of: find.byKey(NoticeKeys.noticeList),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    await tester.tap(preferences);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('interactive controls meet the 48dp touch target', (
    tester,
  ) async {
    await pumpNoticeApp(tester);
    await _settleLoad(tester);

    for (final key in [
      NoticeKeys.preferences,
      NoticeKeys.debugControls,
      NoticeKeys.filterAll,
      NoticeKeys.filterUnread,
      NoticeKeys.markAllRead,
      NoticeKeys.notice('n_001'),
    ]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
      expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('screen reader hears unread/read and expanded state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpNoticeApp(tester);
    await _settleLoad(tester);

    expect(
      find.bySemanticsLabel(RegExp(r'^Unread\. Exam\. Midterm exam')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Read\. Library\. Library hours')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Read\. Exam\. Midterm.*Marked as read$', dotAll: true),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
