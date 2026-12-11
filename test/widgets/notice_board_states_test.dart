import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:notice_101/features/notices/presentation/notice_keys.dart';

import 'helpers/fake_notices_repository.dart';
import 'helpers/pump_notice_app.dart';

void main() {
  setUpAll(initTestLocalization);

  testWidgets('skeleton stays for the full five-second fetch, then the list', (
    tester,
  ) async {
    final repo = FakeNoticesRepository(fetchDelay: const Duration(seconds: 5));
    await pumpNoticeApp(tester, repository: repo);

    expect(find.byKey(NoticeKeys.stateLoading), findsOneWidget);
    expect(find.text('Getting the latest notices'), findsOneWidget);
    await pumpFor(tester, const Duration(milliseconds: 4800));
    expect(find.byKey(NoticeKeys.stateLoading), findsOneWidget);
    expect(find.byKey(NoticeKeys.notice('n_001')), findsNothing);

    await pumpFor(tester, const Duration(milliseconds: 400));
    expect(find.byKey(NoticeKeys.stateLoading), findsNothing);
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);
    expect(find.text('Midterm exam schedule published'), findsOneWidget);
    expect(find.text('3 unread'), findsOneWidget);
    expect(repo.fetchCalls, 1);
  });

  testWidgets('reduced motion: skeleton is static so frames settle', (
    tester,
  ) async {
    setReducedMotion(tester);
    final repo = FakeNoticesRepository(fetchDelay: const Duration(seconds: 5));
    await pumpNoticeApp(tester, repository: repo);

    // Would time out if the pulse animation kept scheduling frames.
    await tester.pumpAndSettle();
    expect(find.byKey(NoticeKeys.stateLoading), findsOneWidget);

    await pumpFor(tester, const Duration(seconds: 5));
  });

  testWidgets('first-load failure shows friendly error and Retry recovers', (
    tester,
  ) async {
    final repo = FakeNoticesRepository()..failNextLoad();
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));

    expect(find.byKey(NoticeKeys.stateError), findsOneWidget);
    expect(find.text("Notices didn't load"), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);

    await tester.tap(find.byKey(NoticeKeys.retryLoad));
    await pumpFor(tester, const Duration(milliseconds: 300));

    expect(find.byKey(NoticeKeys.stateError), findsNothing);
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);
  });

  testWidgets('offline first-load failure explains the connection', (
    tester,
  ) async {
    final repo = FakeNoticesRepository()
      ..loadFailureKind = NoticeFailureKind.offline
      ..failNextLoad();
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));

    expect(find.byKey(NoticeKeys.stateError), findsOneWidget);
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.byKey(NoticeKeys.retryLoad), findsOneWidget);
    // Header must not keep claiming an ongoing fetch after the failure.
    expect(find.text('Getting the latest notices'), findsNothing);
    expect(find.text('Offline · no notices loaded yet'), findsOneWidget);
  });

  testWidgets('first-load error header is error-aware; Retry shows loading', (
    tester,
  ) async {
    final repo = FakeNoticesRepository()..failNextLoad();
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));

    expect(find.text('Getting the latest notices'), findsNothing);
    expect(find.text('No notices loaded yet'), findsOneWidget);

    repo.fetchDelay = const Duration(seconds: 5);
    await tester.tap(find.byKey(NoticeKeys.retryLoad));
    await pumpFor(tester, const Duration(milliseconds: 200));
    expect(find.text('Getting the latest notices'), findsOneWidget);
    expect(find.byKey(NoticeKeys.stateLoading), findsOneWidget);

    await pumpFor(tester, const Duration(seconds: 5));
    expect(find.text('3 unread'), findsOneWidget);
  });

  testWidgets('empty response shows the no-notices state', (tester) async {
    final repo = FakeNoticesRepository()..emptyResponse = true;
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));

    expect(find.byKey(NoticeKeys.stateEmpty), findsOneWidget);
    expect(find.text('No notices yet'), findsOneWidget);
    expect(find.byKey(NoticeKeys.filterAll), findsNothing);
  });

  testWidgets('pull-to-refresh failure keeps existing notices visible', (
    tester,
  ) async {
    final repo = FakeNoticesRepository();
    await pumpNoticeApp(tester, repository: repo);
    await pumpFor(tester, const Duration(milliseconds: 200));
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);

    repo.failNextLoad();
    await tester.fling(
      find.byKey(NoticeKeys.notice('n_001')),
      const Offset(0, 400),
      1200,
    );
    await pumpFor(tester, const Duration(seconds: 2));

    expect(repo.fetchCalls, 2);
    expect(find.byKey(NoticeKeys.stateRefreshError), findsOneWidget);
    expect(
      find.text("Couldn't refresh. Showing the notices you already have."),
      findsOneWidget,
    );
    expect(find.byKey(NoticeKeys.notice('n_001')), findsOneWidget);
    expect(find.byKey(NoticeKeys.stateError), findsNothing);
  });
}
