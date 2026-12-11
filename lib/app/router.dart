import 'package:go_router/go_router.dart';

import '../features/notices/presentation/notice_board_screen.dart';

/// Single-screen app: one route, no extra navigation.
GoRouter createAppRouter() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const NoticeBoardScreen()),
  ],
);
