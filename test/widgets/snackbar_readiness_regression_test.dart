import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';

import '../../integration_test/support/readiness.dart';
import 'helpers/fake_notices_repository.dart';
import 'helpers/pump_notice_app.dart';

/// Phone failure (prompt 12): the rollback snackbar's Retry action is in the
/// tree before its entrance animation makes it hit-testable. Waiting only for
/// "found" then tapping/asserting hit-testability is a race.
void main() {
  setUpAll(initTestLocalization);

  testWidgets('waits through snackbar entrance until Retry is tappable', (
    tester,
  ) async {
    final repo = FakeNoticesRepository()..failNextSave();
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));

    await tester.tap(find.byKey(NoticeKeys.notice('n_001')));
    final retry = find.byKey(NoticeKeys.retrySave);
    // Like the journey's pumpUntilFound: stop at the first frame it mounts.
    while (retry.evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Mounted but still entering: the race the phone hit.
    expect(retry, findsOneWidget);
    expect(retry.hitTestable(), findsNothing);

    await pumpUntilReady(tester, retry);
    expect(retry.hitTestable(), findsOneWidget);

    // Rolled back with the body still open, then Retry saves.
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);
    expect(find.text('3 unread'), findsOneWidget);
    await tester.tap(retry);
    await pumpFor(tester, const Duration(seconds: 1));
    expect(repo.markReadCalls, 2);
    expect(find.text('2 unread'), findsOneWidget);
    expect(find.byKey(NoticeKeys.noticeBody('n_001')), findsOneWidget);
  });
}
