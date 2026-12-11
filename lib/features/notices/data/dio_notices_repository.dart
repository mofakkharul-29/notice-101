import 'package:dio/dio.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';
import 'notices_mock_api.dart';

/// [NoticesRepository] speaking HTTP through Dio to the local [NoticesMockApi].
class DioNoticesRepository implements NoticesRepository {
  DioNoticesRepository(this._api)
    : _dio = Dio(BaseOptions(baseUrl: mockBaseUrl))..httpClientAdapter = _api;

  /// Placeholder origin; the mock adapter intercepts every request, so this
  /// host is never resolved or contacted.
  static const mockBaseUrl = 'https://notice101.mock.invalid';

  final NoticesMockApi _api;
  final Dio _dio;

  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async {
    try {
      final response = await _dio.get<Map<String, Object?>>(
        '/notices',
        queryParameters: unreadOnly ? {'filter': 'unread'} : null,
      );
      final list = response.data!['notices']! as List<Object?>;
      return List.unmodifiable(
        list.map((item) => Notice.fromJson(item! as Map<String, Object?>)),
      );
    } on Object catch (error) {
      throw _failure(error, NoticeFailureKind.load);
    }
  }

  @override
  Future<void> markRead(String id) =>
      _post('/notices/${Uri.encodeComponent(id)}/read');

  @override
  Future<void> markAllRead() => _post('/notices/read-all');

  Future<void> _post(String path) async {
    try {
      await _dio.post<Object?>(path);
    } on Object catch (error) {
      throw _failure(error, NoticeFailureKind.save);
    }
  }

  @override
  Future<void> reset() async {
    try {
      await _api.reset();
    } on Object catch (error) {
      throw _failure(error, NoticeFailureKind.storage);
    }
  }

  @override
  bool get emptyResponse => _api.emptyResponse;

  @override
  set emptyResponse(bool value) => _api.emptyResponse = value;

  @override
  void failNextLoad() => _api.failNextLoad();

  @override
  void failNextSave() => _api.failNextSave();

  /// Maps transport errors to typed failures; raw errors never escape.
  NoticeFailure _failure(Object error, NoticeFailureKind fallback) {
    if (error is NoticeFailure) return error;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is String) {
        final name = data['error'] as String;
        for (final kind in NoticeFailureKind.values) {
          if (kind.name == name) return NoticeFailure(kind);
        }
      }
    }
    return NoticeFailure(fallback);
  }
}
