import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import 'failure_messages.dart';
import 'notice_board_state.dart';
import 'notice_keys.dart';
import 'notices_controller.dart';
import 'widgets/debug_controls_sheet.dart';
import 'widgets/notice_board_header.dart';
import 'widgets/notice_card.dart';
import 'widgets/notice_skeleton.dart';
import 'widgets/notice_state_views.dart';
import 'widgets/preferences_sheet.dart';

/// The single notice board screen. Reads only the generated controller
/// (presentation) and domain types; never imports data.
class NoticeBoardScreen extends ConsumerStatefulWidget {
  const NoticeBoardScreen({super.key});

  @override
  ConsumerState<NoticeBoardScreen> createState() => _NoticeBoardScreenState();
}

class _NoticeBoardScreenState extends ConsumerState<NoticeBoardScreen> {
  /// Token of the rollback snackbar currently on screen, if any.
  int? _visibleSaveErrorToken;

  NoticesController get _controller =>
      ref.read(noticesControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Trigger the initial load exactly once, after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_controller.load());
    });
  }

  void _onStateChanged(NoticeBoardState? previous, NoticeBoardState next) {
    final tokenChanged = next.saveErrorToken != previous?.saveErrorToken;
    if (tokenChanged && next.saveError != null) {
      _showRollbackSnackbar(next);
      return;
    }
    // Retry succeeded (or error cleared elsewhere): drop the stale snackbar.
    if (_visibleSaveErrorToken != null && !next.hasSaveRetry) {
      _visibleSaveErrorToken = null;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
  }

  void _showRollbackSnackbar(NoticeBoardState state) {
    final messenger = ScaffoldMessenger.of(context);
    final token = state.saveErrorToken;
    _visibleSaveErrorToken = token;
    messenger.removeCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        key: NoticeKeys.saveErrorSnackbar,
        content: Text(context.tr(FailureMessages.save(state.saveError))),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          key: NoticeKeys.retrySave,
          label: context.tr('actions.retry'),
          onPressed: () => unawaited(_controller.retrySave()),
        ),
      ),
    );
    unawaited(
      controller.closed.then((reason) {
        if (!mounted || reason == SnackBarClosedReason.action) return;
        if (_visibleSaveErrorToken == token) _visibleSaveErrorToken = null;
        // Dismissed/timed out without Retry: forget only this failure, never
        // a newer one that replaced it.
        final current = ref.read(noticesControllerProvider);
        if (current.saveErrorToken == token && current.hasSaveRetry) {
          _controller.clearSaveError();
        }
      }),
    );
  }

  /// A reload is in flight. A mock reset is exposed only as `isRefreshing`
  /// (or `isLoading` before the first load) and the controller rejects card
  /// taps and saves until it finishes, so the UI shows them disabled rather
  /// than active-but-ignored. Filters and preferences stay enabled.
  bool _reloadBusy(NoticeBoardState state) =>
      state.isRefreshing || state.isLoading;

  /// Card taps are disabled during a reload (see [_reloadBusy]). While a save
  /// is pending: unread cards (opening one is a save) and the card being
  /// saved (a repeat tap must not collapse it) are disabled.
  bool _canTap(NoticeBoardState state, String id, bool isRead) {
    if (_reloadBusy(state)) return false;
    if (!state.isSaving) return true;
    if (state.expandedId == id) return false;
    return isRead;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<NoticeBoardState>(noticesControllerProvider, _onStateChanged);
    final state = ref.watch(noticesControllerProvider);
    final tokens = AppTokens.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final canRefresh = !state.isSaving && !state.isLoading;

    return Scaffold(
      backgroundColor: tokens.page,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: tokens.accent,
          backgroundColor: tokens.card,
          // Refresh must not overwrite optimistic state: disabled while saving.
          notificationPredicate: (notification) =>
              canRefresh && notification.depth == 0,
          onRefresh: () => _controller.refresh(),
          child: CustomScrollView(
            key: NoticeKeys.noticeList,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: NoticeBoardHeader(
                  state: state,
                  onPreferences: () => showPreferencesSheet(context),
                  onDebugControls: () => showDebugControlsSheet(context),
                ),
              ),
              if (state.notices.isNotEmpty)
                SliverToBoxAdapter(
                  child: NoticeFilterBar(
                    state: state,
                    onFilterChanged: _controller.setUnreadOnly,
                    onMarkAllRead:
                        state.unreadCount > 0 &&
                            !state.isSaving &&
                            !_reloadBusy(state)
                        ? () => unawaited(_controller.markAllRead())
                        : null,
                  ),
                ),
              if (state.notices.isNotEmpty && state.loadError != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: RefreshErrorBanner(
                      kind: state.loadError,
                      busy: state.isRefreshing,
                      onRetry: canRefresh
                          ? () => unawaited(_controller.refresh())
                          : null,
                    ),
                  ),
                ),
              ..._content(state),
              SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.xxl + bottomInset),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(NoticeBoardState state) {
    const listPadding = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

    if (state.notices.isEmpty) {
      if (state.loadError != null && !state.isLoading) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: NoticesErrorView(
              kind: state.loadError,
              busy: state.isRefreshing || state.isLoading,
              onRetry: () => unawaited(
                state.hasLoaded ? _controller.refresh() : _controller.load(),
              ),
            ),
          ),
        ];
      }
      if (state.isLoading || !state.hasLoaded) {
        return [
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            sliver: SliverToBoxAdapter(child: NoticeSkeletonList()),
          ),
        ];
      }
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: NoticesEmptyView(
            onRefresh: state.isRefreshing
                ? null
                : () => unawaited(_controller.refresh()),
          ),
        ),
      ];
    }

    final visible = state.visibleNotices;
    if (visible.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: NoticesCaughtUpView(
            onShowAll: () => _controller.setUnreadOnly(false),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: listPadding.copyWith(top: AppSpacing.xs),
        sliver: SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final notice = visible[index];
            final expanded = state.expandedId == notice.id;
            return NoticeCard(
              key: ValueKey<String>('notice-card-${notice.id}'),
              notice: notice,
              expanded: expanded,
              saving: expanded && state.isSaving,
              onTap: _canTap(state, notice.id, notice.isRead)
                  ? () => unawaited(_controller.toggleExpanded(notice.id))
                  : null,
            );
          },
        ),
      ),
    ];
  }
}
