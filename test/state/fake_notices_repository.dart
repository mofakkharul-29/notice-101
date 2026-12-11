import 'dart:async';

import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';

/// FAKE in-memory repository for state tests only. It is not the mock data
/// layer and does no I/O, persistence or delays. Calls may be held open with
/// [holdFetches] / [holdSaves] so tests control interleavings deterministically.
class FakeNoticesRepository implements NoticesRepository {
  FakeNoticesRepository(List<Notice> seed)
    : _seed = List.of(seed),
      _server = List.of(seed);

  final List<Notice> _seed;
  List<Notice> _server;

  bool holdFetches = false;
  bool holdSaves = false;
  final List<Completer<void>> pendingFetches = [];
  final List<Completer<void>> pendingSaves = [];

  bool _failLoad = false;
  bool _failSave = false;
  NoticeFailureKind saveFailureKind = NoticeFailureKind.save;

  int fetchCalls = 0;
  final List<String> saveCalls = [];
  int resetCalls = 0;

  @override
  bool emptyResponse = false;

  List<Notice> get server => List.unmodifiable(_server);

  @override
  Future<List<Notice>> fetchNotices({bool unreadOnly = false}) async {
    fetchCalls++;
    // Snapshot taken at request time, like a real response in flight.
    final snapshot = emptyResponse ? <Notice>[] : List.of(_server);
    final fail = _failLoad;
    _failLoad = false;
    if (holdFetches) {
      final gate = Completer<void>();
      pendingFetches.add(gate);
      await gate.future;
    }
    if (fail) throw NoticeFailure(NoticeFailureKind.load);
    return unreadOnly ? snapshot.where((n) => !n.isRead).toList() : snapshot;
  }

  @override
  Future<void> markRead(String id) async {
    saveCalls.add('read:$id');
    await _save(() => _setRead((n) => n.id == id));
  }

  @override
  Future<void> markAllRead() async {
    saveCalls.add('all');
    await _save(() => _setRead((_) => true));
  }

  Future<void> _save(void Function() apply) async {
    final fail = _failSave;
    _failSave = false;
    if (holdSaves) {
      final gate = Completer<void>();
      pendingSaves.add(gate);
      await gate.future;
    }
    if (fail) throw NoticeFailure(saveFailureKind);
    apply();
  }

  void _setRead(bool Function(Notice) where) {
    _server = [
      for (final n in _server) where(n) ? n.copyWith(isRead: true) : n,
    ];
  }

  bool holdResets = false;
  final List<Completer<void>> pendingResets = [];
  NoticeFailureKind? _failReset;

  /// Makes the next [reset] throw [NoticeFailure] of [kind] once.
  void failNextReset(NoticeFailureKind kind) => _failReset = kind;

  /// Simulates a server-side change made outside the controller.
  void serverMarkAllRead() => _setRead((_) => true);

  @override
  Future<void> reset() async {
    resetCalls++;
    final fail = _failReset;
    _failReset = null;
    if (holdResets) {
      final gate = Completer<void>();
      pendingResets.add(gate);
      await gate.future;
    }
    if (fail != null) throw NoticeFailure(fail);
    _server = List.of(_seed);
    emptyResponse = false;
  }

  void releaseReset() => pendingResets.removeAt(0).complete();

  @override
  void failNextLoad() => _failLoad = true;

  @override
  void failNextSave() => _failSave = true;

  void releaseFetch() => pendingFetches.removeAt(0).complete();
  void releaseSave() => pendingSaves.removeAt(0).complete();
}

Notice testNotice(String id, {bool isRead = false}) => Notice(
  id: id,
  category: 'exam',
  titleEn: 'Title $id',
  titleBn: 'শিরোনাম $id',
  bodyEn: 'Body $id',
  bodyBn: 'বিবরণ $id',
  publishedAt: '2026-01-01T09:00:00Z',
  isRead: isRead,
);
