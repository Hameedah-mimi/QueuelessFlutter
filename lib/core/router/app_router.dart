import 'package:go_router/go_router.dart';
import '../services/app_state.dart';
import '../services/storage_service.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/support/report_screen.dart';
import '../../features/home/shell_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/org_workspace/org_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/organization_profile/org_profile_screen.dart';
import '../../features/booking/booking_flow_screen.dart';
import '../../features/appointments/appointments_screen.dart';
import '../../features/appointments/appointment_detail_screen.dart';
import '../../features/queue/queue_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/org_workspace/org_dashboard_screen.dart';
import '../../features/worker_workspace/worker_dashboard_screen.dart';
import '../../features/messages/messages_screen.dart';
import '../../features/support/support_screen.dart';

GoRouter createRouter(AppState appState, StorageService storage) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: appState,
    redirect: (context, state) {
      if (!appState.ready) return null;

      final loc = state.matchedLocation;
      final isSplash = loc == '/splash';
      final isOnboarding = loc == '/onboarding';
      final isAuth =
          loc == '/login' || loc == '/register' || loc == '/forgot-password';
      if (isSplash) return null;

      final seen = storage.hasSeenOnboarding;
      final authed = appState.isAuthenticated;

      if (!seen && !isOnboarding) return '/onboarding';
      if (seen && isOnboarding) {
        return authed ? '/home' : '/login';
      }
      if (!authed && !isAuth && !isOnboarding) return '/login';
      if (authed && isAuth) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/create-organization',
        builder: (context, state) => const CreateOrganizationScreen(),
      ),
      GoRoute(
        path: '/report',
        builder: (context, state) => ReportScreen(
          initialType: state.uri.queryParameters['type'],
          initialTargetId: state.uri.queryParameters['id'],
          initialTargetName: state.uri.queryParameters['name'],
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => ShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/explore',
            builder: (context, state) => const ExploreScreen(),
          ),
          GoRoute(
            path: '/appointments',
            builder: (context, state) => const AppointmentsScreen(),
          ),
          GoRoute(
            path: '/messages',
            builder: (context, state) => const MessagesScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/org/:id',
        builder: (context, state) =>
            OrgProfileScreen(orgId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/org/:id/book',
        builder: (context, state) => BookingFlowScreen(
          orgId: state.pathParameters['id']!,
          serviceId: state.uri.queryParameters['service'],
        ),
      ),
      GoRoute(
        path: '/appointments/:id',
        builder: (context, state) =>
            AppointmentDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/queue', builder: (context, state) => const QueueScreen()),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/org-dashboard',
        builder: (context, state) => const OrgDashboardScreen(),
      ),
      GoRoute(
        path: '/worker-dashboard',
        builder: (context, state) => const WorkerDashboardScreen(),
      ),
      GoRoute(
        path: '/support',
        builder: (context, state) => const SupportScreen(),
      ),
    ],
  );
}
