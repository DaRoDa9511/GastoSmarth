import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/assistant/presentation/assistant_page.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/auth/presentation/welcome_page.dart';
import '../../features/categories/presentation/categories_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/expenses/application/expenses_controller.dart';
import '../../features/expenses/presentation/expense_detail_page.dart';
import '../../features/expenses/presentation/expense_form_page.dart';
import '../../features/expenses/presentation/expenses_map_page.dart';
import '../../features/expenses/presentation/scanned_page.dart';
import '../../features/expenses/presentation/expenses_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/scan/data/scan_repository.dart';
import '../../features/scan/presentation/scan_page.dart';
import 'app_shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

const _publicRoutes = {'/welcome', '/login', '/register'};

final routerProvider = Provider<GoRouter>((ref) {
  // Avisa al router cada vez que cambia la sesión.
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authControllerProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.matchedLocation;

      if (auth.isLoading && !auth.hasValue) {
        return path == '/splash' ? null : '/splash';
      }
      final loggedIn = auth.value != null;
      final isPublic = _publicRoutes.contains(path);

      if (!loggedIn) return isPublic ? null : '/welcome';
      if (isPublic || path == '/splash') return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomePage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const DashboardPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/expenses',
                builder: (_, _) => const ExpensesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assistant',
                builder: (_, _) => const AssistantPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/scan',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _slideUp(state, const ScanPage()),
      ),
      GoRoute(
        path: '/expense/new',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) => _slideUp(
          state,
          ExpenseFormPage(
            scan: state.extra is ScanResult ? state.extra! as ScanResult : null,
          ),
        ),
      ),
      GoRoute(
        path: '/expense/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            ExpenseDetailPage(expenseId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            parentNavigatorKey: _rootKey,
            pageBuilder: (_, state) => _slideUp(
              state,
              Consumer(
                builder: (context, ref, _) => ExpenseFormPage(
                  initial: ref.read(
                    expenseByIdProvider(state.pathParameters['id']!),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/scanned',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const ScannedPage(),
      ),
      GoRoute(
        path: '/map',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const ExpensesMapPage(),
      ),
      GoRoute(
        path: '/categories',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const CategoriesPage(),
      ),
    ],
  );
});

/// Transición de hoja que sube desde abajo (formularios y escáner).
CustomTransitionPage<void> _slideUp(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      transitionsBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
