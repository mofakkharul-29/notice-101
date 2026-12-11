import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/presentation/notice_board_screen.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';
import 'package:notice_101/features/notices/presentation/widgets/debug_controls_sheet.dart';
import 'package:notice_101/features/notices/presentation/widgets/preferences_sheet.dart';

import '../../integration_test/support/sheet_dismissal.dart';
import 'helpers/fake_notices_repository.dart';
import 'helpers/pump_notice_app.dart';

/// Phone failure (prompt 10): the reset tile pops its own sheet; the journey
/// helper then saw the outgoing sheet still in the tree and popped again,
/// removing the only GoRouter page ("You have popped the last page off of the
/// stack"). These tests drive the shared helper used by the phone journey.
void main() {
  setUpAll(initTestLocalization);

  testWidgets('reset auto-closes the sheet; helper must not pop the board', (
    tester,
  ) async {
    final repo = FakeNoticesRepository();
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));

    await tester.tap(find.byKey(NoticeKeys.debugControls));
    await tester.pumpAndSettle();

    await tapSheetControlAndClose(
      tester,
      sheet: find.byType(DebugControlsSheet),
      control: find.byKey(NoticeKeys.resetFixtures),
    );
    await pumpFor(tester, const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.byType(DebugControlsSheet), findsNothing);
    expect(find.byType(NoticeBoardScreen), findsOneWidget);
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);
  });

  testWidgets('a control that keeps the sheet open is closed exactly once', (
    tester,
  ) async {
    await pumpNoticeApp(tester);
    await pumpFor(tester, const Duration(milliseconds: 200));

    await tester.tap(find.byKey(NoticeKeys.debugControls));
    await tester.pumpAndSettle();

    await tapSheetControlAndClose(
      tester,
      sheet: find.byType(DebugControlsSheet),
      control: find.byKey(NoticeKeys.failNextSave),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(DebugControlsSheet), findsNothing);
    expect(find.byType(NoticeBoardScreen), findsOneWidget);
  });

  testWidgets('language switch inside preferences, then close once', (
    tester,
  ) async {
    await pumpNoticeApp(tester);
    await pumpFor(tester, const Duration(milliseconds: 200));

    await tester.tap(find.byKey(NoticeKeys.preferences));
    await tester.pumpAndSettle();
    // Locale rebuild happens while the sheet is open.
    await tester.tap(find.byKey(NoticeKeys.languageBn));
    await tester.pumpAndSettle();
    expect(find.text('নোটিশ বোর্ড'), findsOneWidget);

    await tapSheetControlAndClose(
      tester,
      sheet: find.byType(PreferencesSheet),
      control: find.byKey(NoticeKeys.languageEn),
    );
    await pumpFor(tester, const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.byType(PreferencesSheet), findsNothing);
    expect(find.byType(NoticeBoardScreen), findsOneWidget);
    expect(find.text('Notice board'), findsOneWidget);
  });
}
