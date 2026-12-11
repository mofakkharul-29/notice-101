import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/core/localization.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';

import 'helpers/fake_notices_repository.dart';
import 'helpers/pump_notice_app.dart';

/// Regressions from the parent integration review (prompt 07).
void main() {
  setUpAll(initTestLocalization);

  FakeNoticesRepository oneNotice({
    String publishedAt = '2026-12-10T09:30:00Z',
    String category = 'exams',
  }) => FakeNoticesRepository(
    notices: [
      sampleNotices().first.copyWith(
        publishedAt: publishedAt,
        category: category,
      ),
    ],
  );

  group('supplied HH:mm:ss publishedAt is shown as a localized time', () {
    testWidgets('English', (tester) async {
      await pumpNoticeApp(
        tester,
        repository: oneNotice(publishedAt: '09:45:00'),
      );
      await pumpFor(tester, const Duration(milliseconds: 200));

      expect(find.text('9:45 AM'), findsOneWidget);
      expect(find.text('09:45:00'), findsNothing);
    });

    testWidgets('Bangla digits', (tester) async {
      await pumpNoticeApp(
        tester,
        repository: oneNotice(publishedAt: '09:45:00'),
        locale: AppLocales.bangla,
      );
      await pumpFor(tester, const Duration(milliseconds: 200));

      expect(find.text('৯:৪৫'), findsOneWidget);
      expect(find.text('09:45:00'), findsNothing);
    });
  });

  group('every real fixture category is localized', () {
    // Categories present in assets/data/notices.json: classes, exams, general.
    const expected = {
      'classes': ('Classes', 'ক্লাস'),
      'exams': ('Exam', 'পরীক্ষা'),
      'general': ('General', 'সাধারণ'),
    };
    for (final entry in expected.entries) {
      testWidgets('${entry.key} (en/bn)', (tester) async {
        await pumpNoticeApp(tester, repository: oneNotice(category: entry.key));
        await pumpFor(tester, const Duration(milliseconds: 200));
        expect(find.text(entry.value.$1), findsOneWidget);
      });
      testWidgets('${entry.key} (bn)', (tester) async {
        await pumpNoticeApp(
          tester,
          repository: oneNotice(category: entry.key),
          locale: AppLocales.bangla,
        );
        await pumpFor(tester, const Duration(milliseconds: 200));
        expect(find.text(entry.value.$2), findsOneWidget);
        expect(find.text(entry.key), findsNothing);
      });
    }
  });

  testWidgets(
    'reset busy (isRefreshing) visibly disables writes and mock mutations, '
    'not filters or preferences',
    (tester) async {
      final repo = FakeNoticesRepository();
      await pumpNoticeApp(tester, repository: repo);
      await pumpFor(tester, const Duration(milliseconds: 200));

      repo.fetchDelay = const Duration(seconds: 5);
      await tester.tap(find.byKey(NoticeKeys.debugControls));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(NoticeKeys.resetFixtures));
      await pumpFor(tester, const Duration(milliseconds: 500));

      InkWell card(String id) =>
          tester.widget<InkWell>(find.byKey(NoticeKeys.notice(id)));
      expect(card('n_001').onTap, isNull, reason: 'unread card');
      expect(card('n_003').onTap, isNull, reason: 'read card');
      expect(
        tester.widget<TextButton>(find.byKey(NoticeKeys.markAllRead)).onPressed,
        isNull,
      );
      expect(
        tester.widget<InkWell>(find.byKey(NoticeKeys.filterUnread)).onTap,
        isNotNull,
      );
      expect(
        tester.widget<IconButton>(find.byKey(NoticeKeys.preferences)).onPressed,
        isNotNull,
      );

      await tester.tap(find.byKey(NoticeKeys.debugControls));
      await pumpFor(tester, const Duration(milliseconds: 500));
      for (final key in [
        NoticeKeys.failNextLoad,
        NoticeKeys.failNextSave,
        NoticeKeys.resetFixtures,
      ]) {
        expect(
          tester.widget<ListTile>(find.byKey(key)).enabled,
          isFalse,
          reason: '$key',
        );
      }
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(NoticeKeys.emptyResponse))
            .onChanged,
        isNull,
      );

      // Drain the reset reload.
      await pumpFor(tester, const Duration(seconds: 5));
      expect(card('n_001').onTap, isNotNull);
    },
  );
}
