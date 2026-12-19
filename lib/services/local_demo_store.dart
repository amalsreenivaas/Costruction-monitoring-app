import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/advance_model.dart';
import '../models/attendance_model.dart';
import '../models/leave_model.dart';
import '../models/payroll_model.dart';
import '../models/site_model.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../models/wage_model.dart';
import '../models/worker_model.dart';

/// Shared in-memory store for demo mode so Admin and Worker views
/// always read and mutate the exact same live dataset.
class LocalDemoStore {
  late UserModel adminUser;
  final List<SiteModel> sites = [];
  final List<WorkerModel> workers = [];
  final List<AttendanceModel> attendanceRecords = [];
  final List<AttendanceCorrectionAudit> attendanceAudits = [];
  final List<AttendanceCorrectionRequest> attendanceCorrectionRequests = [];
  final List<AdvanceRequestModel> advanceRequests = [];
  final List<WageHistoryModel> wageHistory = [];
  final List<PayrollModel> payrollRecords = [];
  final List<TransactionModel> transactions = [];
  final List<LeaveRequestModel> leaveRequests = [];

  int _workerSeq = 15;
  int _siteSeq = 3;
  int _attendanceSeq = 500;
  int _auditSeq = 10;
  int _correctionReqSeq = 10;
  int _advanceSeq = 20;
  int _wageSeq = 40;
  int _payrollSeq = 50;
  int _txnSeq = 100;
  int _leaveSeq = 15;

  LocalDemoStore() {
    seed();
  }

  String nextWorkerId() {
    _workerSeq++;
    return 'WRK${_workerSeq.toString().padLeft(4, '0')}';
  }

  String nextSiteId() {
    _siteSeq++;
    return 'SITE${_siteSeq.toString().padLeft(2, '0')}';
  }

  String nextAttendanceId() {
    _attendanceSeq++;
    return 'ATT${_attendanceSeq.toString().padLeft(5, '0')}';
  }

  String nextAuditId() {
    _auditSeq++;
    return 'AUD${_auditSeq.toString().padLeft(4, '0')}';
  }

  String nextCorrectionReqId() {
    _correctionReqSeq++;
    return 'COR${_correctionReqSeq.toString().padLeft(4, '0')}';
  }

  String nextAdvanceId() {
    _advanceSeq++;
    return 'ADV${_advanceSeq.toString().padLeft(4, '0')}';
  }

  String nextWageId() {
    _wageSeq++;
    return 'WAG${_wageSeq.toString().padLeft(4, '0')}';
  }

  String nextPayrollId(int year, int month, String workerId) {
    _payrollSeq++;
    return 'PAY-$year-${month.toString().padLeft(2, '0')}-$workerId-$_payrollSeq';
  }

  String nextTransactionId() {
    _txnSeq++;
    return 'TXN${_txnSeq.toString().padLeft(5, '0')}';
  }

  String nextLeaveId() {
    _leaveSeq++;
    return 'LVE${_leaveSeq.toString().padLeft(4, '0')}';
  }

  SiteModel? findSite(String siteId) {
    for (final s in sites) {
      if (s.id == siteId) return s;
    }
    return null;
  }

  WorkerModel? findWorker(String workerId) {
    for (final w in workers) {
      if (w.id == workerId) return w;
    }
    return null;
  }

  void seed() {
    sites.clear();
    workers.clear();
    attendanceRecords.clear();
    attendanceAudits.clear();
    attendanceCorrectionRequests.clear();
    advanceRequests.clear();
    wageHistory.clear();
    payrollRecords.clear();
    transactions.clear();
    leaveRequests.clear();

    final today = AppFormatters.todayIst();
    final prevMonthDate = DateTime(today.year, today.month - 1, 1);
    final prevMonth = prevMonthDate.month;
    final prevYear = prevMonthDate.year;

    // 1. Admin Account
    adminUser = const UserModel(
      id: 'ADM001',
      username: AppConstants.demoAdminUsername,
      password: AppConstants.demoAdminPassword,
      fullName: 'Vikram Deshmukh',
      role: UserRole.admin,
      mobileNumber: '9820144500',
    );

    // 2. 3 Construction Sites
    sites.addAll([
      SiteModel(
        id: 'SITE01',
        name: 'Skyline Residency Tower A',
        clientName: 'Horizon Developers Pvt. Ltd.',
        address: 'Plot 14, Wakad Road, Pimpri-Chinchwad, Pune',
        startDate: DateTime(today.year, 1, 15),
        expectedCompletionDate: DateTime(today.year + 1, 6, 30),
        status: SiteStatus.ongoing,
        description:
            '18-storey residential RCC tower with plumbing, electrical, and finishing works.',
        gpsCoordinates: '18.5987° N, 73.7610° E',
      ),
      SiteModel(
        id: 'SITE02',
        name: 'Metro Business Park Phase 2',
        clientName: 'Bharat Infra Corporation',
        address: 'Sector 7, Hinjewadi IT Park, Pune',
        startDate: DateTime(today.year, 3, 1),
        expectedCompletionDate: DateTime(today.year + 1, 9, 15),
        status: SiteStatus.ongoing,
        description:
            'Commercial IT campus structural fabrication, welding, masonry, and MEP installations.',
        gpsCoordinates: '18.5912° N, 73.7389° E',
      ),
      SiteModel(
        id: 'SITE03',
        name: 'Greenview Commercial Plaza',
        clientName: 'Pinnacle Realty Group',
        address: 'Baner High Street, Baner, Pune',
        startDate: DateTime(today.year - 1, 9, 10),
        expectedCompletionDate: DateTime(today.year + 1, 3, 20),
        status: SiteStatus.ongoing,
        description:
            'Retail & office plaza interior carpentry, painting, tiling, and electrical fit-out.',
        gpsCoordinates: '18.5590° N, 73.7868° E',
      ),
    ]);

    // 3. 15 Sample Workers (exact professions & wages from requirements)
    final workerSpecs = [
      ('WRK0001', 'Rajesh Kumar', 'Plumber', 800.0, 'SITE01', 'worker', '9823011001', 'Shivaji Nagar, Pune', 18),
      ('WRK0002', 'Suresh Patil', 'Mason', 900.0, 'SITE01', 'suresh', '9823011002', 'Chinchwad, Pune', 22),
      ('WRK0003', 'Anil Sharma', 'Electrician', 1000.0, 'SITE01', 'anil', '9823011003', 'Aundh, Pune', 15),
      ('WRK0004', 'Manoj Verma', 'Carpenter', 850.0, 'SITE03', 'manoj', '9823011004', 'Baner Gaon, Pune', 14),
      ('WRK0005', 'Ramesh Yadav', 'Helper', 600.0, 'SITE01', 'ramesh', '9823011005', 'Wakad, Pune', 10),
      ('WRK0006', 'Kumar Nair', 'Painter', 750.0, 'SITE03', 'kumar', '9823011006', 'Pashan, Pune', 12),
      ('WRK0007', 'Vijay Singh', 'Welder', 950.0, 'SITE02', 'vijay', '9823011007', 'Hinjewadi, Pune', 20),
      ('WRK0008', 'Arun Joshi', 'Plumber', 800.0, 'SITE02', 'arun', '9823011008', 'Balewadi, Pune', 9),
      ('WRK0009', 'Deepak Rao', 'Mason', 900.0, 'SITE02', 'deepak', '9823011009', 'Tathawade, Pune', 16),
      ('WRK0010', 'Ravi Gupta', 'Helper', 600.0, 'SITE02', 'ravi', '9823011010', 'Punawale, Pune', 8),
      ('WRK0011', 'Sunil Mehta', 'Electrician', 1000.0, 'SITE02', 'sunil', '9823011011', 'Kothrud, Pune', 24),
      ('WRK0012', 'Ajay Kulkarni', 'Painter', 750.0, 'SITE03', 'ajay', '9823011012', 'Sus Road, Pune', 11),
      ('WRK0013', 'Prakash Tiwari', 'Carpenter', 850.0, 'SITE03', 'prakash', '9823011013', 'Bavdhan, Pune', 13),
      ('WRK0014', 'Mohan Das', 'Helper', 600.0, 'SITE03', 'mohan', '9823011014', 'Pimple Saudagar, Pune', 7),
      ('WRK0015', 'Dinesh Chauhan', 'Welder', 950.0, 'SITE01', 'dinesh', '9823011015', 'Ravet, Pune', 19),
    ];

    for (var i = 0; i < workerSpecs.length; i++) {
      final s = workerSpecs[i];
      final dailyWage = s.$4;
      final joining = DateTime(today.year, today.month - s.$9, 5);
      final w = WorkerModel(
        id: s.$1,
        fullName: s.$2,
        mobileNumber: s.$7,
        alternativeMobileNumber: '9765022${(100 + i).toString()}',
        gender: 'Male',
        address: s.$8,
        profession: s.$3,
        joiningDate: joining,
        dailyWage: dailyWage,
        monthlySalary: dailyWage * 26,
        hourlyWage: (dailyWage / 8).roundToDouble(),
        overtimeRate: ((dailyWage / 8) * 1.5).roundToDouble(),
        halfDayRate: (dailyWage / 2).roundToDouble(),
        assignedSiteId: s.$5,
        emergencyContact: '9890033${(200 + i).toString()}',
        status: WorkerStatus.active,
        username: s.$6,
        password: AppConstants.demoWorkerPassword,
      );
      workers.add(w);

      // Initial wage history + revision for senior workers
      wageHistory.add(
        WageHistoryModel(
          id: 'WAG${(i * 2 + 1).toString().padLeft(4, '0')}',
          workerId: w.id,
          workerName: w.fullName,
          wageType: WageType.daily,
          dailyWage: dailyWage - 50,
          monthlySalary: (dailyWage - 50) * 26,
          hourlyWage: ((dailyWage - 50) / 8).roundToDouble(),
          overtimeRate: (((dailyWage - 50) / 8) * 1.5).roundToDouble(),
          halfDayRate: ((dailyWage - 50) / 2).roundToDouble(),
          effectiveDate: joining,
          changedBy: adminUser.fullName,
          reason: 'Initial joining wage',
        ),
      );
      wageHistory.add(
        WageHistoryModel(
          id: 'WAG${(i * 2 + 2).toString().padLeft(4, '0')}',
          workerId: w.id,
          workerName: w.fullName,
          wageType: WageType.daily,
          dailyWage: dailyWage,
          monthlySalary: dailyWage * 26,
          hourlyWage: w.hourlyWage,
          overtimeRate: w.overtimeRate,
          halfDayRate: w.halfDayRate,
          effectiveDate: DateTime(today.year, today.month - 2, 1),
          changedBy: adminUser.fullName,
          reason: 'Annual skill & market wage revision',
        ),
      );
    }

    // 4. Attendance records for current month up to today, plus last 25 working days of previous month
    int attCounter = 1;
    final startOfMonth = DateTime(today.year, today.month, 1);
    final daysInMonthSoFar = today.difference(startOfMonth).inDays + 1;

    for (var dayOffset = 0; dayOffset < daysInMonthSoFar; dayOffset++) {
      final date = startOfMonth.add(Duration(days: dayOffset));
      final isToday = AppFormatters.isSameDay(date, today);
      final isSunday = date.weekday == DateTime.sunday;

      for (var wi = 0; wi < workers.length; wi++) {
        final w = workers[wi];
        final site = findSite(w.assignedSiteId)!;

        // Leave WRK0001 (Rajesh - demo worker login) NOT checked in yet today so user can test Check-In/Check-Out live!
        if (isToday && w.id == 'WRK0001') {
          continue;
        }

        if (isSunday && !isToday) {
          attendanceRecords.add(
            AttendanceModel(
              id: 'ATT${(attCounter++).toString().padLeft(5, '0')}',
              workerId: w.id,
              workerName: w.fullName,
              date: date,
              siteId: site.id,
              siteName: site.name,
              status: AttendanceStatus.holiday,
              gpsCoordinates: site.gpsCoordinates,
              remarks: 'Weekly off (Sunday)',
            ),
          );
          continue;
        }

        AttendanceStatus status = AttendanceStatus.present;
        double hours = 8.5;
        double overtime = 0;
        DateTime? checkIn = DateTime(date.year, date.month, date.day, 8, 30 + (wi % 25));
        DateTime? checkOut = isToday
            ? null
            : DateTime(date.year, date.month, date.day, 17, 30 + (wi % 20));
        String remarks = 'On-site biometric / GPS verified';

        if (isToday) {
          // Today's distribution across the remaining 14 workers:
          // 11 Present, 1 Half Day (WRK0006), 1 On Leave (WRK0010), 1 Absent (WRK0014)
          if (w.id == 'WRK0010') {
            status = AttendanceStatus.leave;
            hours = 0;
            checkIn = null;
            checkOut = null;
            remarks = 'Approved casual leave';
          } else if (w.id == 'WRK0014') {
            status = AttendanceStatus.absent;
            hours = 0;
            checkIn = null;
            checkOut = null;
            remarks = 'No check-in reported';
          } else if (w.id == 'WRK0006') {
            status = AttendanceStatus.halfDay;
            hours = 4.5;
            checkOut = DateTime(date.year, date.month, date.day, 13, 15);
            remarks = 'Half-day shift completed';
          } else {
            hours = 5.5; // shift currently in progress
            remarks = 'Checked in on site';
          }
        } else {
          final seedHash = (dayOffset * 7 + wi * 3) % 19;
          if (seedHash == 0) {
            status = AttendanceStatus.absent;
            hours = 0;
            checkIn = null;
            checkOut = null;
            remarks = 'Absent';
          } else if (seedHash == 1) {
            status = AttendanceStatus.halfDay;
            hours = 4.5;
            checkOut = DateTime(date.year, date.month, date.day, 13, 15);
            remarks = 'Left after lunch';
          } else if (seedHash == 2 && wi % 3 == 0) {
            status = AttendanceStatus.leave;
            hours = 0;
            checkIn = null;
            checkOut = null;
            remarks = 'Approved leave';
          } else if (seedHash == 3 || seedHash == 8) {
            hours = 10.5;
            overtime = 2.0;
            checkOut = DateTime(date.year, date.month, date.day, 19, 30);
            remarks = '2 hrs approved slab-pouring overtime';
          }
        }

        attendanceRecords.add(
          AttendanceModel(
            id: 'ATT${(attCounter++).toString().padLeft(5, '0')}',
            workerId: w.id,
            workerName: w.fullName,
            date: date,
            checkInTime: checkIn,
            checkOutTime: checkOut,
            siteId: site.id,
            siteName: site.name,
            totalWorkingHours: hours,
            overtimeHours: overtime,
            status: status,
            gpsCoordinates: site.gpsCoordinates,
            remarks: remarks,
          ),
        );
      }
    }

    // Seed 2 attendance correction audits
    attendanceAudits.addAll([
      AttendanceCorrectionAudit(
        id: 'AUD0001',
        attendanceId: 'ATT00012',
        workerId: 'WRK0002',
        workerName: 'Suresh Patil',
        attendanceDate: today.subtract(const Duration(days: 2)),
        previousStatus: AttendanceStatus.absent,
        newStatus: AttendanceStatus.present,
        previousHours: 0,
        newHours: 8.5,
        reason: 'Mobile battery died during morning check-in; verified by site register.',
        correctedBy: adminUser.fullName,
        correctedAt: today.subtract(const Duration(days: 1)),
      ),
      AttendanceCorrectionAudit(
        id: 'AUD0002',
        attendanceId: 'ATT00027',
        workerId: 'WRK0004',
        workerName: 'Manoj Verma',
        attendanceDate: today.subtract(const Duration(days: 4)),
        previousStatus: AttendanceStatus.present,
        newStatus: AttendanceStatus.halfDay,
        previousHours: 8.5,
        newHours: 4.5,
        reason: 'Worker left site at 1:15 PM for personal work.',
        correctedBy: adminUser.fullName,
        correctedAt: today.subtract(const Duration(days: 3)),
      ),
    ]);

    // Seed 1 pending attendance correction request from a worker
    attendanceCorrectionRequests.add(
      AttendanceCorrectionRequest(
        id: 'COR0001',
        workerId: 'WRK0005',
        workerName: 'Ramesh Yadav',
        date: today.subtract(const Duration(days: 3)),
        requestedStatus: AttendanceStatus.present,
        reason: 'Network issue near basement excavation prevented check-in sync.',
        status: 'Pending',
        createdAt: today.subtract(const Duration(days: 2)),
      ),
    );

    // 5. Advance Requests & Ledger Transactions
    // IMPORTANT: Only PAID advances create AdvancePaid ledger entries and impact outstanding balance!
    advanceRequests.addAll([
      // Paid advances
      AdvanceRequestModel(
        id: 'ADV0001',
        workerId: 'WRK0001',
        workerName: 'Rajesh Kumar',
        requestedAmount: 2000,
        approvedAmount: 2000,
        paidAmount: 2000,
        reason: 'Daughter school fee payment',
        remarks: 'To be adjusted in monthly salary',
        requestDate: today.subtract(const Duration(days: 10)),
        decisionDate: today.subtract(const Duration(days: 9)),
        paymentDate: today.subtract(const Duration(days: 9)),
        paymentMethod: 'UPI',
        status: AdvanceStatus.paid,
      ),
      AdvanceRequestModel(
        id: 'ADV0002',
        workerId: 'WRK0002',
        workerName: 'Suresh Patil',
        requestedAmount: 3500,
        approvedAmount: 3000,
        paidAmount: 3000,
        reason: 'Medical checkup for father',
        remarks: 'Partially approved & paid',
        requestDate: today.subtract(const Duration(days: 12)),
        decisionDate: today.subtract(const Duration(days: 11)),
        paymentDate: today.subtract(const Duration(days: 11)),
        paymentMethod: 'Bank Transfer',
        status: AdvanceStatus.paid,
      ),
      AdvanceRequestModel(
        id: 'ADV0003',
        workerId: 'WRK0003',
        workerName: 'Anil Sharma',
        requestedAmount: 2500,
        approvedAmount: 2500,
        paidAmount: 2500,
        reason: 'House rent deposit',
        requestDate: today.subtract(const Duration(days: 8)),
        decisionDate: today.subtract(const Duration(days: 7)),
        paymentDate: today.subtract(const Duration(days: 7)),
        paymentMethod: 'Cash',
        status: AdvanceStatus.paid,
      ),
      AdvanceRequestModel(
        id: 'ADV0004',
        workerId: 'WRK0007',
        workerName: 'Vijay Singh',
        requestedAmount: 4000,
        approvedAmount: 4000,
        paidAmount: 4000,
        reason: 'Family travel to native village',
        requestDate: today.subtract(const Duration(days: 6)),
        decisionDate: today.subtract(const Duration(days: 5)),
        paymentDate: today.subtract(const Duration(days: 5)),
        paymentMethod: 'Bank Transfer',
        status: AdvanceStatus.paid,
      ),
      AdvanceRequestModel(
        id: 'ADV0005',
        workerId: 'WRK0011',
        workerName: 'Sunil Mehta',
        requestedAmount: 1500,
        approvedAmount: 1500,
        paidAmount: 1500,
        reason: 'Motorcycle repair for site commute',
        requestDate: today.subtract(const Duration(days: 5)),
        decisionDate: today.subtract(const Duration(days: 4)),
        paymentDate: today.subtract(const Duration(days: 4)),
        paymentMethod: 'UPI',
        status: AdvanceStatus.paid,
      ),

      // Approved but NOT YET PAID (must NOT increase balance yet!)
      AdvanceRequestModel(
        id: 'ADV0006',
        workerId: 'WRK0004',
        workerName: 'Manoj Verma',
        requestedAmount: 2000,
        approvedAmount: 1500,
        paidAmount: 0,
        reason: 'Festival household shopping',
        remarks: 'Partially approved; awaiting disbursement',
        requestDate: today.subtract(const Duration(days: 3)),
        decisionDate: today.subtract(const Duration(days: 2)),
        status: AdvanceStatus.partiallyApproved,
      ),
      AdvanceRequestModel(
        id: 'ADV0007',
        workerId: 'WRK0009',
        workerName: 'Deepak Rao',
        requestedAmount: 1800,
        approvedAmount: 1800,
        paidAmount: 0,
        reason: 'Electricity bill & groceries',
        requestDate: today.subtract(const Duration(days: 2)),
        decisionDate: today.subtract(const Duration(days: 1)),
        status: AdvanceStatus.approved,
      ),

      // Pending requests
      AdvanceRequestModel(
        id: 'ADV0008',
        workerId: 'WRK0001',
        workerName: 'Rajesh Kumar',
        requestedAmount: 1000,
        reason: 'Plumbing tools replacement & home expense',
        remarks: 'Urgent by weekend',
        requestDate: today.subtract(const Duration(days: 1)),
        status: AdvanceStatus.pending,
      ),
      AdvanceRequestModel(
        id: 'ADV0009',
        workerId: 'WRK0005',
        workerName: 'Ramesh Yadav',
        requestedAmount: 1200,
        reason: 'Medicine expenses for family',
        requestDate: today,
        status: AdvanceStatus.pending,
      ),
      AdvanceRequestModel(
        id: 'ADV0010',
        workerId: 'WRK0013',
        workerName: 'Prakash Tiwari',
        requestedAmount: 2500,
        reason: 'Children tuition fees',
        requestDate: today,
        status: AdvanceStatus.pending,
      ),

      // Rejected request (must NOT impact balance)
      AdvanceRequestModel(
        id: 'ADV0011',
        workerId: 'WRK0014',
        workerName: 'Mohan Das',
        requestedAmount: 5000,
        reason: 'Personal loan request',
        requestDate: today.subtract(const Duration(days: 4)),
        decisionDate: today.subtract(const Duration(days: 3)),
        rejectionReason: 'Exceeds eligible advance cap for current worked days.',
        status: AdvanceStatus.rejected,
      ),
    ]);

    // Matching transactions for PAID advances
    int txnCounter = 1;
    for (final adv in advanceRequests.where((a) => a.status == AdvanceStatus.paid)) {
      transactions.add(
        TransactionModel(
          id: 'TXN${(txnCounter++).toString().padLeft(5, '0')}',
          workerId: adv.workerId,
          workerName: adv.workerName,
          type: TransactionType.advancePaid,
          amount: adv.paidAmount,
          date: adv.paymentDate ?? adv.requestDate,
          description: 'Advance paid (${adv.id}): ${adv.reason}',
          paymentMethod: adv.paymentMethod ?? 'Cash',
          referenceId: adv.id,
          isIncomingToWorker: true,
        ),
      );
    }

    // Add one advance repayment for WRK0002 so ledger showcases repayment flow
    transactions.add(
      TransactionModel(
        id: 'TXN${(txnCounter++).toString().padLeft(5, '0')}',
        workerId: 'WRK0002',
        workerName: 'Suresh Patil',
        type: TransactionType.advanceRepayment,
        amount: 500,
        date: today.subtract(const Duration(days: 5)),
        description: 'Partial cash repayment towards advance ADV0002',
        paymentMethod: 'Cash',
        referenceId: 'ADV0002',
        isIncomingToWorker: false,
      ),
    );

    // 6. Payroll records for Previous Month (Paid / Partially Paid) so history & charts are populated
    final prevMonthStart = DateTime(prevYear, prevMonth, 1);
    final prevMonthEnd = DateTime(prevYear, prevMonth + 1, 0);

    for (var wi = 0; wi < workers.length; wi++) {
      final w = workers[wi];
      final site = findSite(w.assignedSiteId)!;
      final fullDays = 22 + (wi % 4);
      final halfDays = wi % 3 == 0 ? 1 : 0;
      final absentDays = 26 - fullDays - halfDays;
      final otHours = (wi % 4) * 2.0;
      final otAmount = otHours * w.overtimeRate;
      final prevAdvDed = wi < 5 ? 1000.0 : (wi < 10 ? 500.0 : 0.0);
      final otherDed = wi % 5 == 0 ? 200.0 : 0.0;
      final isPartial = wi == 6 || wi == 11;

      final earned = (fullDays * w.dailyWage) + (halfDays * w.halfDayRate) + otAmount;
      final net = earned - prevAdvDed - otherDed;
      final paidAmt = isPartial ? (net * 0.6).roundToDouble() : net;
      final payDate = DateTime(today.year, today.month, 3);
      final payId = 'PAY-$prevYear-${prevMonth.toString().padLeft(2, '0')}-${w.id}';

      payrollRecords.add(
        PayrollModel(
          id: payId,
          workerId: w.id,
          workerName: w.fullName,
          profession: w.profession,
          siteName: site.name,
          periodType: PayrollPeriodType.monthly,
          periodStart: prevMonthStart,
          periodEnd: prevMonthEnd,
          month: prevMonth,
          year: prevYear,
          fullDays: fullDays,
          halfDays: halfDays,
          absentDays: absentDays,
          leaveDays: 1,
          dailyWage: w.dailyWage,
          halfDayRate: w.halfDayRate,
          overtimeHours: otHours,
          overtimeRate: w.overtimeRate,
          approvedOvertimeAmount: otAmount,
          otherEarnings: 0,
          advancesDeducted: prevAdvDed,
          otherDeductions: otherDed,
          previousOutstandingApplied: 0,
          status: isPartial ? PayrollStatus.partiallyPaid : PayrollStatus.paid,
          amountPaid: paidAmt,
          createdAt: prevMonthEnd,
          finalizedAt: DateTime(today.year, today.month, 2),
          payments: [
            PayrollPaymentRecord(
              id: 'PP-${w.id}-1',
              amount: paidAmt,
              paymentMethod: wi % 2 == 0 ? 'Bank Transfer' : 'Cash',
              paymentDate: payDate,
              referenceNote:
                  '${AppFormatters.monthYear(prevYear, prevMonth)} salary disbursement',
            ),
          ],
          remarks: 'Verified against site muster roll.',
        ),
      );

      // Salary payment ledger entry
      transactions.add(
        TransactionModel(
          id: 'TXN${(txnCounter++).toString().padLeft(5, '0')}',
          workerId: w.id,
          workerName: w.fullName,
          type: TransactionType.salaryPayment,
          amount: paidAmt,
          date: payDate,
          description:
              'Salary paid for ${AppFormatters.monthYear(prevYear, prevMonth)} ($payId)',
          paymentMethod: wi % 2 == 0 ? 'Bank Transfer' : 'Cash',
          referenceId: payId,
          isIncomingToWorker: true,
        ),
      );
    }

    // 7. Sample Leave Requests
    leaveRequests.addAll([
      LeaveRequestModel(
        id: 'LVE0001',
        workerId: 'WRK0010',
        workerName: 'Ravi Gupta',
        leaveType: 'Casual Leave',
        fromDate: today,
        toDate: today.add(const Duration(days: 1)),
        reason: 'Family function at hometown',
        status: LeaveStatus.approved,
        appliedDate: today.subtract(const Duration(days: 3)),
        decisionReason: 'Approved by contractor',
        decisionDate: today.subtract(const Duration(days: 2)),
      ),
      LeaveRequestModel(
        id: 'LVE0002',
        workerId: 'WRK0001',
        workerName: 'Rajesh Kumar',
        leaveType: 'Sick Leave',
        fromDate: today.subtract(const Duration(days: 7)),
        toDate: today.subtract(const Duration(days: 7)),
        reason: 'Mild fever and doctor visit',
        status: LeaveStatus.approved,
        appliedDate: today.subtract(const Duration(days: 8)),
        decisionReason: 'Get well soon',
        decisionDate: today.subtract(const Duration(days: 7)),
      ),
      LeaveRequestModel(
        id: 'LVE0003',
        workerId: 'WRK0008',
        workerName: 'Arun Joshi',
        leaveType: 'Emergency Leave',
        fromDate: today.add(const Duration(days: 2)),
        toDate: today.add(const Duration(days: 3)),
        reason: 'Urgent bank and land registration work',
        status: LeaveStatus.pending,
        appliedDate: today,
      ),
      LeaveRequestModel(
        id: 'LVE0004',
        workerId: 'WRK0012',
        workerName: 'Ajay Kulkarni',
        leaveType: 'Casual Leave',
        fromDate: today.add(const Duration(days: 4)),
        toDate: today.add(const Duration(days: 5)),
        reason: 'Sister engagement ceremony',
        status: LeaveStatus.pending,
        appliedDate: today.subtract(const Duration(days: 1)),
      ),
      LeaveRequestModel(
        id: 'LVE0005',
        workerId: 'WRK0015',
        workerName: 'Dinesh Chauhan',
        leaveType: 'Festival Leave',
        fromDate: today.subtract(const Duration(days: 5)),
        toDate: today.subtract(const Duration(days: 4)),
        reason: 'Local village fair',
        status: LeaveStatus.rejected,
        appliedDate: today.subtract(const Duration(days: 6)),
        decisionReason: 'Critical structural welding deadline at Skyline Tower A',
        decisionDate: today.subtract(const Duration(days: 5)),
      ),
    ]);

    // Sort transactions newest first
    transactions.sort((a, b) => b.date.compareTo(a.date));
  }
}
