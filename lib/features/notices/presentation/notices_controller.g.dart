// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notices_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(NoticesController)
final noticesControllerProvider = NoticesControllerProvider._();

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
final class NoticesControllerProvider
    extends $NotifierProvider<NoticesController, NoticeBoardState> {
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
  NoticesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noticesControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noticesControllerHash();

  @$internal
  @override
  NoticesController create() => NoticesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NoticeBoardState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NoticeBoardState>(value),
    );
  }
}

String _$noticesControllerHash() => r'72a03b1d087e5fdef939a448a53cb6cbd7016713';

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

abstract class _$NoticesController extends $Notifier<NoticeBoardState> {
  NoticeBoardState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<NoticeBoardState, NoticeBoardState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NoticeBoardState, NoticeBoardState>,
              NoticeBoardState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
