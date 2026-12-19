import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/advance_provider.dart';
import 'providers/attendance_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/leave_provider.dart';
import 'providers/payroll_provider.dart';
import 'providers/site_provider.dart';
import 'providers/worker_provider.dart';
import 'services/advance_service.dart';
import 'services/attendance_service.dart';
import 'services/auth_service.dart';
import 'services/leave_service.dart';
import 'services/local_demo_store.dart';
import 'services/notification_service.dart';
import 'services/payroll_service.dart';
import 'services/secure_token_storage.dart';
import 'services/site_service.dart';
import 'services/worker_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BuildTrackApp());
}

class BuildTrackApp extends StatefulWidget {
  const BuildTrackApp({super.key});

  @override
  State<BuildTrackApp> createState() => _BuildTrackAppState();
}

class _BuildTrackAppState extends State<BuildTrackApp> {
  late final LocalDemoStore _store;
  late final NotificationService _notificationService;

  late final AuthProvider _authProvider;
  late final WorkerProvider _workerProvider;
  late final AttendanceProvider _attendanceProvider;
  late final AdvanceProvider _advanceProvider;
  late final SiteProvider _siteProvider;
  late final PayrollProvider _payrollProvider;
  late final LeaveProvider _leaveProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _store = LocalDemoStore();
    _notificationService = NotificationService();

    final tokenStorage = SecureTokenStorage();
    final authService = LocalAuthService(_store, tokenStorage);
    final workerService = LocalWorkerService(_store);
    final siteService = LocalSiteService(_store);
    final attendanceService = LocalAttendanceService(_store);
    final advanceService = LocalAdvanceService(_store);
    final payrollService = LocalPayrollService(_store, advanceService);
    final leaveService = LocalLeaveService(_store);

    _authProvider = AuthProvider(authService);
    _workerProvider = WorkerProvider(workerService);
    _attendanceProvider = AttendanceProvider(attendanceService);
    _advanceProvider = AdvanceProvider(advanceService);
    _siteProvider = SiteProvider(
      siteService,
      onCrossModuleChange: () => _workerProvider.refresh(),
    );
    _payrollProvider = PayrollProvider(
      payrollService,
      onLedgerChanged: () => _advanceProvider.refresh(),
    );
    _leaveProvider = LeaveProvider(
      leaveService,
      onAttendanceChanged: () => _attendanceProvider.refresh(),
    );

    _router = AppRouter.createRouter(_authProvider);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<NotificationService>.value(value: _notificationService),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<WorkerProvider>.value(value: _workerProvider),
        ChangeNotifierProvider<SiteProvider>.value(value: _siteProvider),
        ChangeNotifierProvider<AttendanceProvider>.value(
          value: _attendanceProvider,
        ),
        ChangeNotifierProvider<AdvanceProvider>.value(value: _advanceProvider),
        ChangeNotifierProvider<PayrollProvider>.value(value: _payrollProvider),
        ChangeNotifierProvider<LeaveProvider>.value(value: _leaveProvider),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}
