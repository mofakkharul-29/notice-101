import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import 'preferences/theme_mode_controller.dart';
import 'router.dart';

class NoticeApp extends ConsumerStatefulWidget {
  const NoticeApp({super.key});

  @override
  ConsumerState<NoticeApp> createState() => _NoticeAppState();
}

class _NoticeAppState extends ConsumerState<NoticeApp> {
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeControllerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.tr('app.title'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      // easy_localization's `context.localizationDelegates` bundles the
      // deprecated flutter/material localizations, which material_ui widgets
      // cannot read. Use its translation delegate plus material_ui's own
      // Material/Cupertino/Widgets delegates (all support bn).
      localizationsDelegates: [
        EasyLocalization.of(context)!.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      routerConfig: _router,
    );
  }
}
