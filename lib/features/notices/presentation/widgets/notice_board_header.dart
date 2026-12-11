import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization.dart';
import '../../../../core/theme/app_tokens.dart';
import '../failure_messages.dart';
import '../notice_board_state.dart';
import '../notice_keys.dart';
import 'segmented_choice.dart';

/// Android header: title + live unread summary, and two compact actions.
/// No iOS large-title chrome, no hero, no tabs.
class NoticeBoardHeader extends StatelessWidget {
  const NoticeBoardHeader({
    super.key,
    required this.state,
    required this.onPreferences,
    required this.onDebugControls,
  });

  final NoticeBoardState state;
  final VoidCallback onPreferences;
  final VoidCallback onDebugControls;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final String subtitle;
    final firstLoadFailed =
        !state.hasLoaded && state.loadError != null && !state.isLoading;
    if (firstLoadFailed) {
      // Don't claim an ongoing fetch after it failed; the body explains why.
      subtitle = context.tr(
        FailureMessages.isOffline(state.loadError)
            ? 'app.subtitle_not_loaded_offline'
            : 'app.subtitle_not_loaded',
      );
    } else if (!state.hasLoaded) {
      subtitle = context.tr('app.subtitle_loading');
    } else if (state.isSaving) {
      subtitle = context.tr('app.saving');
    } else if (state.unreadCount > 0) {
      subtitle = context.tr(
        'app.subtitle_unread',
        namedArgs: {'count': localizedCount(context, state.unreadCount)},
      );
    } else {
      subtitle = context.tr('app.subtitle_caught_up');
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg + AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      context.tr('app.title'),
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: NoticeKeys.preferences,
            tooltip: context.tr('actions.preferences'),
            onPressed: onPreferences,
            icon: const Icon(Icons.tune),
          ),
          IconButton(
            key: NoticeKeys.debugControls,
            tooltip: context.tr('actions.debug'),
            onPressed: onDebugControls,
            icon: const Icon(Icons.science_outlined),
          ),
        ],
      ),
    );
  }
}

/// All/Unread with global unread count (Deel), plus Mark all read.
class NoticeFilterBar extends StatelessWidget {
  const NoticeFilterBar({
    super.key,
    required this.state,
    required this.onFilterChanged,
    required this.onMarkAllRead,
  });

  final NoticeBoardState state;
  final ValueChanged<bool> onFilterChanged;
  final VoidCallback? onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final count = localizedCount(context, state.unreadCount);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedChoice<bool>(
            semanticsLabel: context.tr('filter.label'),
            selected: state.unreadOnly,
            onChanged: onFilterChanged,
            options: [
              SegmentOption(
                value: false,
                key: NoticeKeys.filterAll,
                label: context.tr('filter.all'),
              ),
              SegmentOption(
                value: true,
                key: NoticeKeys.filterUnread,
                label: context.tr('filter.unread'),
                count: count,
                semanticsLabel: context.tr(
                  'filter.unread_semantics',
                  namedArgs: {'count': count},
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: NoticeKeys.markAllRead,
              onPressed: onMarkAllRead,
              icon: const Icon(Icons.done_all, size: 20),
              label: Text(context.tr('actions.mark_all_read')),
            ),
          ),
        ],
      ),
    );
  }
}
