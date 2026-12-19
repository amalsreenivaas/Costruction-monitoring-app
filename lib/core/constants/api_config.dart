






































00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000/// Centra00000000000000000000000000000000000000000000000000000lized API configuration reserved for future Python Django REST Framework integration.
///
/// In v1 (frontend demo), [useLocalDemoMode] is true and all services use
/// in-memory local repositories. When connecting to Django + PostgreSQL + JWT,
/// flip [useLocalDemoMode] to false and swap the repository implementations
/// without changing UI widgets or state providers.
class ApiConfig {
  ApiConfig._();

  static const bool useLocalDemoMode = true;

  /// Base URL of the future Django REST Framework backend.
  static const String baseUrl = 'https://api.buildtrack.example.com/api/v1';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  // JWT Auth endpoints
  static const String login = '/auth/token/';
  static const String refreshToken = '/auth/token/refresh/';
  static const String logout = '/auth/logout/';
  static const String me = '/auth/me/';

  // Workforce endpoints
  static const String workers = '/workers/';
  static String workerDetail(String id) => '/workers/$id/';
  static String workerWageHistory(String id) => '/workers/$id/wages/';

  // Construction sites
  static const String sites = '/sites/';
  static String siteDetail(String id) => '/sites/$id/';
  static String siteTransferWorker(String id) => '/sites/$id/transfer/';

  // Attendance
  static const String attendance = '/attendance/';
  static const String attendanceCheckIn = '/attendance/check-in/';
  static const String attendanceCheckOut = '/attendance/check-out/';
  static const String attendanceCorrections = '/attendance/corrections/';

  // Advances & Ledger
  static const String advances = '/advances/';
  static String advanceApprove(String id) => '/advances/$id/approve/';
  static String advanceReject(String id) => '/advances/$id/reject/';
  static String advancePay(String id) => '/advances/$id/record-payment/';
  static const String transactions = '/ledger/transactions/';

  // Payroll
  static const String payroll = '/payroll/';
  static const String payrollGenerate = '/payroll/generate/';
  static String payrollFinalize(String id) => '/payroll/$id/finalize/';
  static String payrollPay(String id) => '/payroll/$id/record-payment/';
  static String payrollAdjust(String id) => '/payroll/$id/adjust/';

  // Leaves & Reports
  static const String leaves = '/leaves/';
  static const String reports = '/reports/';
}
