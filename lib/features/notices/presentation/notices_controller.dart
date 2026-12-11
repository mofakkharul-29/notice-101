import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/notice.dart';
import '../domain/notices_repository.dart';
import '../domain/providers.dart';
import 'notice_board_state.dart';

part 'notices_controller.g.dart';

/// A read mutation that failed and can be retried exactly as intended.
sealed class _SaveIntent {
  const _SaveIntent();
}

final class _MarkReadIntent extends _SaveIntent {
  const _MarkReadIntent(this.id);
  final String id;

  @override
  bool operator ==(Object other) => other is _MarkReadIntent && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

final class _MarkAllReadIntent extends _SaveIntent {
  const _MarkAllReadIntent();

  @override
  bool operator ==(Object other) => other is _MarkAllReadIntent;

  @override
  int get hashCode => (_MarkAllReadIntent).hashCode;
}

/// Board controller.
///
/// Concurrency rules:
/// * Only one save runs at a time. A competing save request (open an unread
///   card, mark all read) while [NoticeBoardState.isSaving] is rejected as a
///   no-op; the UI disables these actions while pending.
/// * Retry is never silently dropped: tapped while a different save is
///   pending, the failed intent is queued (one slot, duplicates ignored) and
///   started synchronously when that save settles, so nothing can slip in
///   between. If the pending save already covers the intent, the tap is a
///   no-op; an intent satisfied in the meantime (e.g. by mark-all) is not
///   re-saved. Dismissal, reset and disposal cancel the queued retry.
/// * Taps on any card whose read flag is part of the pending save (single or
///   mark-all) are ignored, so a duplicate tap never collapses it.
/// * Each fetch has a generation; superseded fetch results are discarded.
/// * A fetch that overlaps any save keeps the locally known read flags, so a
///   refresh can never stale-overwrite an optimistic or just-saved state.
/// * Reset is one guarded operation spanning `repository.reset()` and the
///   reload. It invalidates in-flight fetches immediately, is exposed as
///   [NoticeBoardState.isRefreshing] (or [NoticeBoardState.isLoading] before
///   the first successful load), and rejects card taps, saves, refresh and
///   other mock controls until it finishes.
/// * No state is written after the provider is disposed ([Ref.mounted]).
@Riverpod(keepAlive: true)
class NoticesController extends _$NoticesController {
  /// Ids whose read flag the in-flight save is persisting.
  Set<String> _pendingIds = const {};

  _SaveIntent? _failedIntent;

  /// The intent the in-flight save represents (null when idle).
  _SaveIntent? _inFlightIntent;

  /// Retry requested while another save was pending; run when it settles.
  _SaveIntent? _queuedRetry;
  Completer<void>? _queuedRetryDone;

  bool _resetting = false;

  /// Incremented whenever a save starts.
  int _writeEpoch = 0;

  /// Incremented whenever a fetch starts or is invalidated; only the latest
  /// result applies.
  int _fetchGeneration = 0;

  NoticesRepository get _repository => ref.read(noticesRepositoryProvider);

  bool get _writesBlocked => state.isSaving || _resetting;

  @override
  NoticeBoardState build() => const NoticeBoardState();

  // ---------------------------------------------------------------- loading

  /// Initial load. No-op once content has loaded or while loading; after a
  /// first-load error this is the Retry action.
  Future<void> load() async {
    if (state.hasLoaded || state.isLoading || _resetting) return;
    await _fetch(initial: true);
  }

  /// Pull-to-refresh. Keeps existing content; failure sets [loadError] while
  /// keeping [notices]. Ignored while a save, reset or fetch is running.
  Future<void> refresh() async {
    if (!state.hasLoaded) return load();
    if (state.isLoading || state.isRefreshing || _writesBlocked) return;
    await _fetch(initial: false);
  }

  Future<void> _fetch({required bool initial}) async {
    final generation = ++_fetchGeneration;
    final epochAtStart = _writeEpoch;
    state = initial
        ? state.copyWith(isLoading: true, isRefreshing: false, loadError: null)
        : state.copyWith(isRefreshing: true);
    try {
      final fetched = await _repository.fetchNotices();
      if (!ref.mounted || generation != _fetchGeneration) return;
      final overlapsWrite = _writeEpoch != epochAtStart || state.isSaving;
      final notices = overlapsWrite ? _keepLocalReadFlags(fetched) : fetched;
      final expandedId = state.expandedId;
      state = state.copyWith(
        notices: List.unmodifiable(notices),
        isLoading: false,
        isRefreshing: false,
        hasLoaded: true,
        loadError: null,
        expandedId: expandedId != null && notices.any((n) => n.id == expandedId)
            ? expandedId
            : null,
      );
    } catch (error) {
      if (!ref.mounted || generation != _fetchGeneration) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        loadError: _kindOf(error, NoticeFailureKind.load),
      );
    }
  }

  List<Notice> _keepLocalReadFlags(List<Notice> fetched) {
    final local = {for (final n in state.notices) n.id: n.isRead};
    return [
      for (final n in fetched)
        local.containsKey(n.id) && local[n.id] != n.isRead
            ? n.copyWith(isRead: local[n.id]!)
            : n,
    ];
  }

  // ----------------------------------------------------------------- filter

  /// Switching filter clears the expanded (possibly pinned) card.
  void setUnreadOnly(bool value) {
    if (state.unreadOnly == value) return;
    state = state.copyWith(unreadOnly: value, expandedId: null);
  }

  // ---------------------------------------------------------- read mutations

  /// Expands [id] inline (collapsing any other) and immediately marks it read
  /// if unread; tapping the expanded card collapses it (never marks unread).
  ///
  /// Ignored while resetting, and for any card covered by the pending save
  /// (a duplicate tap must not collapse it). While another save is pending,
  /// opening an unread card is rejected; read cards may still expand/collapse.
  Future<void> toggleExpanded(String id) async {
    if (_resetting || _pendingIds.contains(id)) return;
    final notice = _find(id);
    if (notice == null) return;

    if (state.expandedId == id) {
      state = state.copyWith(expandedId: null);
      return;
    }
    if (notice.isRead) {
      state = state.copyWith(expandedId: id);
      return;
    }
    if (state.isSaving) return;

    state = state.copyWith(expandedId: id);
    await _saveRead(id);
  }

  /// Marks every unread notice read in one atomic save with rollback.
  Future<void> markAllRead() async {
    if (_writesBlocked) return;
    await _saveAll();
  }

  /// Retries only the failed intent. A retried single read keeps its card
  /// open (does not collapse); a retried mark-all re-applies to notices that
  /// are unread at retry time.
  ///
  /// While a different save is pending the retry is queued and this future
  /// completes once the queued retry settles (or is cancelled).
  Future<void> retrySave() async {
    final intent = _failedIntent;
    if (intent == null || _resetting) return;
    if (state.isSaving) {
      if (_covers(intent)) return; // the pending save already persists it
      final queued = _queuedRetryDone;
      if (queued != null) return queued.future; // duplicate tap
      _queuedRetry = intent;
      final done = _queuedRetryDone = Completer<void>();
      return done.future;
    }
    await _runRetry(intent);
  }

  /// Dismisses the save error without retrying; cancels a queued retry.
  void clearSaveError() {
    _cancelQueuedRetry();
    _failedIntent = null;
    if (state.saveError != null) state = state.copyWith(saveError: null);
  }

  Future<void> _runRetry(_SaveIntent intent) async {
    switch (intent) {
      case _MarkReadIntent(:final id):
        final notice = _find(id);
        if (notice == null || notice.isRead) {
          // Already satisfied (e.g. by mark-all): never re-save.
          if (_failedIntent == intent) _clearFailure();
          return;
        }
        await _saveRead(id);
      case _MarkAllReadIntent():
        await _saveAll();
    }
  }

  bool _covers(_SaveIntent intent) =>
      _inFlightIntent == intent ||
      (intent is _MarkReadIntent && _pendingIds.contains(intent.id));

  /// Called once the in-flight save has settled. Starts the queued retry
  /// synchronously (no window for a competing save) or cancels it when the
  /// controller is disposed or resetting.
  void _drainQueuedRetry() {
    final intent = _queuedRetry;
    final done = _queuedRetryDone;
    _queuedRetry = null;
    _queuedRetryDone = null;
    if (intent == null || done == null) return;
    if (!ref.mounted || _resetting) {
      done.complete();
      return;
    }
    unawaited(_runRetry(intent).whenComplete(() => done.complete()));
  }

  void _cancelQueuedRetry() {
    final done = _queuedRetryDone;
    _queuedRetry = null;
    _queuedRetryDone = null;
    done?.complete();
  }

  Future<void> _saveRead(String id) async {
    final intent = _MarkReadIntent(id);
    _beginSave({id}, intent);
    try {
      await _repository.markRead(id);
      _endSave();
      if (!ref.mounted) return;
      if (_failedIntent == intent) {
        _failedIntent = null;
        state = state.copyWith(isSaving: false, saveError: null);
      } else {
        state = state.copyWith(isSaving: false);
      }
    } catch (error) {
      _endSave();
      if (!ref.mounted) return;
      _rollback({id}, intent, error);
    } finally {
      _drainQueuedRetry();
    }
  }

  Future<void> _saveAll() async {
    final affected = {
      for (final n in state.notices)
        if (!n.isRead) n.id,
    };
    if (affected.isEmpty) {
      if (_failedIntent is _MarkAllReadIntent) _clearFailure();
      return;
    }
    const intent = _MarkAllReadIntent();
    _beginSave(affected, intent);
    try {
      await _repository.markAllRead();
      _endSave();
      if (!ref.mounted) return;
      // Everything is read now, so any earlier failed intent is satisfied.
      _failedIntent = null;
      state = state.copyWith(isSaving: false, saveError: null);
    } catch (error) {
      _endSave();
      if (!ref.mounted) return;
      _rollback(affected, intent, error);
    } finally {
      _drainQueuedRetry();
    }
  }

  void _endSave() {
    _pendingIds = const {};
    _inFlightIntent = null;
  }

  /// Optimistically marks [ids] read and flags the save as pending.
  void _beginSave(Set<String> ids, _SaveIntent intent) {
    _writeEpoch++;
    _pendingIds = Set.unmodifiable(ids);
    _inFlightIntent = intent;
    state = state.copyWith(
      isSaving: true,
      notices: List.unmodifiable([
        for (final n in state.notices)
          ids.contains(n.id) && !n.isRead ? n.copyWith(isRead: true) : n,
      ]),
    );
  }

  /// Restores only the affected flags; the expanded card stays open.
  void _rollback(Set<String> ids, _SaveIntent intent, Object error) {
    _failedIntent = intent;
    state = state.copyWith(
      isSaving: false,
      notices: List.unmodifiable([
        for (final n in state.notices)
          ids.contains(n.id) && n.isRead ? n.copyWith(isRead: false) : n,
      ]),
      saveError: _kindOf(error, NoticeFailureKind.save),
      saveErrorToken: state.saveErrorToken + 1,
    );
  }

  void _clearFailure() {
    _failedIntent = null;
    state = state.copyWith(saveError: null);
  }

  // ---------------------------------------------------------- mock controls

  /// Arms a one-shot load failure. Ignored while resetting (reset clears
  /// mock switches, so arming during it would be nondeterministic).
  void failNextLoad() {
    if (!_resetting) _repository.failNextLoad();
  }

  /// Arms a one-shot save failure. Ignored while resetting.
  void failNextSave() {
    if (!_resetting) _repository.failNextSave();
  }

  bool get emptyResponse => _repository.emptyResponse;

  /// Toggles the empty fixture response and reloads. Ignored entirely while
  /// resetting; while a save is pending the flag applies to the next fetch.
  Future<void> setEmptyResponse(bool value) async {
    if (_resetting) return;
    _repository.emptyResponse = value;
    if (state.isSaving) return;
    await _fetch(initial: !state.hasLoaded);
  }

  /// Resets mock fixtures and reloads them as one guarded operation. Ignored
  /// while a save or another reset is pending. A reset failure keeps current
  /// content and surfaces as [NoticeBoardState.loadError]; it never throws.
  Future<void> resetFixtures() async {
    if (_writesBlocked) return;
    _resetting = true;
    _cancelQueuedRetry(); // defensive: the queue only exists while saving
    _fetchGeneration++; // invalidate any in-flight fetch immediately
    state = state.hasLoaded
        ? state.copyWith(isRefreshing: true, isLoading: false)
        : state.copyWith(isLoading: true, isRefreshing: false);
    try {
      try {
        await _repository.reset();
      } catch (error) {
        if (!ref.mounted) return;
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          loadError: _kindOf(error, NoticeFailureKind.storage),
        );
        return;
      }
      if (!ref.mounted) return;
      _failedIntent = null;
      state = state.copyWith(expandedId: null, saveError: null);
      await _fetch(initial: !state.hasLoaded);
    } finally {
      _resetting = false;
    }
  }

  // ---------------------------------------------------------------- helpers

  Notice? _find(String id) {
    for (final n in state.notices) {
      if (n.id == id) return n;
    }
    return null;
  }

  static NoticeFailureKind _kindOf(Object error, NoticeFailureKind fallback) =>
      error is NoticeFailure ? error.kind : fallback;
}
