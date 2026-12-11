import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/data/connectivity_input.dart';
import 'package:notice_101/features/notices/data/notice_fixtures.dart';
import 'package:notice_101/features/notices/data/notices_mock_api.dart';
import 'package:notice_101/features/notices/data/read_flag_storage.dart';
import 'package:notice_101/features/notices/domain/notice.dart';

/// FAKE in-memory storage (adapter-level tests only).
class _MemoryStorage implements ReadFlagStorage {
  Map<String, bool> persisted = {};
  bool failWrites = false;

  @override
  Map<String, bool> read() => Map.of(persisted);

  @override
  Future<bool> write(Map<String, bool> flags) async {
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

/// Adapter-level tests: raw Dio requests against the mock API, asserting the
/// HTTP response bodies of the mock assessment contract (local mock only).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Notice> fixtures;
  late _MemoryStorage storage;
  late NoticesMockApi api;
  late Dio dio;
  var now = DateTime.utc(2026, 12, 11, 8, 30, 15);

  setUpAll(() async => fixtures = await loadNoticeFixtures(rootBundle));

  setUp(() {
    now = DateTime.utc(2026, 12, 11, 8, 30, 15);
    storage = _MemoryStorage();
    api = NoticesMockApi(
      fixtures: fixtures,
      storage: storage,
      connectivity: FixedConnectivityInput(),
      fetchDelay: Duration.zero,
      saveDelay: Duration.zero,
      clock: () => now,
    );
    dio = Dio(BaseOptions(baseUrl: 'https://notice101.mock.invalid'))
      ..httpClientAdapter = api;
  });

  group('GET /notices', () {
    test('returns server_time from the mock API clock plus notices', () async {
      final response = await dio.get<Map<String, Object?>>('/notices');

      expect(response.statusCode, 200);
      expect(response.data!.keys, unorderedEquals(['server_time', 'notices']));
      expect(response.data!['server_time'], '2026-12-11T08:30:15.000Z');
      final notices = response.data!['notices']! as List<Object?>;
      expect(notices, hasLength(12));
      // Notices keep their provided time strings; no dates are invented.
      expect((notices.first! as Map)['published_at'], '09:45:00');
    });

    test('server_time reflects the time of each response', () async {
      await dio.get<Map<String, Object?>>('/notices');
      now = DateTime.utc(2026, 12, 11, 9);
      final response = await dio.get<Map<String, Object?>>(
        '/notices',
        queryParameters: {'filter': 'unread'},
      );
      expect(response.data!['server_time'], '2026-12-11T09:00:00.000Z');
      expect(response.data!['notices'], hasLength(6));
    });

    test('empty response still carries server_time', () async {
      api.emptyResponse = true;
      final response = await dio.get<Map<String, Object?>>('/notices');
      expect(response.data, {
        'server_time': '2026-12-11T08:30:15.000Z',
        'notices': <Object?>[],
      });
    });
  });

  group('POST /notices/{id}/read', () {
    test('returns the id and is_read true', () async {
      final response = await dio.post<Map<String, Object?>>(
        '/notices/n_001/read',
      );
      expect(response.statusCode, 200);
      expect(response.data, {'id': 'n_001', 'is_read': true});
    });

    test('already-read notice also answers id and is_read true', () async {
      final response = await dio.post<Map<String, Object?>>(
        '/notices/n_002/read',
      );
      expect(response.data, {'id': 'n_002', 'is_read': true});
    });
  });

  group('POST /notices/read-all', () {
    test('returns only the number of flags changed by this save', () async {
      final first = await dio.post<Map<String, Object?>>('/notices/read-all');
      expect(first.statusCode, 200);
      expect(first.data, {'updated': 6});

      final second = await dio.post<Map<String, Object?>>('/notices/read-all');
      expect(second.data, {'updated': 0});
    });

    test('excludes notices that were already read', () async {
      await dio.post<Map<String, Object?>>('/notices/n_001/read');
      await dio.post<Map<String, Object?>>('/notices/n_003/read');

      final response = await dio.post<Map<String, Object?>>(
        '/notices/read-all',
      );
      expect(response.data, {'updated': 4});
    });
  });

  group('errors', () {
    test('failed persistence answers a storage error, not success', () async {
      storage.failWrites = true;
      await expectLater(
        dio.post<Map<String, Object?>>('/notices/read-all'),
        throwsA(
          isA<DioException>().having((e) => e.response?.data, 'body', {
            'error': 'storage',
          }),
        ),
      );
    });

    test('unknown routes are answered locally with 404', () async {
      await expectLater(
        dio.get<Object?>('/anything-else'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            404,
          ),
        ),
      );
      expect(api.requestLog, ['GET /anything-else']);
    });
  });
}
