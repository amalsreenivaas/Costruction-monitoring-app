import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../screens/admin/admin_shell_screen.dart';
import '../../screens/admin/advances/admin_advances_screen.dart';
import '../../screens/admin/attendance/admin_attendance_screen.dart';
import '../../screens/admin/attendance/attendance_audit_screen.dart';
import '../../screens/admin/dashboard/admin_dashboard_screen.dart';
import '../../screens/admin/leaves/admin_leaves_screen.dart';
import '../../screens/admin/more/admin_more_screen.dart';
import '../../screens/admin/payroll/admin_payroll_screen.dart';
import '../../screens/admin/payroll/payroll_detail_screen.dart';
import '../../screens/admin/payroll/payslip_preview_screen.dart';
import '../../screens/admin/reports/reports_screen.dart';
import '../../screens/admin/sites/site_detail_screen.dart';
import '../../screens/admin/sites/site_form_screen.dart';
import '../../screens/admin/sites/site_list_screen.dart';
import '../../screens/admin/wages/wage_management_screen.dart';
import '../../screens/admin/workers/worker_form_screen.dart';
import '../../screens/admin/workers/worker_list_screen.dart';
import '../../screens/admin/workers/worker_profile_screen.dart'
    as admin_worker_profile;
import '../../screens/auth/login_screen.dart';
import '../../screens/worker/advances/worker_advances_screen.dart';
import '../../screens/worker/attendance/worker_attendance_screen.dart';
import '../../screens/worker/dashboard/worker_dashboard_screen.dart';
import '../../screens/worker/leaves/worker_leaves_screen.dart';
import '../../screens/worker/profile/worker_profile_screen.dart'
    as worker_self_profile;
import '../../screens/worker/salary/worker_salary_screen.dart';
import '../../screens/worker/transactions/worker_transactions_screen.dart';
import '../../screens/worker/worker_shell_screen.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/login',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final loggedIn = authProvider.isAuthenticated;
        final location = state.matchedLocation;
        final isLoggingIn = location == '/login';

        if (!loggedIn) {
          return isLoggingIn ? null : '/login';
        }

        if (isLoggingIn) {
          return authProvider.isAdmin
              ? '/admin/dashboard'
              : '/worker/dashboard';
        }

        // Strict Role Separation: Workers cannot access /admin routes
        if (authProvider.isWorker && location.startsWith('/admin')) {
          return '/worker/dashboard';
        }
        // Admins cannot open /worker routes
        if (authProvider.isAdmin && location.startsWith('/worker')) {
          return '/admin/dashboard';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const LoginScreen(),
        ),

        // Shared Payslip PDF Preview route (Admin & Worker)
        GoRoute(
          path: '/payslip/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) => PayslipPreviewScreen(
            payrollId: state.pathParameters['id']!,
          ),
        ),

        // ================= ADMIN SHELL =================
        StatefulShellRoute.indexedStack(
          builder: (_, _, navigationShell) =>
              AdminShellScreen(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/admin/dashboard',
                  builder: (_, _) => const AdminDashboardScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/admin/workers',
                  builder: (_, _) => const WorkerListScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/admin/attendance',
                  builder: (_, _) => const AdminAttendanceScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/admin/advances',
                  builder: (_, _) => const AdminAdvancesScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/admin/payroll',
                  builder: (_, _) => const AdminPayrollScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/admin/more',
                  builder: (_, _) => const AdminMoreScreen(),
                ),
              ],
            ),
          ],
        ),

        // Admin Sub-pages (pushed cleanly over shell)
        GoRoute(
          path: '/admin/workers/add',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const WorkerFormScreen(),
        ),
        GoRoute(
          path: '/admin/workers/edit/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              WorkerFormScreen(workerId: state.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/workers/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              admin_worker_profile.WorkerProfileScreen(
                workerId: state.pathParameters['id']!,
              ),
        ),
        GoRoute(
          path: '/admin/sites',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const SiteListScreen(),
        ),
        GoRoute(
          path: '/admin/sites/add',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const SiteFormScreen(),
        ),
        GoRoute(
          path: '/admin/sites/edit/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              SiteFormScreen(siteId: state.pathParameters['id']),
        ),
        GoRoute(
          path: '/admin/sites/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              SiteDetailScreen(siteId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/attendance/audit',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const AttendanceAuditScreen(),
        ),
        GoRoute(
          path: '/admin/wages',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const WageManagementScreen(),
        ),
        GoRoute(
          path: '/admin/payroll/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              PayrollDetailScreen(payrollId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/admin/leaves',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const AdminLeavesScreen(),
        ),
        GoRoute(
          path: '/admin/reports',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const ReportsScreen(),
        ),

        // ================= WORKER SHELL =================
        StatefulShellRoute.indexedStack(
          builder: (_, _, navigationShell) =>
              WorkerShellScreen(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/worker/dashboard',
                  builder: (_, _) => const WorkerDashboardScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/worker/attendance',
                  builder: (_, _) => const WorkerAttendanceScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/worker/advances',
                  builder: (_, _) => const WorkerAdvancesScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/worker/salary',
                  builder: (_, _) => const WorkerSalaryScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/worker/profile',
                  builder: (_, _) =>
                      const worker_self_profile.WorkerProfileScreen(),
                ),
              ],
            ),
          ],
        ),

        // Worker Sub-pages
        GoRoute(
          path: '/worker/transactions',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const WorkerTransactionsScreen(),
        ),
        GoRoute(
          path: '/worker/leaves',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, _) => const WorkerLeavesScreen(),
        ),
      ],
    );
  }
}
