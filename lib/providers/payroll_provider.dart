import 'package:flutter/foundation.dart';
import '../models/payroll_model.dart';
import '../services/payroll_service.dart';

class PayrollProvider extends ChangeNotifier {
  final PayrollService _service;
  final VoidCallback? onLedgerChanged;

  PayrollProvider(this._service, {this.onLedgerChanged});

  List<PayrollModel> get allPayrolls => _service.getAllPayrolls();

  List<PayrollModel> getPayrollsForWorker(String workerId) =>
      _service.getPayrollsForWorker(workerId);

  PayrollModel? getById(String id) => _service.getPayrollById(id);

  double get totalMonthlyWageExpense {
    if (allPayrolls.isEmpty) return 0;
    // Sum latest payroll month's gross earned wages across all workers
    final latest = allPayrolls.first;
    final matching = allPayrolls.where(
      (p) => p.year == latest.year && p.month == latest.month,
    );
    return matching.fold<double>(0, (sum, p) => sum + p.earnedWages);
  }

  double get totalSalaryPaid =>
      allPayrolls.fold<double>(0, (sum, p) => sum + p.amountPaid);

  double get totalRemainingPayable =>
      allPayrolls.fold<double>(0, (sum, p) => sum + p.remainingPayable);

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
    final p = _service.generatePayroll(
      workerId: workerId,
      year: year,
      month: month,
      periodType: periodType,
      customStart: customStart,
      customEnd: customEnd,
      otherEarnings: otherEarnings,
      otherDeductions: otherDeductions,
      customAdvanceDeduction: customAdvanceDeduction,
      previousOutstandingApplied: previousOutstandingApplied,
      remarks: remarks,
    );
    notifyListeners();
    return p;
  }

  PayrollModel updateDraft({
    required String payrollId,
    required double otherEarnings,
    required double advancesDeducted,
    required double otherDeductions,
    required double previousOutstandingApplied,
    required double approvedOvertimeAmount,
    String remarks = '',
  }) {
    final p = _service.updateDraftPayroll(
      payrollId: payrollId,
      otherEarnings: otherEarnings,
      advancesDeducted: advancesDeducted,
      otherDeductions: otherDeductions,
      previousOutstandingApplied: previousOutstandingApplied,
      approvedOvertimeAmount: approvedOvertimeAmount,
      remarks: remarks,
    );
    notifyListeners();
    return p;
  }

  PayrollModel markReviewed(String payrollId) {
    final p = _service.markReviewed(payrollId);
    notifyListeners();
    return p;
  }

  PayrollModel finalizePayroll(String payrollId) {
    final p = _service.finalizePayroll(payrollId);
    notifyListeners();
    onLedgerChanged?.call();
    return p;
  }

  PayrollModel addAdjustment({
    required String payrollId,
    required double amount,
    required String description,
    required String reason,
    required String adjustedBy,
  }) {
    final p = _service.addAuthorizedAdjustment(
      payrollId: payrollId,
      amount: amount,
      description: description,
      reason: reason,
      adjustedBy: adjustedBy,
    );
    notifyListeners();
    onLedgerChanged?.call();
    return p;
  }

  PayrollModel recordPayment({
    required String payrollId,
    required double amount,
    required String paymentMethod,
    String referenceNote = '',
  }) {
    final p = _service.recordSalaryPayment(
      payrollId: payrollId,
      amount: amount,
      paymentMethod: paymentMethod,
      referenceNote: referenceNote,
    );
    notifyListeners();
    onLedgerChanged?.call();
    return p;
  }

  void refresh() => notifyListeners();
}
