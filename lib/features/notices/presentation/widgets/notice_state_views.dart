import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../domain/notices_repository.dart';
import '../failure_messages.dart';
import '../notice_keys.dart';

/// Shared centred layout for empty / caught-up / error states.
/// Garmin pattern: restrained icon medallion, short headline, one line of
/// explanation, a single clear action. No illustration or hero art.
class _StateMessage extends StatelessWidget {
  const _StateMessage({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 34, color: iconColor),
              ),
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                body,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.xl),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NoticesEmptyView extends StatelessWidget {
  const NoticesEmptyView({super.key, required this.onRefresh});

  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return _StateMessage(
      key: NoticeKeys.stateEmpty,
      icon: Icons.inbox_outlined,
      iconColor: tokens.accentText,
      iconBackground: tokens.iconTile,
      title: context.tr('empty.title'),
      body: context.tr('empty.body'),
      action: OutlinedButton.icon(
        key: NoticeKeys.refreshEmpty,
        onPressed: onRefresh,
        icon: const Icon(Icons.refresh),
        label: Text(context.tr('actions.refresh')),
      ),
    );
  }
}

class NoticesCaughtUpView extends StatelessWidget {
  const NoticesCaughtUpView({super.key, required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return _StateMessage(
      key: NoticeKeys.stateCaughtUp,
      icon: Icons.task_alt,
      iconColor: tokens.accentText,
      iconBackground: tokens.iconTile,
      title: context.tr('caught_up.title'),
      body: context.tr('caught_up.body'),
      action: TextButton(
        key: NoticeKeys.showAll,
        onPressed: onShowAll,
        child: Text(context.tr('actions.show_all')),
      ),
    );
  }
}

/// First-load failure. PayPal pattern: plain-language explanation of what
/// happened and one prominent retry; no raw error text.
class NoticesErrorView extends StatelessWidget {
  const NoticesErrorView({
    super.key,
    required this.kind,
    required this.busy,
    required this.onRetry,
  });

  final NoticeFailureKind? kind;
  final bool busy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final offline = FailureMessages.isOffline(kind);
    final reduced = AppMotion.reduced(context);
    return _StateMessage(
      key: NoticeKeys.stateError,
      icon: offline ? Icons.cloud_off_outlined : Icons.error_outline,
      iconColor: tokens.dangerText,
      iconBackground: tokens.dangerSurface,
      title: context.tr(FailureMessages.loadTitle(kind)),
      body: context.tr(FailureMessages.loadBody(kind)),
      action: FilledButton.icon(
        key: NoticeKeys.retryLoad,
        onPressed: busy ? null : onRetry,
        icon: busy && !reduced
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh),
        label: Text(context.tr('actions.try_again')),
      ),
    );
  }
}

/// Refresh failed while content exists: keep the list, explain, offer retry.
class RefreshErrorBanner extends StatelessWidget {
  const RefreshErrorBanner({
    super.key,
    required this.kind,
    required this.busy,
    required this.onRetry,
  });

  final NoticeFailureKind? kind;
  final bool busy;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      key: NoticeKeys.stateRefreshError,
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.dangerSurface,
          borderRadius: BorderRadius.circular(AppRadii.tile),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(
                FailureMessages.isOffline(kind)
                    ? Icons.cloud_off_outlined
                    : Icons.error_outline,
                size: 20,
                color: tokens.dangerText,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.tr(FailureMessages.refresh(kind)),
                  style: textTheme.bodySmall?.copyWith(color: tokens.ink),
                ),
              ),
              TextButton(
                key: NoticeKeys.retryLoad,
                onPressed: busy ? null : onRetry,
                child: Text(context.tr('actions.retry')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
