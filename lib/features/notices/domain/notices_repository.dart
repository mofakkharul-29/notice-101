import 'notice.dart';

/// Why a notices operation failed. Presentation maps each kind to a
/// localized, friendly message; raw errors never reach the user.
enum NoticeFailureKind { offline, load, save, storage }

/// Typed failure thrown by [NoticesRepository] operations.
class NoticeFailure implements Exception {
  const NoticeFailure(this.kind);

  final NoticeFailureKind kind;

  @override
  bool operator ==(Object other) =>
      other is NoticeFailure && other.kind == kind;

  @override
  int get hashCode => kind.hashCode;

  @override
  String toString() => 'NoticeFailure(${kind.name})';
}

/// Source of notices and their read flags.
///
/// All failures are thrown as [NoticeFailure].
abstract interface class NoticesRepository {
  Future<List<Notice>> fetchNotices({bool unreadOnly = false});

  Future<void> markRead(String id);

  Future<void> markAllRead();

  /// Restores fixtures: clears persisted read flags and mock switches.
  Future<void> reset();

  /// Mock control: when true, fetches return an empty list.
  bool get emptyResponse;
  set emptyResponse(bool value);

  /// Mock control: the next fetch fails once with [NoticeFailureKind.load].
  void failNextLoad();

  /// Mock control: the next save fails once with [NoticeFailureKind.save].
  void failNextSave();
}
