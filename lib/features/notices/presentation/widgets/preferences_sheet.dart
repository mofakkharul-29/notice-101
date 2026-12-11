import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/preferences/theme_mode_controller.dart';
import '../../../../core/localization.dart';
import '../../../../core/theme/app_tokens.dart';
import '../notice_keys.dart';
import 'segmented_choice.dart';

Future<void> showPreferencesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => const PreferencesSheet(),
  );
}

/// Compact language + appearance sheet. Both choices persist.
class PreferencesSheet extends ConsumerWidget {
  const PreferencesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final themeMode = ref.watch(themeModeControllerProvider);
    final languageCode = context.locale.languageCode;

    Widget sectionLabel(String key) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        context.tr(key),
        style: textTheme.labelLarge?.copyWith(
          color: tokens.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.tr('preferences.title'),
              style: textTheme.titleLarge?.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          sectionLabel('preferences.language'),
          SegmentedChoice<String>(
            semanticsLabel: context.tr('preferences.language'),
            selected: languageCode,
            onChanged: (code) => context.setLocale(
              code == AppLocales.bangla.languageCode
                  ? AppLocales.bangla
                  : AppLocales.english,
            ),
            options: [
              SegmentOption(
                value: AppLocales.english.languageCode,
                key: NoticeKeys.languageEn,
                label: context.tr('preferences.english'),
              ),
              SegmentOption(
                value: AppLocales.bangla.languageCode,
                key: NoticeKeys.languageBn,
                label: context.tr('preferences.bangla'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          sectionLabel('preferences.theme'),
          SegmentedChoice<ThemeMode>(
            semanticsLabel: context.tr('preferences.theme'),
            selected: themeMode,
            onChanged: (mode) => ref
                .read(themeModeControllerProvider.notifier)
                .setThemeMode(mode),
            options: [
              SegmentOption(
                value: ThemeMode.system,
                key: NoticeKeys.themeSystem,
                icon: Icons.brightness_auto_outlined,
                label: context.tr('preferences.theme_system'),
              ),
              SegmentOption(
                value: ThemeMode.light,
                key: NoticeKeys.themeLight,
                icon: Icons.light_mode_outlined,
                label: context.tr('preferences.theme_light'),
              ),
              SegmentOption(
                value: ThemeMode.dark,
                key: NoticeKeys.themeDark,
                icon: Icons.dark_mode_outlined,
                label: context.tr('preferences.theme_dark'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
