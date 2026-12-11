import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';
import 'connectivity_input.dart';
import 'read_flag_storage.dart';

/// Default simulated latency of `GET /notices` (skeleton stays visible).
const mockFetchDelay = Duration(seconds: 5);

/// Default simulated latency of a save, long enough to see rollback.
const mockSaveDelay = Duration(milliseconds: 650);

/// Local mock notices API served through a Dio [HttpClientAdapter].
///
/// Routes and success bodies:
/// * `GET /notices` (optional `?filter=unread`) →
///   `{"server_time": "<UTC ISO-8601>", "notices": [...]}`
/// * `POST /notices/{id}/read` → `{"id": "<id>", "is_read": true}`
/// * `POST /notices/read-all` → `{"updated": <flags changed by this save>}`
///
/// No request ever leaves the device. Errors are JSON bodies
/// `{"error": "<NoticeFailureKind.name>"}` with a non-2xx status.
class NoticesMockApi implements HttpClientAdapter {
  NoticesMockApi({
    required List<Notice> fixtures,
    required ReadFlagStorage storage,
    required this._connectivity,
    this.fetchDelay = mockFetchDelay,
    this.saveDelay = mockSaveDelay,
    this._clock = DateTime.now,
  }) : _fixtures = List.unmodifiable(fixtures),
       _storage = storage {
    _readFlags = _flagsFrom(storage.read());
  }

  final List<Notice> _fixtures;
  final ReadFlagStorage _storage;
  final ConnectivityInput _connectivity;
  final Duration fetchDelay;
  final Duration saveDelay;

  /// Mock API clock, used only for the response `server_time`.
  final DateTime Function() _clock;

  /// Server-side memory of read flags (id -> isRead).
  late Map<String, bool> _readFlags;

  bool emptyResponse = false;
  bool _failNextLoad = false;
  bool _failNextSave = false;

  final List<String> _requestLog = [];

  /// Requests received, as `METHOD /path?query`, for tests and debugging.
  List<String> get requestLog => List.unmodifiable(_requestLog);

  void failNextLoad() => _failNextLoad = true;

  void failNextSave() => _failNextSave = true;

  Map<String, bool> _flagsFrom(Map<String, bool> persisted) => {
    for (final notice in _fixtures)
      notice.id: persisted[notice.id] ?? notice.isRead,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final uri = options.uri;
    final query = uri.hasQuery ? '?${uri.query}' : '';
    _requestLog.add('${options.method} ${uri.path}$query');

    final segments = uri.pathSegments;
    if (options.method == 'GET' && uri.path == '/notices') {
      return _getNotices(unreadOnly: uri.queryParameters['filter'] == 'unread');
    }
    if (options.method == 'POST' && uri.path == '/notices/read-all') {
      return _serialized(() => _save(null));
    }
    if (options.method == 'POST' &&
        segments.length == 3 &&
        segments[0] == 'notices' &&
        segments[2] == 'read') {
      return _serialized(() => _save(segments[1]));
    }
    return _json({'error': NoticeFailureKind.save.name}, 404);
  }

  /// Restores fixture defaults: clears persisted flags and mock switches.
  ///
  /// Throws [NoticeFailure] with [NoticeFailureKind.storage] if the persisted
  /// map cannot be removed; memory is then left unchanged.
  Future<void> reset() => _serialized(() async {
    if (!await _storage.clear()) {
      throw const NoticeFailure(NoticeFailureKind.storage);
    }
    _readFlags = _flagsFrom(const {});
    emptyResponse = false;
    _failNextLoad = false;
    _failNextSave = false;
  });

  Future<void> _tail = Future<void>.value();

  /// Runs mutations one at a time so concurrent saves never overwrite each
  /// other's persisted map.
  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Marks [id] (or every notice when null) read.
  ///
  /// The complete new map is persisted first; server memory is updated only
  /// after the write succeeded. A failed write is a failed save.
  Future<ResponseBody> _save(String? id) async {
    await Future<void>.delayed(saveDelay);
    if (await _connectivity.isOffline()) {
      return _error(NoticeFailureKind.offline);
    }
    if (_failNextSave) {
      _failNextSave = false;
      return _error(NoticeFailureKind.save);
    }
    if (id != null && !_readFlags.containsKey(id)) {
      return _json({'error': NoticeFailureKind.save.name}, 404);
    }
    final next = {
      for (final entry in _readFlags.entries)
        entry.key: id == null || entry.key == id ? true : entry.value,
    };
    if (!await _storage.write(next)) {
      return _error(NoticeFailureKind.storage);
    }
    final updated = next.keys.where((key) => _readFlags[key] != next[key]);
    final updatedCount = updated.length;
    _readFlags = next;
    if (id != null) return _json({'id': id, 'is_read': true}, 200);
    return _json({'updated': updatedCount}, 200);
  }

  Future<ResponseBody> _getNotices({required bool unreadOnly}) async {
    await Future<void>.delayed(fetchDelay);
    if (await _connectivity.isOffline()) {
      return _error(NoticeFailureKind.offline);
    }
    if (_failNextLoad) {
      _failNextLoad = false;
      return _error(NoticeFailureKind.load);
    }
    final notices = emptyResponse
        ? const <Notice>[]
        : [
            for (final fixture in _fixtures)
              fixture.copyWith(isRead: _readFlags[fixture.id]!),
          ].where((notice) => !unreadOnly || !notice.isRead);
    return _json({
      // Actual mock-server time of this response (UTC ISO-8601). Notices
      // themselves keep only their provided published_at strings.
      'server_time': _clock().toUtc().toIso8601String(),
      'notices': [for (final notice in notices) notice.toJson()],
    }, 200);
  }

  ResponseBody _error(NoticeFailureKind kind) => _json({
    'error': kind.name,
  }, kind == NoticeFailureKind.offline ? 503 : 500);

  ResponseBody _json(Object body, int status) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}
