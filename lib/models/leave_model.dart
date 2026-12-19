enum LeaveStatus {
  pending,
  approved,
  rejected,
}

extension LeaveStatusX on LeaveStatus {
  String get label {
    switch (this) {
      case LeaveStatus.pending:
        return 'Pending';
      case LeaveStatus.approved:
        return 'Approved';
      case LeaveStatus.rejected:
        return 'Rejected';
    }
  }
}

class LeaveRequestModel {
  final String id;
  final String workerId;
  final String workerName;
  final String leaveType;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;
  final LeaveStatus status;
  final DateTime appliedDate;
  final String? decisionReason;
  final DateTime? decisionDate;

  const LeaveRequestModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
    required this.appliedDate,
    this.decisionReason,
    this.decisionDate,
  });

  int get totalDays => toDate.difference(fromDate).inDays + 1;

  LeaveRequestModel copyWith({
    LeaveStatus? status,
    String? decisionReason,
    DateTime? decisionDate,
  }) {
    return LeaveRequestModel(
      id: id,
      workerId: workerId,
      workerName: workerName,
      leaveType: leaveType,
      fromDate: fromDate,
      toDate: toDate,
      reason: reason,
      status: status ?? this.status,
      appliedDate: appliedDate,
      decisionReason: decisionReason ?? this.decisionReason,
      decisionDate: decisionDate ?? this.decisionDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker_id': workerId,
        'worker_name': workerName,
        'leave_type': leaveType,
        'from_date': fromDate.toIso8601String(),
        'to_date': toDate.toIso8601String(),
        'reason': reason,
        'status': status.name,
        'applied_date': appliedDate.toIso8601String(),
        'decision_reason': decisionReason,
        'decision_date': decisionDate?.toIso8601String(),
      };

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) =>
      LeaveRequestModel(
        id: json['id'] as String,
        workerId: json['worker_id'] as String,
        workerName: json['worker_name'] as String,
        leaveType: json['leave_type'] as String,
        fromDate: DateTime.parse(json['from_date'] as String),
        toDate: DateTime.parse(json['to_date'] as String),
        reason: json['reason'] as String,
        status: LeaveStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => LeaveStatus.pending,
        ),
        appliedDate: DateTime.parse(json['applied_date'] as String),
        decisionReason: json['decision_reason'] as String?,
        decisionDate: json['decision_date'] != null
            ? DateTime.parse(json['decision_date'] as String)
            : null,
      );
}
