enum PayrollPeriodType {
  monthly,
  weekly,
}

extension PayrollPeriodTypeX on PayrollPeriodType {
  String get label =>
      this == PayrollPeriodType.monthly ? 'Monthly' : 'Weekly';
}

enum PayrollStatus {
  draft,
  reviewed,
  finalized,
  partiallyPaid,
  paid,
}

extension PayrollStatusX on PayrollStatus {
  String get label {
    switch (this) {
      case PayrollStatus.draft:
        return 'Draft';
      case PayrollStatus.reviewed:
        return 'Reviewed';
      case PayrollStatus.finalized:
        return 'Finalized';
      case PayrollStatus.partiallyPaid:
        return 'Partially Paid';
      case PayrollStatus.paid:
        return 'Paid';
    }
  }
}

class PayrollAdjustment {
  final String id;
  final double amount; // positive = earning adjustment, negative = deduction adjustment
  final String description;
  final String reason;
  final String adjustedBy;
  final DateTime adjustedAt;

  const PayrollAdjustment({
    required this.id,
    required this.amount,
    required this.description,
    required this.reason,
    required this.adjustedBy,
    required this.adjustedAt,
  });
}

class PayrollPaymentRecord {
  final String id;
  final double amount;
  final String paymentMethod;
  final DateTime paymentDate;
  final String referenceNote;

  const PayrollPaymentRecord({
    required this.id,
    required this.amount,
    required this.paymentMethod,
    required this.paymentDate,
    required this.referenceNote,
  });
}

class PayrollModel {
  final String id;
  final String workerId;
  final String workerName;
  final String profession;
  final String siteName;
  final PayrollPeriodType periodType;
  final DateTime periodStart;
  final DateTime periodEnd;
  final int month;
  final int year;
  final int fullDays;
  final int halfDays;
  final int absentDays;
  final int leaveDays;
  final double dailyWage;
  final double halfDayRate;
  final double overtimeHours;
  final double overtimeRate;
  final double approvedOvertimeAmount;
  final double otherEarnings;
  final double advancesDeducted;
  final double otherDeductions;
  final double previousOutstandingApplied;
  final PayrollStatus status;
  final double amountPaid;
  final DateTime createdAt;
  final DateTime? finalizedAt;
  final List<PayrollPaymentRecord> payments;
  final List<PayrollAdjustment> adjustments;
  final String remarks;

  const PayrollModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.profession,
    required this.siteName,
    required this.periodType,
    required this.periodStart,
    required this.periodEnd,
    required this.month,
    required this.year,
    required this.fullDays,
    required this.halfDays,
    required this.absentDays,
    required this.leaveDays,
    required this.dailyWage,
    required this.halfDayRate,
    required this.overtimeHours,
    required this.overtimeRate,
    required this.approvedOvertimeAmount,
    this.otherEarnings = 0,
    this.advancesDeducted = 0,
    this.otherDeductions = 0,
    this.previousOutstandingApplied = 0,
    required this.status,
    this.amountPaid = 0,
    required this.createdAt,
    this.finalizedAt,
    this.payments = const [],
    this.adjustments = const [],
    this.remarks = '',
  });

  /// Earned Wages = (Full Days × Daily Wage) + (Half Days × Half-Day Rate) + Approved Overtime
  double get earnedWages =>
      (fullDays * dailyWage) + (halfDays * halfDayRate) + approvedOvertimeAmount;

  double get adjustmentNet =>
      adjustments.fold<double>(0, (sum, a) => sum + a.amount);

  double get totalEarnings =>
      earnedWages + otherEarnings + (adjustmentNet > 0 ? adjustmentNet : 0);

  double get totalDeductions =>
      advancesDeducted +
      otherDeductions +
      previousOutstandingApplied +
      (adjustmentNet < 0 ? adjustmentNet.abs() : 0);

  /// Net Payable = Earned Wages + Other Earnings - Advances Actually Paid
  /// - Other Authorized Deductions - Previous Outstanding Deductions Applied + Adjustments
  double get netPayable {
    final value = earnedWages +
        otherEarnings -
        advancesDeducted -
        otherDeductions -
        previousOutstandingApplied +
        adjustmentNet;
    return value < 0 ? 0 : value;
  }

  double get remainingPayable {
    final rem = netPayable - amountPaid;
    return rem < 0 ? 0 : rem;
  }

  bool get isLocked =>
      status == PayrollStatus.finalized ||
      status == PayrollStatus.partiallyPaid ||
      status == PayrollStatus.paid;

  DateTime? get latestPaymentDate =>
      payments.isEmpty ? null : payments.last.paymentDate;

  PayrollModel copyWith({
    int? fullDays,
    int? halfDays,
    int? absentDays,
    int? leaveDays,
    double? dailyWage,
    double? halfDayRate,
    double? overtimeHours,
    double? overtimeRate,
    double? approvedOvertimeAmount,
    double? otherEarnings,
    double? advancesDeducted,
    double? otherDeductions,
    double? previousOutstandingApplied,
    PayrollStatus? status,
    double? amountPaid,
    DateTime? finalizedAt,
    List<PayrollPaymentRecord>? payments,
    List<PayrollAdjustment>? adjustments,
    String? remarks,
  }) {
    return PayrollModel(
      id: id,
      workerId: workerId,
      workerName: workerName,
      profession: profession,
      siteName: siteName,
      periodType: periodType,
      periodStart: periodStart,
      periodEnd: periodEnd,
      month: month,
      year: year,
      fullDays: fullDays ?? this.fullDays,
      halfDays: halfDays ?? this.halfDays,
      absentDays: absentDays ?? this.absentDays,
      leaveDays: leaveDays ?? this.leaveDays,
      dailyWage: dailyWage ?? this.dailyWage,
      halfDayRate: halfDayRate ?? this.halfDayRate,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      overtimeRate: overtimeRate ?? this.overtimeRate,
      approvedOvertimeAmount:
          approvedOvertimeAmount ?? this.approvedOvertimeAmount,
      otherEarnings: otherEarnings ?? this.otherEarnings,
      advancesDeducted: advancesDeducted ?? this.advancesDeducted,
      otherDeductions: otherDeductions ?? this.otherDeductions,
      previousOutstandingApplied:
          previousOutstandingApplied ?? this.previousOutstandingApplied,
      status: status ?? this.status,
      amountPaid: amountPaid ?? this.amountPaid,
      createdAt: createdAt,
      finalizedAt: finalizedAt ?? this.finalizedAt,
      payments: payments ?? this.payments,
      adjustments: adjustments ?? this.adjustments,
      remarks: remarks ?? this.remarks,
    );
  }
}
