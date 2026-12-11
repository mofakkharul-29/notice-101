import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../notice_keys.dart';

/// Five placeholder rows (wireframe), shown for the whole initial fetch.
/// Gentle opacity pulse; static when the OS disables animations.
class NoticeSkeletonList extends StatefulWidget {
  const NoticeSkeletonList({super.key, this.rows = 5});

  final int rows;

  @override
  State<NoticeSkeletonList> createState() => _NoticeSkeletonListState();
}

class _NoticeSkeletonListState extends State<NoticeSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.55,
    upperBound: 1,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: NoticeKeys.stateLoading,
      container: true,
      liveRegion: true,
      label: context.tr('loading.semantics'),
      excludeSemantics: true,
      child: FadeTransition(
        opacity: _pulse,
        child: Column(
          children: [
            for (var i = 0; i < widget.rows; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _SkeletonCard(wideTitle: i.isEven),
              ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.wideTitle});

  final bool wideTitle;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: tokens.skeleton,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.card,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.skeleton,
              borderRadius: BorderRadius.circular(AppRadii.tile),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(0.4, 10),
                const SizedBox(height: AppSpacing.sm + 2),
                bar(wideTitle ? 0.92 : 0.78, 14),
                const SizedBox(height: AppSpacing.sm),
                bar(wideTitle ? 0.6 : 0.5, 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
