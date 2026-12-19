enum AdvanceStatus {
  pending,
  approved,
  rejected,
  partiallyApproved,
  paid,
}

extension AdvanceStatusX on AdvanceStatus {
  String get label {
    switch (this) {
      case AdvanceStatus.pending:
        return 'Pending';
      case AdvanceStatus.approved:
        return 'Approved';
      case AdvanceStatus.rejected:
        return 'Rejected';
      case AdvanceStatus.partiallyApproved:
        return 'Partially Approved';
      case AdvanceStatus.paid:
        return 'Paid';
    }
  }
}

class AdvanceRequestModel {
  final String id;
  final String workerId;
  final String workerName;
  final double requestedAmount;
  final double? approvedAmount;
  final double paidAmount;
  final String reason;
  final String remarks;
  final DateTime requestDate;
  final DateTime? decisionDate;
  final DateTime? paymentDate;
  final String? paymentMethod;
  final String? rejectionReason;
  final AdvanceStatus status;

  const AdvanceRequestModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.requestedAmount,
    this.approvedAmount,
    this.paidAmount = 0,
    required this.reason,
    this.remarks = '',
    required this.requestDate,
    this.decisionDate,
    this.paymentDate,
    this.paymentMethod,
    this.rejectionReason,
    required this.status,
  });

  bool get canBePaid =>
      (status == AdvanceStatus.approved ||
          status == AdvanceStatus.partiallyApproved) &&
      paidAmount < (approvedAmount ?? requestedAmount);

  double get payableAmount => (approvedAmount ?? requestedAmount) - paidAmount;

  AdvanceRequestModel copyWith({
    String? id,
    String? workerId,
    String? workerName,
    double? requestedAmount,
    double? approvedAmount,
    double? paidAmount,
    String? reason,
    String? remarks,
    DateTime? requestDate,
    DateTime? decisionDate,
    DateTime? paymentDate,
    String? paymentMethod,
    String? rejectionReason,
    AdvanceStatus? status,
  }) {
    return AdvanceRequestModel(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      workerName: workerName ?? this.workerName,
      requestedAmount: requestedAmount ?? this.requestedAmount,
      approvedAmount: approvedAmount ?? this.approvedAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      reason: reason ?? this.reason,
      remarks: remarks ?? this.remarks,
      requestDate: requestDate ?? this.requestDate,
      decisionDate: decisionDate ?? this.decisionDate,
      paymentDate: paymentDate ?? this.paymentDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker_id': workerId,
        'worker_name': workerName,
        'requested_amount': requestedAmount,
        'approved_amount': approvedAmount,
        'paid_amount': paidAmount,
        'reason': reason,
        'remarks': remarks,
        'request_date': requestDate.toIso8601String(),
        'decision_date': decisionDate?.toIso8601String(),
        'payment_date': paymentDate?.toIso8601String(),
        'payment_method': paymentMethod,
        'rejection_reason': rejectionReason,
        'status': status.name,
      };

  factory AdvanceRequestModel.fromJson(Map<String, dynamic> json) =>
      AdvanceRequestModel(
        id: json['id'] as String,
        workerId: json['worker_id'] as String,
        workerName: json['worker_name'] as String,
        requestedAmount: (json['requested_amount'] as num).toDouble(),
        approvedAmount: (json['approved_amount'] as num?)?.toDouble(),
        paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
        reason: json['reason'] as String,
        remarks: (json['remarks'] as String?) ?? '',
        requestDate: DateTime.parse(json['request_date'] as String),
        decisionDate: json['decision_date'] != null
            ? DateTime.parse(json['decision_date'] as String)
            : null,
        paymentDate: json['payment_date'] != null
            ? DateTime.parse(json['payment_date'] as String)
            : null,
        paymentMethod: json['payment_method'] as String?,
        rejectionReason: json['rejection_reason'] as String?,
        status: AdvanceStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => AdvanceStatus.pending,
        ),
      );
}
