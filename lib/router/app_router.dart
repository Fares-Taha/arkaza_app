import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../models/user_model.dart';
import '../core/constants/app_constants.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/home/home_screen.dart';
import '../features/property/property_details_screen.dart';
import '../features/property/add_property_screen.dart';
import '../features/customers/customers_screen.dart';
import '../features/customers/customer_details_screen.dart';
import '../features/customers/add_customer_screen.dart';
import '../features/attendance/attendance_screen.dart';
import '../features/settings/company_location_screen.dart';
import '../features/reports/daily_report_screen.dart';
import '../features/reports/reports_list_screen.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/leaves/leave_request_screen.dart';
import '../features/leaves/leave_management_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/dashboard/ceo_dashboard_screen.dart';
import '../features/schedules/schedule_visit_screen.dart';
import '../features/schedules/schedule_meeting_screen.dart';
import '../features/schedules/schedules_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter(AuthState authState) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final isLogin = state.matchedLocation == '/login';
      final isRegister = state.matchedLocation == '/register';

      if (authState.status == AuthStatus.initial ||
          authState.status == AuthStatus.loading) {
        if (!isLogin && !isRegister) return '/login';
        return null;
      }

      if (authState.status == AuthStatus.authenticated) {
        if (isLogin || isRegister) {
          final user = authState.user;
          if (user?.isCEO == true) return '/dashboard';
          return '/home';
        }
        return null;
      }

      if (authState.status == AuthStatus.unauthenticated ||
          authState.status == AuthStatus.error) {
        if (!isLogin && !isRegister) return '/login';
        return null;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          final user = authState.user;
          return HomeScreen(user: user, child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PropertyListPage(),
            ),
          ),
          GoRoute(
            path: '/customers',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CustomersPage(),
            ),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReportsTabPage(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProfilePage(),
            ),
          ),
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CeoDashboardPage(),
            ),
          ),
        ],
      ),
      // Top-level routes (outside shell)
      GoRoute(
        path: '/property/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final propertyId = state.pathParameters['id']!;
          return PropertyDetailsScreen(propertyId: propertyId);
        },
      ),
      GoRoute(
        path: '/add-property',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final propertyId = state.uri.queryParameters['id'];
          return AddPropertyScreen(propertyId: propertyId);
        },
      ),
      GoRoute(
        path: '/customer/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.pathParameters['id']!;
          return CustomerDetailsScreen(customerId: customerId);
        },
      ),
      GoRoute(
        path: '/add-customer',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final customerId = state.uri.queryParameters['id'];
          return AddCustomerScreen(customerId: customerId);
        },
      ),
      GoRoute(
        path: '/attendance',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: '/company-location',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CompanyLocationScreen(),
      ),
      GoRoute(
        path: '/daily-report',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final reportId = state.uri.queryParameters['reportId'];
          return DailyReportScreen(reportId: reportId);
        },
      ),
      GoRoute(
        path: '/analytics',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AnalyticsScreen(),
      ),
      GoRoute(
        path: '/leave-request',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LeaveRequestScreen(),
      ),
      GoRoute(
        path: '/leave-management',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LeaveManagementScreen(),
      ),
      GoRoute(
        path: '/schedule-visit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final propertyId = state.uri.queryParameters['propertyId'];
          return ScheduleVisitScreen(propertyId: propertyId);
        },
      ),
      GoRoute(
        path: '/schedule-meeting',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final propertyId = state.uri.queryParameters['propertyId'];
          return ScheduleMeetingScreen(propertyId: propertyId);
        },
      ),
      GoRoute(
        path: '/schedules',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SchedulesScreen(),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
    ],
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);
  return createRouter(authState);
});
