import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../notice_keys.dart';
import '../notices_controller.dart';

Future<void> showDebugControlsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => const DebugControlsSheet(),
  );
}

/// Clearly-labelled mock controls. Every action delegates to the generated
/// controller, which forwards to the local mock repository. Nothing here
/// talks to a real network.
class DebugControlsSheet extends ConsumerStatefulWidget {
  const DebugControlsSheet({super.key});

  @override
  ConsumerState<DebugControlsSheet> createState() => _DebugControlsSheetState();
}

class _DebugControlsSheetState extends ConsumerState<DebugControlsSheet> {
  bool _loadArmed = false;
  bool _saveArmed = false;
  bool? _emptyResponse;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(noticesControllerProvider);
    final controller = ref.read(noticesControllerProvider.notifier);
    final emptyResponse = _emptyResponse ?? controller.emptyResponse;
    final busy = state.isSaving || state.isLoading || state.isRefreshing;
    // Arming failures is rejected by the controller during a reset, which is
    // only observable as a reload (isRefreshing/isLoading).
    final reloadBusy = state.isLoading || state.isRefreshing;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.tr('debug.title'),
                    style: textTheme.titleLarge?.copyWith(
                      color: tokens.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.dangerSurface,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      context.tr('debug.badge'),
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.dangerText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Text(
              context.tr('debug.description'),
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
          ListTile(
            key: NoticeKeys.failNextLoad,
            enabled: !reloadBusy,
            leading: const Icon(Icons.cloud_off_outlined),
            title: Text(context.tr('debug.fail_next_load')),
            subtitle: Text(
              context.tr(
                _loadArmed ? 'debug.armed' : 'debug.fail_next_load_body',
              ),
            ),
            trailing: _loadArmed ? const Icon(Icons.check) : null,
            onTap: () {
              controller.failNextLoad();
              setState(() => _loadArmed = true);
            },
          ),
          ListTile(
            key: NoticeKeys.failNextSave,
            enabled: !reloadBusy,
            leading: const Icon(Icons.sync_problem_outlined),
            title: Text(context.tr('debug.fail_next_save')),
            subtitle: Text(
              context.tr(
                _saveArmed ? 'debug.armed' : 'debug.fail_next_save_body',
              ),
            ),
            trailing: _saveArmed ? const Icon(Icons.check) : null,
            onTap: () {
              controller.failNextSave();
              setState(() => _saveArmed = true);
            },
          ),
          SwitchListTile(
            key: NoticeKeys.emptyResponse,
            secondary: const Icon(Icons.inbox_outlined),
            title: Text(context.tr('debug.empty_response')),
            subtitle: Text(context.tr('debug.empty_response_body')),
            value: emptyResponse,
            onChanged: busy
                ? null
                : (value) {
                    setState(() => _emptyResponse = value);
                    unawaited(controller.setEmptyResponse(value));
                  },
          ),
          ListTile(
            key: NoticeKeys.resetFixtures,
            leading: const Icon(Icons.restart_alt),
            title: Text(context.tr('debug.reset')),
            subtitle: Text(context.tr('debug.reset_body')),
            enabled: !busy,
            onTap: () {
              Navigator.of(context).pop();
              unawaited(controller.resetFixtures());
            },
          ),
        ],
      ),
    );
  }
}
