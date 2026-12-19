import 'package:buildtrack/core/utils/formatters.dart';
import 'package:buildtrack/main.dart';
import 'package:buildtrack/models/advance_model.dart';
import 'package:buildtrack/models/attendance_model.dart';
import 'package:buildtrack/models/payroll_model.dart';
import 'package:buildtrack/models/wage_model.dart';
import 'package:buildtrack/services/advance_service.dart';
import 'package:buildtrack/services/attendance_service.dart';
import 'package:buildtrack/services/local_demo_store.dart';
import 'package:buildtrack/services/payroll_service.dart';
import 'package:buildtrack/services/worker_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('BuildTrack Demo Data & Business Logic', () {
    late LocalDemoStore store;
    late LocalWorkerService workerService;
    late LocalAttendanceService attendanceService;
    late LocalAdvanceService advanceService;
    late LocalPayrollService payrollService;

    setUp(() {
      store = LocalDemoStore();
      workerService = LocalWorkerService(store);
      attendanceService = LocalAttendanceService(store);
      advanceService = LocalAdvanceService(store);
      payrollService = LocalPayrollService(store, advanceService);
    });

    test('Seeds 1 Admin, 15 Workers, and 3 Construction Sites', () {
      expect(store.adminUser.username, 'admin');
      expect(workerService.getAllWorkers().length, 15);
      expect(store.sites.length, 3);
      expect(workerService.getWorkerById('WRK0001')?.fullName, 'Rajesh Kumar');
      expect(workerService.getWorkerById('WRK0001')?.dailyWage, 800);
    });

    test('Advance financial rule: approval does not change balance until paid', () {
      final beforeBal = advanceService.getOutstandingAdvanceBalance('WRK0001');

      // 1. Worker requests ₹500
      final req = advanceService.requestAdvance(
        workerId: 'WRK0001',
        amount: 500,
        reason: 'Medical need',
      );
      expect(req.status, AdvanceStatus.pending);
      expect(advanceService.getOutstandingAdvanceBalance('WRK0001'), beforeBal);

      // 2. Admin approves ₹500 -> balance MUST remain unchanged
      final approved = advanceService.approveAdvance(
        requestId: req.id,
        approvedAmount: 500,
      );
      expect(approved.status, AdvanceStatus.approved);
      expect(advanceService.getOutstandingAdvanceBalance('WRK0001'), beforeBal);

      // 3. Admin records actual ₹500 cash payment -> balance increases by ₹500
      final paid = advanceService.recordAdvancePayment(
        requestId: req.id,
        amount: 500,
        paymentMethod: 'Cash',
      );
      expect(paid.status, AdvanceStatus.paid);
      expect(
        advanceService.getOutstandingAdvanceBalance('WRK0001'),
        beforeBal + 500,
      );

      // 4. Rejected request does NOT affect balance
      final req2 = advanceService.requestAdvance(
        workerId: 'WRK0001',
        amount: 1000,
        reason: 'Extra loan',
      );
      advanceService.rejectAdvance(
        requestId: req2.id,
        rejectionReason: 'Limit exceeded',
      );
      expect(
        advanceService.getOutstandingAdvanceBalance('WRK0001'),
        beforeBal + 500,
      );
    });

    test('Attendance check-in, duplicate guard, check-out hours & audit trail', () {
      // Cannot check out without check-in
      expect(() => attendanceService.checkOut('WRK0001'), throwsException);

      // Check-in succeeds
      final checkedIn = attendanceService.checkIn('WRK0001');
      expect(checkedIn.checkInTime, isNotNull);

      // Duplicate check-in prevented
      expect(() => attendanceService.checkIn('WRK0001'), throwsException);

      // Check-out calculates positive working hours
      final checkedOut = attendanceService.checkOut('WRK0001');
      expect(checkedOut.checkOutTime, isNotNull);
      expect(checkedOut.totalWorkingHours, greaterThan(0));

      // Admin correction logs audit entry and rejects empty reason
      expect(
        () => attendanceService.adminMarkOrCorrect(
          workerId: 'WRK0001',
          date: AppFormatters.todayIst(),
          newStatus: AttendanceStatus.halfDay,
          totalWorkingHours: 4.5,
          reason: '',
          adminName: 'Vikram Deshmukh',
        ),
        throwsException,
      );

      final beforeAudits = attendanceService.getAuditHistory().length;
      attendanceService.adminMarkOrCorrect(
        workerId: 'WRK0001',
        date: AppFormatters.todayIst(),
        newStatus: AttendanceStatus.halfDay,
        totalWorkingHours: 4.5,
        reason: 'Left early verified on site register',
        adminName: 'Vikram Deshmukh',
      );
      expect(attendanceService.getAuditHistory().length, beforeAudits + 1);
    });

    test('Wage update applies to new payroll & finalized payroll prevents double advance deduction', () {
      // Update Rajesh's daily wage from ₹800 to ₹950
      workerService.updateWorkerWage(
        workerId: 'WRK0001',
        wageType: WageType.daily,
        dailyWage: 950,
        hourlyWage: 120,
        overtimeRate: 180,
        halfDayRate: 475,
        effectiveDate: AppFormatters.todayIst(),
        changedBy: 'Vikram Deshmukh',
        reason: 'Skill increment',
      );

      final today = AppFormatters.todayIst();
      final outstandingBefore =
          advanceService.getOutstandingAdvanceBalance('WRK0001');
      expect(outstandingBefore, greaterThan(0));

      final draft = payrollService.generatePayroll(
        workerId: 'WRK0001',
        year: today.year,
        month: today.month,
        periodType: PayrollPeriodType.monthly,
      );
      expect(draft.dailyWage, 950);
      expect(draft.advancesDeducted, outstandingBefore);

      // Finalize payroll -> settles advances so they cannot be deducted twice!
      final finalized = payrollService.finalizePayroll(draft.id);
      expect(finalized.status, PayrollStatus.finalized);
      expect(advanceService.getOutstandingAdvanceBalance('WRK0001'), 0);

      // Silent edit on finalized payroll is blocked
      expect(
        () => payrollService.updateDraftPayroll(
          payrollId: finalized.id,
          otherEarnings: 500,
          advancesDeducted: 0,
          otherDeductions: 0,
          previousOutstandingApplied: 0,
          approvedOvertimeAmount: 0,
        ),
        throwsException,
      );

      // Authorized adjustment works
      final adjusted = payrollService.addAuthorizedAdjustment(
        payrollId: finalized.id,
        amount: 200,
        description: 'Site safety bonus',
        reason: 'Zero incident month',
        adjustedBy: 'Vikram Deshmukh',
      );
      expect(adjusted.netPayable, finalized.netPayable + 200);

      // Record full payment -> transitions to Paid
      final paid = payrollService.recordSalaryPayment(
        payrollId: adjusted.id,
        amount: adjusted.remainingPayable,
        paymentMethod: 'Bank Transfer',
      );
      expect(paid.status, PayrollStatus.paid);
      expect(paid.remainingPayable, 0);
    });
  });

  testWidgets('BuildTrack app launches, logs in as Admin & Worker with no layout errors',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BuildTrackApp());
    await tester.pumpAndSettle();

    expect(find.text('BuildTrack'), findsOneWidget);
    expect(find.text('Admin (Contractor)'), findsOneWidget);
    expect(find.text('Worker (Rajesh)'), findsOneWidget);

    // 1-tap Admin Demo login
    await tester.ensureVisible(find.text('Admin (Contractor)'));
    await tester.tap(find.text('Admin (Contractor)'));
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('ADMIN CONTRACTOR'), findsOneWidget);
    expect(find.text('Total Workers'), findsOneWidget);
    expect(find.text('15'), findsWidgets);
  });

  testWidgets('Worker can sign in and perform live Check In on Worker Dashboard',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BuildTrackApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Worker (Rajesh)'));
    await tester.tap(find.text('Worker (Rajesh)'));
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Welcome, Rajesh Kumar'), findsOneWidget);
    final checkInBtn = find.widgetWithText(ElevatedButton, 'Check In');
    expect(checkInBtn, findsOneWidget);

    await tester.ensureVisible(checkInBtn);
    await tester.tap(checkInBtn);
    await tester.pumpAndSettle();

    expect(find.text('Present'), findsWidgets);
  });
}
