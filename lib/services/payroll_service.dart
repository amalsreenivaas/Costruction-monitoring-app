import '../core/utils/formatters.dart';
import '../models/attendance_model.dart';
import '../models/payroll_model.dart';
import '../models/transaction_model.dart';
import 'advance_service.dart';
import 'local_demo_store.dart';

abstract class PayrollService {
  List<PayrollModel> getAllPayrolls();
  List<PayrollModel> getPayrollsForWorker(String workerId);
  PayrollModel? getPayrollById(String id);
  PayrollModel generatePayroll({
    required String workerId,
    required int year,
    required int month,
    required PayrollPeriodType periodType,
    DateTime? customStart,
    DateTime? customEnd,
    double otherEarnings = 0,
    double otherDeductions = 0,
    double? customAdvanceDeduction,
    double previousOutstandingApplied = 0,
    String remarks = '',
  });
  PayrollModel updateDraftPayroll({
    required String payrollId,
    required double otherEarnings,
    required double advancesDeducted,
    required double otherDeductions,
    required double previousOutstandingApplied,
    required double approvedOvertimeAmount,
    String remarks = '',
  });
  PayrollModel markReviewed(String payrollId);
  PayrollModel finalizePayroll(String payrollId);
  PayrollModel addAuthorizedAdjustment({
    required String payrollId,
    required double amount,
    required String description,
    required String reason,
    required String adjustedBy,
  });
  PayrollModel recordSalaryPayment({
    required String payrollId,
    required double amount,
    required String paymentMethod,
    String referenceNote = '',
  });
}

class LocalPayrollService implements PayrollService {
  final LocalDemoStore _store;
  final AdvanceService _advanceService;

  LocalPayrollService(this._store, this._advanceService);

  @override
  List<PayrollModel> getAllPayrolls() {
    final list = List<PayrollModel>.from(_store.payrollRecords);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  List<PayrollModel> getPayrollsForWorker(String workerId) {
    final list = _store.payrollRecords
        .where((p) => p.workerId == workerId)
        .toList();
    list.sort((a, b) => b.periodEnd.compareTo(a.periodEnd));
    return list;
  }

  @override
  PayrollModel? getPayrollById(String id) {
    for (final p in _store.payrollRecords) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  PayrollModel generatePayroll({
    required String workerId,
    required int year,
    required int month,
    required PayrollPeriodType periodType,
    DateTime? customStart,
    DateTime? customEnd,
    double otherEarnings = 0,
    double otherDeductions = 0,
    double? customAdvanceDeduction,
    double previousOutstandingApplied = 0,
    String remarks = '',
  }) {
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');
    final site = _store.findSite(worker.assignedSiteId);

    final periodStart = customStart ??
        (periodType == PayrollPeriodType.monthly
            ? DateTime(year, month, 1)
            : AppFormatters.todayIst().subtract(const Duration(days: 6)));
    final periodEnd = customEnd ??
        (periodType == PayrollPeriodType.monthly
            ? DateTime(year, month + 1, 0)
            : AppFormatters.todayIst());

    // Prevent duplicate monthly payroll for same worker/period
    if (periodType == PayrollPeriodType.monthly) {
      final exists = _store.payrollRecords.any(
        (p) =>
            p.workerId == workerId &&
            p.periodType == PayrollPeriodType.monthly &&
            p.year == year &&
            p.month == month,
      );
      if (exists) {
        throw Exception(
          'Monthly payroll for ${worker.fullName} (${AppFormatters.monthYear(year, month)}) already exists.',
        );
      }
    }

    // Aggregate attendance within period
    final periodAttendance = _store.attendanceRecords.where((r) {
      if (r.workerId != workerId) return false;
      final d = DateTime(r.date.year, r.date.month, r.date.day);
      return !d.isBefore(periodStart) && !d.isAfter(periodEnd);
    }).toList();

    int fullDays = 0;
    int halfDays = 0;
    int absentDays = 0;
    int leaveDays = 0;
    double otHours = 0;

    for (final a in periodAttendance) {
      switch (a.status) {
        case AttendanceStatus.present:
          fullDays++;
          otHours += a.overtimeHours;
        case AttendanceStatus.halfDay:
          halfDays++;
        case AttendanceStatus.absent:
          absentDays++;
        case AttendanceStatus.leave:
          leaveDays++;
        case AttendanceStatus.holiday:
        case AttendanceStatus.pendingVerification:
          break;
      }
    }

    final approvedOtAmount =
        double.parse((otHours * worker.overtimeRate).toStringAsFixed(2));
    final earned = (fullDays * worker.dailyWage) +
        (halfDays * worker.halfDayRate) +
        approvedOtAmount;

    // Only deduct from ACTUAL outstanding paid advances (never double-deduct!)
    final outstandingAdv =
        _advanceService.getOutstandingAdvanceBalance(workerId);
    final maxDeductible = earned + otherEarnings - otherDeductions;
    final requestedAdvDed = customAdvanceDeduction ?? outstandingAdv;
    final clampedAdvDed = requestedAdvDed
        .clamp(0.0, outstandingAdv)
        .clamp(0.0, maxDeductible < 0 ? 0.0 : maxDeductible);

    final payroll = PayrollModel(
      id: _store.nextPayrollId(year, month, workerId),
      workerId: worker.id,
      workerName: worker.fullName,
      profession: worker.profession,
      siteName: site?.name ?? 'Assigned Site',
      periodType: periodType,
      periodStart: periodStart,
      periodEnd: periodEnd,
      month: month,
      year: year,
      fullDays: fullDays,
      halfDays: halfDays,
      absentDays: absentDays,
      leaveDays: leaveDays,
      dailyWage: worker.dailyWage,
      halfDayRate: worker.halfDayRate,
      overtimeHours: otHours,
      overtimeRate: worker.overtimeRate,
      approvedOvertimeAmount: approvedOtAmount,
      otherEarnings: otherEarnings,
      advancesDeducted: clampedAdvDed,
      otherDeductions: otherDeductions,
      previousOutstandingApplied: previousOutstandingApplied,
      status: PayrollStatus.draft,
      createdAt: AppFormatters.nowIst(),
      remarks: remarks.isEmpty ? 'Generated from attendance muster roll' : remarks,
    );

    _store.payrollRecords.insert(0, payroll);
    return payroll;
  }

  @override
  PayrollModel updateDraftPayroll({
    required String payrollId,
    required double otherEarnings,
    required double advancesDeducted,
    required double otherDeductions,
    required double previousOutstandingApplied,
    required double approvedOvertimeAmount,
    String remarks = '',
  }) {
    final idx = _store.payrollRecords.indexWhere((p) => p.id == payrollId);
    if (idx == -1) throw Exception('Payroll record not found');
    final current = _store.payrollRecords[idx];
    if (current.isLocked) {
      throw Exception(
        'Finalized payroll cannot be silently edited. Use an authorized adjustment instead.',
      );
    }

    final outstanding =
        _advanceService.getOutstandingAdvanceBalance(current.workerId);
    if (advancesDeducted > outstanding + 0.01) {
      throw Exception(
        'Advance deduction cannot exceed worker\'s unpaid advance balance (${AppFormatters.currency(outstanding)}).',
      );
    }

    final updated = current.copyWith(
      otherEarnings: otherEarnings,
      advancesDeducted: advancesDeducted,
      otherDeductions: otherDeductions,
      previousOutstandingApplied: previousOutstandingApplied,
      approvedOvertimeAmount: approvedOvertimeAmount,
      remarks: remarks.isNotEmpty ? remarks : current.remarks,
    );
    _store.payrollRecords[idx] = updated;
    return updated;
  }

  @override
  PayrollModel markReviewed(String payrollId) {
    final idx = _store.payrollRecords.indexWhere((p) => p.id == payrollId);
    if (idx == -1) throw Exception('Payroll record not found');
    final current = _store.payrollRecords[idx];
    if (current.status != PayrollStatus.draft) {
      throw Exception('Only Draft payrolls can be marked Reviewed.');
    }
    final updated = current.copyWith(status: PayrollStatus.reviewed);
    _store.payrollRecords[idx] = updated;
    return updated;
  }

  /// Locks payroll and settles deducted advances in the ledger so they are NEVER deducted twice!
  @override
  PayrollModel finalizePayroll(String payrollId) {
    final idx = _store.payrollRecords.indexWhere((p) => p.id == payrollId);
    if (idx == -1) throw Exception('Payroll record not found');
    final current = _store.payrollRecords[idx];
    if (current.isLocked) {
      throw Exception('Payroll is already finalized.');
    }

    final now = AppFormatters.nowIst();

    // Settle advance deductions against worker ledger so they cannot be deducted twice
    final totalAdvSettlement =
        current.advancesDeducted + current.previousOutstandingApplied;
    if (totalAdvSettlement > 0) {
      final currentBalance =
          _advanceService.getOutstandingAdvanceBalance(current.workerId);
      final settleAmount = totalAdvSettlement.clamp(0.0, currentBalance);
      if (settleAmount > 0) {
        _store.transactions.insert(
          0,
          TransactionModel(
            id: _store.nextTransactionId(),
            workerId: current.workerId,
            workerName: current.workerName,
            type: TransactionType.advanceRepayment,
            amount: settleAmount,
            date: now,
            description:
                'Advance recovered in ${AppFormatters.monthYear(current.year, current.month)} payroll (${current.id})',
            paymentMethod: 'Payroll Deduction',
            referenceId: current.id,
            isIncomingToWorker: false,
          ),
        );
      }
    }

    if (current.otherDeductions > 0) {
      _store.transactions.insert(
        0,
        TransactionModel(
          id: _store.nextTransactionId(),
          workerId: current.workerId,
          workerName: current.workerName,
          type: TransactionType.deduction,
          amount: current.otherDeductions,
          date: now,
          description: 'Authorized deduction in payroll ${current.id}',
          paymentMethod: 'Payroll Deduction',
          referenceId: current.id,
          isIncomingToWorker: false,
        ),
      );
    }

    final updated = current.copyWith(
      status: current.netPayable <= 0 ? PayrollStatus.paid : PayrollStatus.finalized,
      finalizedAt: now,
    );
    _store.payrollRecords[idx] = updated;
    return updated;
  }

  @override
  PayrollModel addAuthorizedAdjustment({
    required String payrollId,
    required double amount,
    required String description,
    required String reason,
    required String adjustedBy,
  }) {
    final idx = _store.payrollRecords.indexWhere((p) => p.id == payrollId);
    if (idx == -1) throw Exception('Payroll record not found');
    final current = _store.payrollRecords[idx];
    if (!current.isLocked) {
      throw Exception('Draft payroll can be edited directly before finalizing.');
    }
    if (reason.trim().isEmpty) {
      throw Exception('A mandatory reason is required for post-finalization adjustments.');
    }

    final now = AppFormatters.nowIst();
    final adj = PayrollAdjustment(
      id: 'ADJ-${current.adjustments.length + 1}',
      amount: amount,
      description: description.trim(),
      reason: reason.trim(),
      adjustedBy: adjustedBy,
      adjustedAt: now,
    );

    final nextAdjustments = [...current.adjustments, adj];
    final temp = current.copyWith(adjustments: nextAdjustments);
    final nextStatus = temp.remainingPayable <= 0.01
        ? PayrollStatus.paid
        : (temp.amountPaid > 0
            ? PayrollStatus.partiallyPaid
            : PayrollStatus.finalized);

    final updated = temp.copyWith(status: nextStatus);
    _store.payrollRecords[idx] = updated;

    _store.transactions.insert(
      0,
      TransactionModel(
        id: _store.nextTransactionId(),
        workerId: current.workerId,
        workerName: current.workerName,
        type: TransactionType.adjustment,
        amount: amount.abs(),
        date: now,
        description:
            'Payroll adjustment (${current.id}): $description — Reason: $reason',
        paymentMethod: 'Payroll Adjustment',
        referenceId: current.id,
        isIncomingToWorker: amount >= 0,
      ),
    );
    return updated;
  }

  @override
  PayrollModel recordSalaryPayment({
    required String payrollId,
    required double amount,
    required String paymentMethod,
    String referenceNote = '',
  }) {
    final idx = _store.payrollRecords.indexWhere((p) => p.id == payrollId);
    if (idx == -1) throw Exception('Payroll record not found');
    final current = _store.payrollRecords[idx];

    if (!current.isLocked) {
      throw Exception('Finalize the payroll before recording salary payment.');
    }
    if (amount <= 0 || amount > current.remainingPayable + 0.01) {
      throw Exception(
        'Payment must be between ₹1 and ${AppFormatters.currency(current.remainingPayable)}.',
      );
    }

    final now = AppFormatters.nowIst();
    final paymentRecord = PayrollPaymentRecord(
      id: 'PP-${current.payments.length + 1}',
      amount: amount,
      paymentMethod: paymentMethod,
      paymentDate: now,
      referenceNote: referenceNote.trim().isEmpty
          ? 'Salary payment (${AppFormatters.monthYear(current.year, current.month)})'
          : referenceNote.trim(),
    );

    final newPaid = current.amountPaid + amount;
    final isFullyPaid = newPaid >= current.netPayable - 0.01;

    final updated = current.copyWith(
      amountPaid: newPaid,
      payments: [...current.payments, paymentRecord],
      status: isFullyPaid ? PayrollStatus.paid : PayrollStatus.partiallyPaid,
    );
    _store.payrollRecords[idx] = updated;

    _store.transactions.insert(
      0,
      TransactionModel(
        id: _store.nextTransactionId(),
        workerId: current.workerId,
        workerName: current.workerName,
        type: TransactionType.salaryPayment,
        amount: amount,
        date: now,
        description:
            'Salary paid (${current.id}) via $paymentMethod',
        paymentMethod: paymentMethod,
        referenceId: current.id,
        isIncomingToWorker: true,
      ),
    );

    return updated;
  }
}
