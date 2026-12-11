// State tests run against a FAKE repository (test/state/fake_notices_repository.dart),
// not the mock data layer. They verify controller transitions only.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:notice_101/features/notices/domain/providers.dart';
import 'package:notice_101/features/notices/presentation/notice_board_state.dart';
import 'package:notice_101/features/notices/presentation/notices_controller.dart';

import 'fake_notices_repository.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeNoticesRepository repo;
  late ProviderContainer container;

  NoticeBoardState read() => container.read(noticesControllerProvider);
  NoticesController controller() =>
      container.read(noticesControllerProvider.notifier);
  bool isRead(String id) => read().notices.firstWhere((n) => n.id == id).isRead;

  setUp(() {
    repo = FakeNoticesRepository([
      testNotice('n_001'),
      testNotice('n_002'),
      testNotice('n_003', isRead: true),
    ]);
    container = ProviderContainer(
      overrides: [noticesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  group('NoticeBoardState', () {
    test('defaults', () {
      const s = NoticeBoardState();
      expect(s.notices, isEmpty);
      expect(s.isLoading, isFalse);
      expect(s.hasLoaded, isFalse);
      expect(s.isRefreshing, isFalse);
      expect(s.isSaving, isFalse);
      expect(s.unreadOnly, isFalse);
      expect(s.expandedId, isNull);
      expect(s.loadError, isNull);
      expect(s.saveErrorToken, 0);
      expect(s.saveError, isNull);
      expect(s.hasSaveRetry, isFalse);
    });

    test('copyWith clears nullable fields only when passed null', () {
      const s = NoticeBoardState(
        expandedId: 'a',
        loadError: NoticeFailureKind.offline,
        saveError: NoticeFailureKind.save,
      );
      expect(s.copyWith(isSaving: true).expandedId, 'a');
      expect(s.copyWith(isSaving: true).loadError, NoticeFailureKind.offline);
      final cleared = s.copyWith(
        expandedId: null,
        loadError: null,
        saveError: null,
      );
      expect(cleared.expandedId, isNull);
      expect(cleared.loadError, isNull);
      expect(cleared.saveError, isNull);
      expect(cleared.hasSaveRetry, isFalse);
    });

    test('unread filter pins expanded read notice', () {
      final s = NoticeBoardState(
        notices: [testNotice('a'), testNotice('b', isRead: true)],
        unreadOnly: true,
        expandedId: 'b',
      );
      expect(s.unreadCount, 1);
      expect(s.visibleNotices.map((n) => n.id), ['a', 'b']);
      expect(s.copyWith(expandedId: null).visibleNotices.map((n) => n.id), [
        'a',
      ]);
    });
  });

  group('load', () {
    test('build is synchronous initial state; load fetches once', () async {
      expect(read(), const NoticeBoardState());
      final future = controller().load();
      expect(read().isLoading, isTrue);
      await future;
      expect(read().isLoading, isFalse);
      expect(read().hasLoaded, isTrue);
      expect(read().notices.length, 3);
      expect(read().unreadCount, 2);
      await controller().load();
      expect(repo.fetchCalls, 1, reason: 'load is initial only');
    });

    test('first-load failure exposes error; load retries', () async {
      repo.failNextLoad();
      await controller().load();
      expect(read().hasLoaded, isFalse);
      expect(read().loadError, NoticeFailureKind.load);
      expect(read().notices, isEmpty);

      await controller().load();
      expect(read().loadError, isNull);
      expect(read().hasLoaded, isTrue);
      expect(read().notices.length, 3);
    });

    test('refresh failure keeps existing content and reports error', () async {
      await controller().load();
      repo.failNextLoad();
      await controller().refresh();
      expect(read().notices.length, 3);
      expect(read().hasLoaded, isTrue);
      expect(read().loadError, NoticeFailureKind.load);
      expect(read().isRefreshing, isFalse);

      await controller().refresh();
      expect(read().loadError, isNull);
    });
  });

  group('expand and mark read', () {
    setUp(() async => controller().load());

    test('opening unread expands and optimistically marks read', () async {
      final future = controller().toggleExpanded('n_001');
      expect(read().expandedId, 'n_001');
      expect(isRead('n_001'), isTrue);
      expect(read().unreadCount, 1);
      expect(read().isSaving, isTrue);
      await future;
      expect(read().isSaving, isFalse);
      expect(repo.saveCalls, ['read:n_001']);
      expect(repo.server.firstWhere((n) => n.id == 'n_001').isRead, isTrue);
    });

    test(
      'collapse never marks unread; read cards expand without save',
      () async {
        await controller().toggleExpanded('n_003');
        expect(read().expandedId, 'n_003');
        await controller().toggleExpanded('n_003');
        expect(read().expandedId, isNull);
        expect(isRead('n_003'), isTrue);
        expect(repo.saveCalls, isEmpty);
      },
    );

    test('only one card expanded', () async {
      await controller().toggleExpanded('n_001');
      await controller().toggleExpanded('n_003');
      expect(read().expandedId, 'n_003');
    });

    test(
      'duplicate tap while save pending neither collapses nor re-saves',
      () async {
        repo.holdSaves = true;
        final first = controller().toggleExpanded('n_001');
        await settle();
        await controller().toggleExpanded('n_001');
        expect(read().expandedId, 'n_001');
        repo.releaseSave();
        await first;
        expect(repo.saveCalls, ['read:n_001']);
        expect(read().expandedId, 'n_001');
      },
    );

    test('opening another unread card while saving is rejected', () async {
      repo.holdSaves = true;
      final first = controller().toggleExpanded('n_001');
      await settle();
      await controller().toggleExpanded('n_002');
      expect(read().expandedId, 'n_001');
      expect(isRead('n_002'), isFalse);
      await controller().markAllRead();
      repo.releaseSave();
      await first;
      expect(repo.saveCalls, ['read:n_001']);
    });

    test(
      'failed single save rolls back flag, keeps card open, bumps token',
      () async {
        repo.failNextSave();
        await controller().toggleExpanded('n_001');
        expect(isRead('n_001'), isFalse);
        expect(read().unreadCount, 2);
        expect(read().expandedId, 'n_001');
        expect(read().saveError, NoticeFailureKind.save);
        expect(read().hasSaveRetry, isTrue);
        expect(read().saveErrorToken, 1);
        expect(read().isSaving, isFalse);
      },
    );

    test('save failure kind is preserved (offline)', () async {
      repo
        ..saveFailureKind = NoticeFailureKind.offline
        ..failNextSave();
      await controller().toggleExpanded('n_001');
      expect(read().saveError, NoticeFailureKind.offline);
    });

    test(
      'retry re-saves only the failed notice and does not collapse',
      () async {
        repo.failNextSave();
        await controller().toggleExpanded('n_001');
        await controller().retrySave();
        expect(repo.saveCalls, ['read:n_001', 'read:n_001']);
        expect(isRead('n_001'), isTrue);
        expect(isRead('n_002'), isFalse);
        expect(read().expandedId, 'n_001');
        expect(read().saveError, isNull);
        expect(read().saveErrorToken, 1);
      },
    );

    test('each failed operation increments token', () async {
      repo.failNextSave();
      await controller().toggleExpanded('n_001');
      repo.failNextSave();
      await controller().retrySave();
      expect(read().saveErrorToken, 2);
      expect(read().hasSaveRetry, isTrue);
      expect(isRead('n_001'), isFalse);
    });

    test('clearSaveError removes retry; retrySave then does nothing', () async {
      repo.failNextSave();
      await controller().toggleExpanded('n_001');
      controller().clearSaveError();
      expect(read().hasSaveRetry, isFalse);
      await controller().retrySave();
      expect(repo.saveCalls, ['read:n_001']);
    });
  });

  group('unread filter', () {
    setUp(() async => controller().load());

    test('opened notice stays pinned until collapse', () async {
      controller().setUnreadOnly(true);
      expect(read().visibleNotices.map((n) => n.id), ['n_001', 'n_002']);
      await controller().toggleExpanded('n_001');
      expect(read().visibleNotices.map((n) => n.id), ['n_001', 'n_002']);
      await controller().toggleExpanded('n_001');
      expect(read().visibleNotices.map((n) => n.id), ['n_002']);
    });

    test('filter change clears pinned expanded id', () async {
      controller().setUnreadOnly(true);
      await controller().toggleExpanded('n_001');
      controller().setUnreadOnly(false);
      expect(read().expandedId, isNull);
      controller().setUnreadOnly(true);
      expect(read().visibleNotices.map((n) => n.id), ['n_002']);
    });

    test('read-all in Unread clears list except open card', () async {
      controller().setUnreadOnly(true);
      await controller().toggleExpanded('n_002');
      await controller().markAllRead();
      expect(read().unreadCount, 0);
      expect(read().visibleNotices.map((n) => n.id), ['n_002']);
    });
  });

  group('mark all read', () {
    setUp(() async => controller().load());

    test('one atomic save marks everything read', () async {
      final future = controller().markAllRead();
      expect(read().unreadCount, 0);
      expect(read().isSaving, isTrue);
      await future;
      expect(repo.saveCalls, ['all']);
      expect(read().isSaving, isFalse);
    });

    test('duplicate mark-all while pending is rejected', () async {
      repo.holdSaves = true;
      final first = controller().markAllRead();
      await settle();
      await controller().markAllRead();
      repo.releaseSave();
      await first;
      expect(repo.saveCalls, ['all']);
    });

    test(
      'failure restores only previously unread flags; retry repeats all',
      () async {
        await controller().toggleExpanded('n_001');
        repo.failNextSave();
        await controller().markAllRead();
        expect(isRead('n_001'), isTrue, reason: 'already saved before');
        expect(isRead('n_002'), isFalse);
        expect(isRead('n_003'), isTrue);
        expect(read().expandedId, 'n_001');
        expect(read().saveErrorToken, 1);

        await controller().retrySave();
        expect(repo.saveCalls.last, 'all');
        expect(read().unreadCount, 0);
        expect(read().saveError, isNull);
      },
    );

    test('no unread notices means no save', () async {
      await controller().markAllRead();
      repo.saveCalls.clear();
      await controller().markAllRead();
      expect(repo.saveCalls, isEmpty);
    });
  });

  group('refresh/write races', () {
    setUp(() async => controller().load());

    test('refresh is ignored while a save is pending', () async {
      repo.holdSaves = true;
      final save = controller().toggleExpanded('n_001');
      await settle();
      await controller().refresh();
      expect(repo.fetchCalls, 1);
      repo.releaseSave();
      await save;
    });

    test('stale refresh response cannot overwrite a newer save', () async {
      repo.holdFetches = true;
      final refresh = controller().refresh();
      await settle(); // fetch snapshot taken: n_001 unread on server
      expect(read().isRefreshing, isTrue);
      await controller().toggleExpanded('n_001'); // save succeeds
      expect(isRead('n_001'), isTrue);
      repo.releaseFetch();
      await refresh;
      expect(isRead('n_001'), isTrue);
      expect(read().unreadCount, 1);
    });

    test('stale refresh cannot overwrite a save still pending, and rollback '
        'still applies afterwards', () async {
      repo.holdFetches = true;
      final refresh = controller().refresh();
      await settle();
      repo
        ..holdSaves = true
        ..failNextSave();
      final save = controller().toggleExpanded('n_001');
      await settle();
      repo.releaseFetch();
      await refresh;
      expect(isRead('n_001'), isTrue, reason: 'optimistic flag kept');
      repo.releaseSave();
      await save;
      expect(isRead('n_001'), isFalse);
      expect(read().saveErrorToken, 1);
    });

    test('refresh keeps expanded card when it still exists', () async {
      await controller().toggleExpanded('n_003');
      await controller().refresh();
      expect(read().expandedId, 'n_003');
    });
  });

  group('mock controls', () {
    setUp(() async => controller().load());

    test('failNextLoad and failNextSave delegate to repository', () async {
      controller().failNextLoad();
      await controller().refresh();
      expect(read().loadError, NoticeFailureKind.load);
      controller().failNextSave();
      await controller().toggleExpanded('n_001');
      expect(read().saveError, isNotNull);
    });

    test('empty response reloads to empty list', () async {
      await controller().setEmptyResponse(true);
      expect(controller().emptyResponse, isTrue);
      expect(read().notices, isEmpty);
      expect(read().hasLoaded, isTrue);
      await controller().setEmptyResponse(false);
      expect(read().notices.length, 3);
    });

    test('reset restores fixtures, clears error and expansion', () async {
      await controller().toggleExpanded('n_002'); // persisted read
      repo.failNextSave();
      await controller().toggleExpanded('n_001'); // failed, stays open
      expect(read().hasSaveRetry, isTrue);
      expect(repo.server.firstWhere((n) => n.id == 'n_002').isRead, isTrue);
      await controller().resetFixtures();
      expect(repo.resetCalls, 1);
      expect(read().unreadCount, 2);
      expect(read().expandedId, isNull);
      expect(read().hasSaveRetry, isFalse);
    });

    test('reset supersedes an in-flight refresh', () async {
      await controller().markAllRead();
      repo.holdFetches = true;
      final refresh = controller().refresh(); // snapshot: all read
      await settle();
      final reset = controller().resetFixtures();
      await settle();
      repo
        ..releaseFetch() // reset fetch (latest) — held too
        ..releaseFetch();
      await Future.wait([refresh, reset]);
      expect(read().unreadCount, 2);
      expect(read().isRefreshing, isFalse);
    });
  });

  // Regression tests for parent review findings (2026-12-11).
  group('review 1: reset operation guard', () {
    setUp(() async => controller().load());

    test('reset is busy (isRefreshing) from start through reload', () async {
      repo
        ..holdResets = true
        ..holdFetches = true;
      final reset = controller().resetFixtures();
      expect(read().isRefreshing, isTrue, reason: 'busy before repo.reset');
      await settle();
      repo.releaseReset();
      await settle();
      expect(read().isRefreshing, isTrue, reason: 'busy during reload');
      repo.releaseFetch();
      await reset;
      expect(read().isRefreshing, isFalse);
    });

    test(
      'writes and competing controls are rejected while resetting',
      () async {
        repo.holdResets = true;
        final reset = controller().resetFixtures();
        await settle();
        await controller().toggleExpanded('n_001');
        await controller().markAllRead();
        await controller().refresh();
        await controller().resetFixtures();
        await controller().setEmptyResponse(true);
        expect(repo.saveCalls, isEmpty);
        expect(read().expandedId, isNull);
        expect(isRead('n_001'), isFalse);
        expect(repo.resetCalls, 1);
        expect(repo.emptyResponse, isFalse);
        expect(repo.fetchCalls, 1, reason: 'only the initial load so far');
        repo.releaseReset();
        await reset;
        expect(repo.fetchCalls, 2);
        expect(read().isRefreshing, isFalse);
      },
    );

    test(
      'older in-flight fetch is invalidated as soon as reset starts',
      () async {
        repo
          ..serverMarkAllRead() // server diverges outside the controller
          ..holdFetches = true;
        final refresh = controller().refresh(); // stale snapshot: all read
        await settle();
        repo.holdResets = true;
        final reset = controller().resetFixtures();
        await settle();
        repo.releaseFetch(); // old refresh lands while reset still running
        await refresh;
        expect(read().unreadCount, 2, reason: 'stale result discarded');
        expect(read().isRefreshing, isTrue, reason: 'reset still busy');
        repo.releaseReset();
        await settle();
        repo.releaseFetch();
        await reset;
        expect(read().unreadCount, 2);
        expect(read().isRefreshing, isFalse);
      },
    );

    test(
      'reset failure becomes friendly state, not an uncaught error',
      () async {
        repo.failNextReset(NoticeFailureKind.storage);
        await expectLater(controller().resetFixtures(), completes);
        expect(read().loadError, NoticeFailureKind.storage);
        expect(read().isRefreshing, isFalse);
        expect(read().isLoading, isFalse);
        expect(read().notices.length, 3, reason: 'existing content kept');
        await controller().toggleExpanded('n_001');
        expect(repo.saveCalls, ['read:n_001'], reason: 'guard released');
      },
    );
  });

  group('review 2: taps on cards affected by pending read-all', () {
    setUp(() async => controller().load());

    test(
      'expanded card in pending mark-all does not collapse on tap',
      () async {
        repo.failNextSave();
        await controller().toggleExpanded('n_001'); // fails: open, unread
        expect(read().expandedId, 'n_001');
        repo.holdSaves = true;
        final all = controller().markAllRead();
        await settle();
        expect(isRead('n_001'), isTrue);
        await controller().toggleExpanded('n_001');
        expect(read().expandedId, 'n_001', reason: 'duplicate tap ignored');
        expect(read().isSaving, isTrue);
        repo.releaseSave();
        await all;
        expect(repo.saveCalls, ['read:n_001', 'all']);
        expect(read().isSaving, isFalse);
        expect(read().unreadCount, 0);
        expect(read().saveError, isNull);
        await controller().toggleExpanded('n_001');
        expect(read().expandedId, isNull, reason: 'collapses after save');
      },
    );

    test(
      'cards not affected by pending mark-all may still expand/collapse',
      () async {
        repo.holdSaves = true;
        final all = controller().markAllRead();
        await settle();
        await controller().toggleExpanded('n_003'); // was already read
        expect(read().expandedId, 'n_003');
        await controller().toggleExpanded('n_003');
        expect(read().expandedId, isNull);
        repo.releaseSave();
        await all;
        expect(repo.saveCalls, ['all']);
      },
    );
  });

  // Regression tests for independent review 08 (2026-12-11): Retry tapped
  // while a different save is pending must not be silently dropped.
  group('review 4: retry deferred behind a pending save', () {
    setUp(() async {
      await controller().load();
      repo.failNextSave();
      await controller().toggleExpanded('n_001'); // A fails: Retry offered
      expect(read().hasSaveRetry, isTrue);
      repo.holdSaves = true;
    });

    test('pending B succeeds, then the deferred A retry runs', () async {
      final b = controller().toggleExpanded('n_002');
      await settle();
      final retry = controller().retrySave();
      await settle();
      expect(repo.saveCalls, ['read:n_001', 'read:n_002'], reason: 'serial');
      expect(repo.pendingSaves.length, 1);

      repo.releaseSave(); // B succeeds
      await b;
      expect(repo.saveCalls, ['read:n_001', 'read:n_002', 'read:n_001']);
      expect(read().isSaving, isTrue, reason: 'no gap between saves');
      expect(repo.pendingSaves.length, 1, reason: 'one save at a time');

      repo.releaseSave(); // A retry succeeds
      await retry;
      expect(isRead('n_001'), isTrue);
      expect(isRead('n_002'), isTrue);
      expect(read().expandedId, 'n_002', reason: 'retry does not re-expand');
      expect(read().isSaving, isFalse);
      expect(read().hasSaveRetry, isFalse);
      expect(read().saveErrorToken, 1);
    });

    test('pending B fails; deferred A retry still runs and B error is kept '
        'retryable', () async {
      repo.failNextSave();
      final b = controller().toggleExpanded('n_002');
      await settle();
      final retry = controller().retrySave();
      await settle();

      repo.releaseSave(); // B fails
      await b;
      expect(read().saveErrorToken, 2);
      expect(repo.saveCalls.last, 'read:n_001', reason: 'deferred A started');

      repo.releaseSave(); // A retry succeeds
      await retry;
      expect(isRead('n_001'), isTrue);
      expect(isRead('n_002'), isFalse);
      expect(read().saveError, NoticeFailureKind.save, reason: 'B unrelated');
      expect(read().hasSaveRetry, isTrue);
      expect(read().saveErrorToken, 2);

      repo.holdSaves = false;
      await controller().retrySave(); // now retries B
      expect(repo.saveCalls.last, 'read:n_002');
      expect(isRead('n_002'), isTrue);
      expect(read().hasSaveRetry, isFalse);
    });

    test('pending mark-all that satisfies A does not re-save A', () async {
      final all = controller().markAllRead();
      await settle();
      final retry = controller().retrySave();
      await settle();
      repo.releaseSave();
      await all;
      await retry;
      expect(repo.saveCalls, ['read:n_001', 'all']);
      expect(repo.pendingSaves, isEmpty);
      expect(read().unreadCount, 0);
      expect(read().hasSaveRetry, isFalse);
      expect(read().isSaving, isFalse);
    });

    test('rapid duplicate Retry taps queue a single retry', () async {
      final b = controller().toggleExpanded('n_002');
      await settle();
      final taps = [
        controller().retrySave(),
        controller().retrySave(),
        controller().retrySave(),
      ];
      repo.releaseSave(); // B
      await b;
      // A retry now in flight: another tap is covered by it.
      taps.add(controller().retrySave());
      repo.releaseSave(); // A
      await Future.wait(taps);
      expect(repo.saveCalls, ['read:n_001', 'read:n_002', 'read:n_001']);
      expect(isRead('n_001'), isTrue);
      expect(read().hasSaveRetry, isFalse);
    });

    test('handoff leaves no window for a competing save', () async {
      final b = controller().toggleExpanded('n_002');
      await settle();
      final retry = controller().retrySave();
      repo.releaseSave();
      await b;
      await controller().markAllRead(); // must be rejected: A retry pending
      expect(repo.saveCalls, ['read:n_001', 'read:n_002', 'read:n_001']);
      repo.releaseSave();
      await retry;
    });

    test('explicit dismissal cancels a queued retry', () async {
      final b = controller().toggleExpanded('n_002');
      await settle();
      final retry = controller().retrySave();
      controller().clearSaveError();
      repo.releaseSave();
      await b;
      await expectLater(retry, completes);
      expect(repo.saveCalls, ['read:n_001', 'read:n_002']);
      expect(isRead('n_001'), isFalse);
      expect(read().hasSaveRetry, isFalse);
    });

    test('disposal while queued completes without running the retry', () async {
      final b = controller().toggleExpanded('n_002');
      await settle();
      final retry = controller().retrySave();
      await settle();
      container.dispose();
      repo.releaseSave();
      await expectLater(b, completes);
      await expectLater(retry, completes);
      expect(repo.saveCalls, ['read:n_001', 'read:n_002']);
    });
  });

  group('review 3: disposal during async work', () {
    test('disposing during load does not write disposed state', () async {
      repo.holdFetches = true;
      final load = controller().load();
      await settle();
      container.dispose();
      repo.releaseFetch();
      await expectLater(load, completes);
    });

    test(
      'disposing during failing load does not write disposed state',
      () async {
        repo
          ..holdFetches = true
          ..failNextLoad();
        final load = controller().load();
        await settle();
        container.dispose();
        repo.releaseFetch();
        await expectLater(load, completes);
      },
    );

    test('disposing during save (success and failure) is safe', () async {
      await controller().load();
      repo.holdSaves = true;
      final ok = controller().toggleExpanded('n_001');
      await settle();
      container.dispose();
      repo.releaseSave();
      await expectLater(ok, completes);

      final repo2 = FakeNoticesRepository([testNotice('x')])..holdSaves = true;
      final c2 = ProviderContainer(
        overrides: [noticesRepositoryProvider.overrideWithValue(repo2)],
      );
      await c2.read(noticesControllerProvider.notifier).load();
      repo2.failNextSave();
      final failing = c2
          .read(noticesControllerProvider.notifier)
          .toggleExpanded('x');
      await settle();
      c2.dispose();
      repo2.releaseSave();
      await expectLater(failing, completes);
    });

    test('disposing during reset is safe', () async {
      await controller().load();
      repo.holdResets = true;
      final reset = controller().resetFixtures();
      await settle();
      container.dispose();
      repo.releaseReset();
      await expectLater(reset, completes);
    });
  });
}
