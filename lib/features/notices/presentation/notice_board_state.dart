import 'package:flutter/foundation.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';

const Object _unset = Object();

/// Immutable view state for the single notice board screen.
///
/// Plain Dart object (not Freezed) per contract; every mutation goes through
/// [copyWith], which can clear nullable fields by passing `null` explicitly.
@immutable
class NoticeBoardState {
  const NoticeBoardState({
    this.notices = const [],
    this.isLoading = false,
    this.hasLoaded = false,
    this.isRefreshing = false,
    this.isSaving = false,
    this.unreadOnly = false,
    this.expandedId,
    this.loadError,
    this.saveErrorToken = 0,
    this.saveError,
  });

  /// Every fetched notice (filtering is local).
  final List<Notice> notices;

  /// True only during the first load (skeleton state).
  final bool isLoading;

  /// True once any fetch has succeeded.
  final bool hasLoaded;

  /// True during pull-to-refresh / reload after a successful load.
  final bool isRefreshing;

  /// True while a read mutation is being persisted.
  final bool isSaving;

  final bool unreadOnly;

  /// The single inline-expanded notice, if any.
  final String? expandedId;

  /// Last fetch failure. With [hasLoaded] false this is a first-load error;
  /// with [hasLoaded] true existing [notices] are kept and this is a refresh
  /// error.
  final NoticeFailureKind? loadError;

  /// Incremented once per failed save operation (rollback snackbar event).
  final int saveErrorToken;

  /// Last save failure kind; non-null while a retry is offered.
  final NoticeFailureKind? saveError;

  int get unreadCount => notices.where((n) => !n.isRead).length;

  /// All notices, or unread notices plus the expanded one pinned even when it
  /// has become read.
  List<Notice> get visibleNotices {
    if (!unreadOnly) return notices;
    return notices
        .where((n) => !n.isRead || n.id == expandedId)
        .toList(growable: false);
  }

  bool get hasSaveRetry => saveError != null;

  /// True when first load failed and there is no content to show.
  bool get hasFirstLoadError => !hasLoaded && loadError != null;

  NoticeBoardState copyWith({
    List<Notice>? notices,
    bool? isLoading,
    bool? hasLoaded,
    bool? isRefreshing,
    bool? isSaving,
    bool? unreadOnly,
    Object? expandedId = _unset,
    Object? loadError = _unset,
    int? saveErrorToken,
    Object? saveError = _unset,
  }) {
    return NoticeBoardState(
      notices: notices ?? this.notices,
      isLoading: isLoading ?? this.isLoading,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSaving: isSaving ?? this.isSaving,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      expandedId: identical(expandedId, _unset)
          ? this.expandedId
          : expandedId as String?,
      loadError: identical(loadError, _unset)
          ? this.loadError
          : loadError as NoticeFailureKind?,
      saveErrorToken: saveErrorToken ?? this.saveErrorToken,
      saveError: identical(saveError, _unset)
          ? this.saveError
          : saveError as NoticeFailureKind?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoticeBoardState &&
          listEquals(other.notices, notices) &&
          other.isLoading == isLoading &&
          other.hasLoaded == hasLoaded &&
          other.isRefreshing == isRefreshing &&
          other.isSaving == isSaving &&
          other.unreadOnly == unreadOnly &&
          other.expandedId == expandedId &&
          other.loadError == loadError &&
          other.saveErrorToken == saveErrorToken &&
          other.saveError == saveError;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(notices),
    isLoading,
    hasLoaded,
    isRefreshing,
    isSaving,
    unreadOnly,
    expandedId,
    loadError,
    saveErrorToken,
    saveError,
  );

  @override
  String toString() =>
      'NoticeBoardState(notices: ${notices.length}, unread: $unreadCount, '
      'isLoading: $isLoading, hasLoaded: $hasLoaded, '
      'isRefreshing: $isRefreshing, isSaving: $isSaving, '
      'unreadOnly: $unreadOnly, expandedId: $expandedId, '
      'loadError: $loadError, saveErrorToken: $saveErrorToken, '
      'saveError: $saveError)';
}
