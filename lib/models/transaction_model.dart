enum TransactionType {
  advancePaid,
  advanceRepayment,
  salaryPayment,
  deduction,
  adjustment,
}

extension TransactionTypeX on TransactionType {
  String get label {
    switch (this) {
      case TransactionType.advancePaid:
        return 'Advance Paid';
      case TransactionType.advanceRepayment:
        return 'Advance Repayment';
      case TransactionType.salaryPayment:
        return 'Salary Payment';
      case TransactionType.deduction:
        return 'Other Deduction';
      case TransactionType.adjustment:
        return 'Adjustment';
    }
  }
}

class TransactionModel {
  final String id;
  final String workerId;
  final String workerName;
  final TransactionType type;
  final double amount;
  final DateTime date;
  final String description;
  final String paymentMethod;
  final String? referenceId;

  /// True when worker receives money (+), false when deducted/repaid (-).
  final bool isIncomingToWorker;

  const TransactionModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.type,
    required this.amount,
    required this.date,
    required this.description,
    required this.paymentMethod,
    this.referenceId,
    required this.isIncomingToWorker,
  });

  /// Signed impact on worker's outstanding advance balance.
  /// Positive = increases balance owed by worker; negative = reduces balance owed.
  double get advanceBalanceDelta {
    switch (type) {
      case TransactionType.advancePaid:
        return amount;
      case TransactionType.advanceRepayment:
        return -amount;
      case TransactionType.salaryPayment:
      case TransactionType.deduction:
        return 0;
      case TransactionType.adjustment:
        return isIncomingToWorker ? amount : -amount;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker_id': workerId,
        'worker_name': workerName,
        'type': type.name,
        'amount': amount,
        'date': date.toIso8601String(),
        'description': description,
        'payment_method': paymentMethod,
        'reference_id': referenceId,
        'is_incoming_to_worker': isIncomingToWorker,
      };

  factory TransactionModel.fromJson(Map<String, dynamic> json) =>
      TransactionModel(
        id: json['id'] as String,
        workerId: json['worker_id'] as String,
        workerName: json['worker_name'] as String,
        type: TransactionType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => TransactionType.adjustment,
        ),
        amount: (json['amount'] as num).toDouble(),
        date: DateTime.parse(json['date'] as String),
        description: json['description'] as String,
        paymentMethod: json['payment_method'] as String,
        referenceId: json['reference_id'] as String?,
        isIncomingToWorker: (json['is_incoming_to_worker'] as bool?) ?? true,
      );
}
