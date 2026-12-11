import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';

class SegmentOption<T> {
  const SegmentOption({
    required this.value,
    required this.label,
    required this.key,
    this.icon,
    this.count,
    this.semanticsLabel,
  });

  final T value;
  final String label;
  final Key key;
  final IconData? icon;

  /// Already-localized count shown as a pill (e.g. unread count).
  final String? count;
  final String? semanticsLabel;
}

/// Compact Android segmented control (Deel / monday.com filter pattern):
/// a tinted track with a lifted selected segment. Selection is conveyed by
/// surface, weight and semantics, not colour alone. Each segment is ≥ 48dp
/// and labels wrap for large Bangla text.
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.semanticsLabel,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final duration = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.segmentTrack,
          borderRadius: BorderRadius.circular(AppRadii.segment + 4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          // IntrinsicHeight keeps segments equal when one label wraps.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final option in options)
                  Expanded(
                    child: _Segment<T>(
                      option: option,
                      selected: option.value == selected,
                      duration: duration,
                      tokens: tokens,
                      textTheme: textTheme,
                      onTap: onChanged == null
                          ? null
                          : () => onChanged!(option.value),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.duration,
    required this.tokens,
    required this.textTheme,
    required this.onTap,
  });

  final SegmentOption<T> option;
  final bool selected;
  final Duration duration;
  final AppTokens tokens;
  final TextTheme textTheme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = textTheme.labelLarge?.copyWith(
      color: tokens.ink,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    );

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      label: option.semanticsLabel ?? option.label,
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? tokens.segmentSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.segment),
          border: Border.all(
            color: selected ? tokens.cardBorder : Colors.transparent,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: tokens.ink.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: option.key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.segment),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    if (option.icon != null)
                      Icon(option.icon, size: 18, color: tokens.ink),
                    Text(
                      option.label,
                      textAlign: TextAlign.center,
                      style: labelStyle,
                    ),
                    if (option.count != null)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: selected ? tokens.badge : tokens.card,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          child: Text(
                            option.count!,
                            style: textTheme.labelMedium?.copyWith(
                              color: selected ? tokens.onBadge : tokens.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
