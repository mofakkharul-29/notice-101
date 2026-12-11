import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/notice.dart';
import '../notice_keys.dart';
import 'category_visuals.dart';

/// Inline accordion notice card (IKEA pattern: heading stays visible, the
/// chevron conveys expansion, body opens in place) with Deel-style
/// category · time / title hierarchy.
///
/// Unread is conveyed by a text "New" badge and a heavier title, plus a pale
/// cyan tint — never colour alone. Read text keeps full contrast.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.notice,
    required this.expanded,
    required this.saving,
    required this.onTap,
  });

  final Notice notice;
  final bool expanded;

  /// True while a read save is pending and this card is the open one.
  final bool saving;

  /// Null disables the card (e.g. a competing save is pending).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final duration = AppMotion.of(context);
    final isBangla = context.locale.languageCode == 'bn';
    final unread = !notice.isRead;

    final title = isBangla ? notice.titleBn : notice.titleEn;
    final body = isBangla ? notice.bodyBn : notice.bodyEn;
    final visual = CategoryVisual.of(notice.category);
    final category = visual.label(context, notice.category);
    final time = formatPublishedAt(context, notice.publishedAt);
    final statusText = _statusText(context);

    final semanticsLabel = [
      context.tr(unread ? 'notice.unread' : 'notice.read'),
      category,
      title,
      context.tr('notice.published', namedArgs: {'time': time}),
      if (expanded) body,
      if (expanded && statusText != null) statusText,
    ].join('. ');

    final hint = expanded
        ? context.tr('notice.hint_collapse')
        : context.tr(unread ? 'notice.hint_expand' : 'notice.hint_expand_read');

    return Semantics(
      container: true,
      button: true,
      expanded: expanded,
      enabled: onTap != null,
      label: semanticsLabel,
      onTapHint: hint,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: unread ? tokens.cardUnread : tokens.card,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: expanded
                ? tokens.accent
                : (unread ? tokens.cardUnreadBorder : tokens.cardBorder),
            width: expanded ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: NoticeKeys.notice(notice.id),
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CategoryTile(icon: visual.icon, unread: unread),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xxs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                // In the metadata line (not a trailing
                                // column) so the title keeps full width at
                                // large text scales.
                                if (unread)
                                  _NewBadge(label: context.tr('notice.new')),
                                Text(
                                  category,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: tokens.accentText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  time,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              title,
                              style: textTheme.titleMedium?.copyWith(
                                color: tokens.ink,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AnimatedRotation(
                            turns: expanded ? 0.5 : 0,
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              Icons.expand_more,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: expanded
                        ? _ExpandedBody(
                            id: notice.id,
                            body: body,
                            statusText: statusText!,
                            unread: unread,
                            saving: saving,
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _statusText(BuildContext context) {
    if (!expanded) return null;
    if (saving) return context.tr('notice.status_saving');
    if (notice.isRead) return context.tr('notice.status_read');
    return context.tr('notice.status_unsaved');
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.icon, required this.unread});

  final IconData icon;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: unread ? tokens.iconTileUnread : tokens.iconTile,
        borderRadius: BorderRadius.circular(AppRadii.tile),
      ),
      child: Icon(icon, size: 22, color: tokens.accentText),
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.badge,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.onBadge,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

class _ExpandedBody extends StatelessWidget {
  const _ExpandedBody({
    required this.id,
    required this.body,
    required this.statusText,
    required this.unread,
    required this.saving,
  });

  final String id;
  final String body;
  final String statusText;
  final bool unread;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final reduced = AppMotion.reduced(context);

    final Widget statusIcon;
    final Color statusColor;
    if (saving) {
      statusColor = tokens.textSecondary;
      statusIcon = reduced
          ? Icon(Icons.schedule, size: 16, color: statusColor)
          : SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.accent,
              ),
            );
    } else if (unread) {
      statusColor = tokens.dangerText;
      statusIcon = Icon(Icons.error_outline, size: 16, color: statusColor);
    } else {
      statusColor = tokens.accentText;
      statusIcon = Icon(
        Icons.check_circle_outline,
        size: 16,
        color: statusColor,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: AppSpacing.lg, color: tokens.cardBorder),
          Text(
            body,
            key: NoticeKeys.noticeBody(id),
            style: textTheme.bodyMedium?.copyWith(color: tokens.ink),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            key: NoticeKeys.noticeStatus(id),
            children: [
              statusIcon,
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  statusText,
                  style: textTheme.labelMedium?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
