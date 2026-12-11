import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/data/connectivity_input.dart';
import 'package:notice_101/features/notices/data/dio_notices_repository.dart';
import 'package:notice_101/features/notices/data/notice_fixtures.dart';
import 'package:notice_101/features/notices/data/notices_mock_api.dart';
import 'package:notice_101/features/notices/data/read_flag_storage.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// FAKE in-memory storage with switchable write failure and a write log.
class FakeReadFlagStorage implements ReadFlagStorage {
  Map<String, bool> persisted = {};
  bool failWrites = false;
  Duration writeLatency = Duration.zero;
  final List<Map<String, bool>> writes = [];

  @override
  Map<String, bool> read() => Map.of(persisted);

  @override
  Future<bool> write(Map<String, bool> flags) async {
    writes.add(Map.of(flags));
    if (writeLatency > Duration.zero) {
      await Future<void>.delayed(writeLatency);
    }
    if (failWrites) return false;
    persisted = Map.of(flags);
    return true;
  }

  @override
  Future<bool> clear() async {
    if (failWrites) return false;
    persisted = {};
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Notice> fixtures;
  late FakeReadFlagStorage storage;
  late FixedConnectivityInput connectivity;

  setUpAll(() async => fixtures = await loadNoticeFixtures(rootBundle));

  setUp(() {
    storage = FakeReadFlagStorage();
    connectivity = FixedConnectivityInput();
  });

  ({DioNoticesRepository repository, NoticesMockApi api}) build({
    ReadFlagStorage? withStorage,
    Duration fetchDelay = Duration.zero,
    Duration saveDelay = Duration.zero,
  }) {
    final api = NoticesMockApi(
      fixtures: fixtures,
      storage: withStorage ?? storage,
      connectivity: connectivity,
      fetchDelay: fetchDelay,
      saveDelay: saveDelay,
    );
    return (repository: DioNoticesRepository(api), api: api);
  }

  Matcher failure(NoticeFailureKind kind) => throwsA(NoticeFailure(kind));

  group('defaults', () {
    test('fetch takes five seconds and a single save 650ms', () {
      expect(mockFetchDelay, const Duration(seconds: 5));
      expect(mockSaveDelay, const Duration(milliseconds: 650));
      final api = NoticesMockApi(
        fixtures: fixtures,
        storage: storage,
        connectivity: connectivity,
      );
      expect(api.fetchDelay, mockFetchDelay);
      expect(api.saveDelay, mockSaveDelay);
    });

    test('GET /notices resolves only after the full five seconds', () {
      fakeAsync((async) {
        final api = NoticesMockApi(
          fixtures: fixtures,
          storage: storage,
          connectivity: connectivity,
        );
        final repository = DioNoticesRepository(api);
        List<Notice>? result;
        unawaited(repository.fetchNotices().then((r) => result = r));

        async.elapse(const Duration(milliseconds: 4999));
        expect(result, isNull);
        async.elapse(const Duration(milliseconds: 1));
        expect(result, hasLength(12));
      });
    });

    test('POST read resolves only after 650ms', () {
      fakeAsync((async) {
        final api = NoticesMockApi(
          fixtures: fixtures,
          storage: storage,
          connectivity: connectivity,
          fetchDelay: Duration.zero,
        );
        final repository = DioNoticesRepository(api);
        var done = false;
        unawaited(repository.markRead('n_001').then((_) => done = true));

        async.elapse(const Duration(milliseconds: 649));
        expect(done, isFalse);
        expect(storage.writes, isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        expect(done, isTrue);
      });
    });
  });

  group('fetchNotices', () {
    test('GET /notices returns all twelve with fixture read flags', () async {
      final (:repository, :api) = build();

      final notices = await repository.fetchNotices();

      expect(notices, fixtures);
      expect(api.requestLog, ['GET /notices']);
    });

    test('GET /notices?filter=unread returns only unread notices', () async {
      final (:repository, :api) = build();

      final notices = await repository.fetchNotices(unreadOnly: true);

      expect(notices.map((n) => n.id), [
        'n_001',
        'n_003',
        'n_006',
        'n_007',
        'n_009',
        'n_011',
      ]);
      expect(notices.every((n) => !n.isRead), isTrue);
      expect(api.requestLog, ['GET /notices?filter=unread']);
    });

    test('applies persisted flags loaded at start-up', () async {
      storage.persisted = {'n_001': true, 'n_002': false};
      final (:repository, api: _) = build();

      final byId = {for (final n in await repository.fetchNotices()) n.id: n};

      expect(byId['n_001']!.isRead, isTrue);
      expect(byId['n_002']!.isRead, isFalse);
      expect(byId['n_003']!.isRead, isFalse);
    });

    test('emptyResponse returns no notices until switched off', () async {
      final (:repository, api: _) = build();

      repository.emptyResponse = true;
      expect(repository.emptyResponse, isTrue);
      expect(await repository.fetchNotices(), isEmpty);

      repository.emptyResponse = false;
      expect(await repository.fetchNotices(), hasLength(12));
    });

    test('failNextLoad fails exactly one load', () async {
      final (:repository, api: _) = build();

      repository.failNextLoad();

      await expectLater(
        repository.fetchNotices(),
        failure(NoticeFailureKind.load),
      );
      expect(await repository.fetchNotices(), hasLength(12));
    });

    test('offline input fails loads; armed failNextLoad survives', () async {
      final (:repository, api: _) = build();
      repository.failNextLoad();
      connectivity.offline = true;

      await expectLater(
        repository.fetchNotices(),
        failure(NoticeFailureKind.offline),
      );

      connectivity.offline = false;
      await expectLater(
        repository.fetchNotices(),
        failure(NoticeFailureKind.load),
      );
      expect(await repository.fetchNotices(), hasLength(12));
    });

    test('failNextSave does not affect loads', () async {
      final (:repository, api: _) = build();
      repository.failNextSave();
      expect(await repository.fetchNotices(), hasLength(12));
    });
  });

  group('markRead', () {
    test('persists the whole map, then serves the read flag', () async {
      final (:repository, :api) = build();

      await repository.markRead('n_001');

      expect(storage.writes, hasLength(1));
      expect(storage.persisted['n_001'], isTrue);
      expect(storage.persisted, hasLength(12));
      final byId = {for (final n in await repository.fetchNotices()) n.id: n};
      expect(byId['n_001']!.isRead, isTrue);
      expect(api.requestLog.first, 'POST /notices/n_001/read');
      expect(
        (await repository.fetchNotices(unreadOnly: true)).map((n) => n.id),
        isNot(contains('n_001')),
      );
    });

    test('read flag survives a restart and a later GET', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = build(withStorage: SharedPreferencesReadFlagStorage(prefs));
      await first.repository.markRead('n_003');

      // Simulated process restart: new storage + api + repository.
      final second = build(
        withStorage: SharedPreferencesReadFlagStorage(prefs),
      );
      final byId = {
        for (final n in await second.repository.fetchNotices()) n.id: n,
      };
      expect(byId['n_003']!.isRead, isTrue);
    });

    test(
      'failed persistence is a failed save and memory is unchanged',
      () async {
        final (:repository, api: _) = build();
        storage.failWrites = true;

        await expectLater(
          repository.markRead('n_001'),
          failure(NoticeFailureKind.storage),
        );

        final byId = {for (final n in await repository.fetchNotices()) n.id: n};
        expect(byId['n_001']!.isRead, isFalse);
        expect(storage.persisted, isEmpty);
      },
    );

    test('failNextSave fails exactly one save without writing', () async {
      final (:repository, api: _) = build();
      repository.failNextSave();

      await expectLater(
        repository.markRead('n_001'),
        failure(NoticeFailureKind.save),
      );
      expect(storage.writes, isEmpty);

      await repository.markRead('n_001');
      expect(storage.persisted['n_001'], isTrue);
    });

    test('offline input fails saves without writing', () async {
      final (:repository, api: _) = build();
      connectivity.offline = true;

      await expectLater(
        repository.markRead('n_001'),
        failure(NoticeFailureKind.offline),
      );
      expect(storage.writes, isEmpty);
    });

    test('unknown id is a save failure', () async {
      final (:repository, api: _) = build();
      await expectLater(
        repository.markRead('n_999'),
        failure(NoticeFailureKind.save),
      );
      expect(storage.writes, isEmpty);
    });

    test('concurrent saves are serialized and never lose a flag', () async {
      final (:repository, api: _) = build();
      // Real write latency lets an unserialized second save interleave.
      storage.writeLatency = const Duration(milliseconds: 20);

      await Future.wait([
        repository.markRead('n_001'),
        repository.markRead('n_003'),
      ]);

      expect(storage.persisted['n_001'], isTrue);
      expect(storage.persisted['n_003'], isTrue);
    });
  });

  group('markAllRead', () {
    test('marks every notice read in one atomic write', () async {
      final (:repository, :api) = build();

      await repository.markAllRead();

      expect(storage.writes, hasLength(1));
      expect(storage.persisted.values.every((v) => v), isTrue);
      expect(storage.persisted, hasLength(12));
      expect(await repository.fetchNotices(unreadOnly: true), isEmpty);
      expect(api.requestLog.first, 'POST /notices/read-all');
    });

    test('a failed write changes nothing', () async {
      final (:repository, api: _) = build();
      storage.failWrites = true;

      await expectLater(
        repository.markAllRead(),
        failure(NoticeFailureKind.storage),
      );
      expect(await repository.fetchNotices(unreadOnly: true), hasLength(6));
    });

    test('failNextSave and offline apply to read-all', () async {
      final (:repository, api: _) = build();
      repository.failNextSave();
      await expectLater(
        repository.markAllRead(),
        failure(NoticeFailureKind.save),
      );
      connectivity.offline = true;
      await expectLater(
        repository.markAllRead(),
        failure(NoticeFailureKind.offline),
      );
      expect(storage.writes, isEmpty);
    });
  });

  group('failures preserve previously saved flags', () {
    test(
      'failed read-all keeps earlier saved flags in memory and storage',
      () async {
        final (:repository, api: _) = build();
        await repository.markRead('n_001');
        final before = Map.of(storage.persisted);
        storage.failWrites = true;

        await expectLater(
          repository.markAllRead(),
          failure(NoticeFailureKind.storage),
        );

        expect(storage.persisted, before);
        final unread = await repository.fetchNotices(unreadOnly: true);
        expect(unread.map((n) => n.id), [
          'n_003',
          'n_006',
          'n_007',
          'n_009',
          'n_011',
        ]);
      },
    );

    test('failed single save keeps another earlier saved flag', () async {
      final (:repository, api: _) = build();
      await repository.markRead('n_006');
      storage.failWrites = true;

      await expectLater(
        repository.markRead('n_007'),
        failure(NoticeFailureKind.storage),
      );

      final byId = {for (final n in await repository.fetchNotices()) n.id: n};
      expect(byId['n_006']!.isRead, isTrue);
      expect(byId['n_007']!.isRead, isFalse);
      expect(storage.persisted['n_006'], isTrue);
      expect(storage.persisted['n_007'], isFalse);
    });

    test('a failed reset keeps switches, memory and persisted flags', () async {
      final (:repository, api: _) = build();
      await repository.markRead('n_009');
      repository.emptyResponse = true;
      storage.failWrites = true;

      await expectLater(repository.reset(), failure(NoticeFailureKind.storage));

      expect(repository.emptyResponse, isTrue);
      expect(storage.persisted['n_009'], isTrue);
      repository.emptyResponse = false;
      final byId = {for (final n in await repository.fetchNotices()) n.id: n};
      expect(byId['n_009']!.isRead, isTrue);
    });
  });

  test('mock origin is a reserved .invalid host; no real backend', () {
    final host = Uri.parse(DioNoticesRepository.mockBaseUrl).host;
    expect(host, endsWith('.invalid'));
  });

  group('reset', () {
    test('restores fixture flags and clears switches', () async {
      final (:repository, api: _) = build();
      await repository.markAllRead();
      repository
        ..emptyResponse = true
        ..failNextLoad()
        ..failNextSave();

      await repository.reset();

      expect(repository.emptyResponse, isFalse);
      expect(storage.persisted, isEmpty);
      expect(await repository.fetchNotices(), fixtures);
      await repository.markRead('n_001');
    });

    test('a failed clear is a storage failure', () async {
      final (:repository, api: _) = build();
      await repository.markRead('n_001');
      storage.failWrites = true;

      await expectLater(repository.reset(), failure(NoticeFailureKind.storage));
      final byId = {for (final n in await repository.fetchNotices()) n.id: n};
      expect(byId['n_001']!.isRead, isTrue);
    });
  });
}
