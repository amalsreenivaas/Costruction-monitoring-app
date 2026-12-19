import '../core/utils/formatters.dart';
import '../models/advance_model.dart';
import '../models/transaction_model.dart';
import 'local_demo_store.dart';

abstract class AdvanceService {
  List<AdvanceRequestModel> getAllRequests();
  List<AdvanceRequestModel> getRequestsForWorker(String workerId);
  AdvanceRequestModel requestAdvance({
    required String workerId,
    required double amount,
    required String reason,
    String remarks = '',
  });
  AdvanceRequestModel approveAdvance({
    required String requestId,
    required double approvedAmount,
  });
  AdvanceRequestModel rejectAdvance({
    required String requestId,
    required String rejectionReason,
  });
  AdvanceRequestModel recordAdvancePayment({
    required String requestId,
    required double amount,
    required String paymentMethod,
    String remarks = '',
  });
  TransactionModel recordRepayment({
    required String workerId,
    required double amount,
    required String paymentMethod,
    required String description,
  });
  TransactionModel recordAdjustment({
    required String workerId,
    required double amount,
    required bool increasesAdvanceBalance,
    required String paymentMethod,
    required String description,
  });
  double getOutstandingAdvanceBalance(String workerId);
  double getTotalOutstandingAdvances();
  double getTotalPaidAdvances();
  List<TransactionModel> getTransactions({String? workerId});
}

class LocalAdvanceService implements AdvanceService {
  final LocalDemoStore _store;

  LocalAdvanceService(this._store);

  @override
  List<AdvanceRequestModel> getAllRequests() {
    final list = List<AdvanceRequestModel>.from(_store.advanceRequests);
    list.sort((a, b) => b.requestDate.compareTo(a.requestDate));
    return list;
  }

  @override
  List<AdvanceRequestModel> getRequestsForWorker(String workerId) {
    final list = _store.advanceRequests
        .where((r) => r.workerId == workerId)
        .toList();
    list.sort((a, b) => b.requestDate.compareTo(a.requestDate));
    return list;
  }

  @override
  AdvanceRequestModel requestAdvance({
    required String workerId,
    required double amount,
    required String reason,
    String remarks = '',
  }) {
    if (amount <= 0) {
      throw Exception('Requested amount must be greater than ₹0.');
    }
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');

    final req = AdvanceRequestModel(
      id: _store.nextAdvanceId(),
      workerId: worker.id,
      workerName: worker.fullName,
      requestedAmount: amount,
      reason: reason.trim(),
      remarks: remarks.trim(),
      requestDate: AppFormatters.nowIst(),
      status: AdvanceStatus.pending,
    );
    _store.advanceRequests.insert(0, req);
    return req;
  }

  /// IMPORTANT FINANCIAL RULE:
  /// Approval NEVER modifies the worker's financial/outstanding advance balance.
  /// Balance changes ONLY when Admin records the actual payment.
  @override
  AdvanceRequestModel approveAdvance({
    required String requestId,
    required double approvedAmount,
  }) {
    final idx = _store.advanceRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) throw Exception('Advance request $requestId not found');
    final req = _store.advanceRequests[idx];
    if (req.status != AdvanceStatus.pending) {
      throw Exception('Only pending requests can be approved.');
    }
    if (approvedAmount <= 0) {
      throw Exception('Approved amount must be greater than ₹0.');
    }

    final isPartial = approvedAmount < req.requestedAmount;
    final updated = req.copyWith(
      approvedAmount: approvedAmount,
      decisionDate: AppFormatters.nowIst(),
      status:
          isPartial ? AdvanceStatus.partiallyApproved : AdvanceStatus.approved,
    );
    _store.advanceRequests[idx] = updated;
    return updated;
  }

  /// IMPORTANT FINANCIAL RULE:
  /// Rejection never affects the financial balance.
  @override
  AdvanceRequestModel rejectAdvance({
    required String requestId,
    required String rejectionReason,
  }) {
    final idx = _store.advanceRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) throw Exception('Advance request $requestId not found');
    final req = _store.advanceRequests[idx];
    if (req.status != AdvanceStatus.pending) {
      throw Exception('Only pending requests can be rejected.');
    }
    if (rejectionReason.trim().isEmpty) {
      throw Exception('Rejection reason is mandatory.');
    }

    final updated = req.copyWith(
      rejectionReason: rejectionReason.trim(),
      decisionDate: AppFormatters.nowIst(),
      status: AdvanceStatus.rejected,
    );
    _store.advanceRequests[idx] = updated;
    return updated;
  }

  /// Records actual cash/bank/UPI disbursement and increases worker's outstanding balance.
  @override
  AdvanceRequestModel recordAdvancePayment({
    required String requestId,
    required double amount,
    required String paymentMethod,
    String remarks = '',
  }) {
    final idx = _store.advanceRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) throw Exception('Advance request $requestId not found');
    final req = _store.advanceRequests[idx];

    if (!req.canBePaid) {
      throw Exception('This advance request is not eligible for payment.');
    }
    if (amount <= 0 || amount > req.payableAmount + 0.01) {
      throw Exception(
        'Payment amount must be between ₹1 and ${AppFormatters.currency(req.payableAmount)}.',
      );
    }

    final now = AppFormatters.nowIst();
    final newPaid = req.paidAmount + amount;
    final targetAmount = req.approvedAmount ?? req.requestedAmount;
    final isFullyPaid = newPaid >= targetAmount - 0.01;

    final updated = req.copyWith(
      paidAmount: newPaid,
      paymentDate: now,
      paymentMethod: paymentMethod,
      remarks: remarks.trim().isNotEmpty ? remarks.trim() : req.remarks,
      status: isFullyPaid ? AdvanceStatus.paid : req.status,
    );
    _store.advanceRequests[idx] = updated;

    // Add ledger transaction -> increases outstanding balance!
    _store.transactions.insert(
      0,
      TransactionModel(
        id: _store.nextTransactionId(),
        workerId: req.workerId,
        workerName: req.workerName,
        type: TransactionType.advancePaid,
        amount: amount,
        date: now,
        description: 'Advance paid (${req.id}): ${req.reason}',
        paymentMethod: paymentMethod,
        referenceId: req.id,
        isIncomingToWorker: true,
      ),
    );

    return updated;
  }

  @override
  TransactionModel recordRepayment({
    required String workerId,
    required double amount,
    required String paymentMethod,
    required String description,
  }) {
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');
    if (amount <= 0) throw Exception('Repayment amount must be positive.');

    final txn = TransactionModel(
      id: _store.nextTransactionId(),
      workerId: worker.id,
      workerName: worker.fullName,
      type: TransactionType.advanceRepayment,
      amount: amount,
      date: AppFormatters.nowIst(),
      description: description.trim(),
      paymentMethod: paymentMethod,
      isIncomingToWorker: false,
    );
    _store.transactions.insert(0, txn);
    return txn;
  }

  @override
  TransactionModel recordAdjustment({
    required String workerId,
    required double amount,
    required bool increasesAdvanceBalance,
    required String paymentMethod,
    required String description,
  }) {
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');
    if (amount <= 0) throw Exception('Adjustment amount must be positive.');

    final txn = TransactionModel(
      id: _store.nextTransactionId(),
      workerId: worker.id,
      workerName: worker.fullName,
      type: TransactionType.adjustment,
      amount: amount,
      date: AppFormatters.nowIst(),
      description: description.trim(),
      paymentMethod: paymentMethod,
      isIncomingToWorker: increasesAdvanceBalance,
    );
    _store.transactions.insert(0, txn);
    return txn;
  }

  @override
  double getOutstandingAdvanceBalance(String workerId) {
    final total = _store.transactions
        .where((t) => t.workerId == workerId)
        .fold<double>(0, (sum, t) => sum + t.advanceBalanceDelta);
    return total < 0 ? 0 : total;
  }

  @override
  double getTotalOutstandingAdvances() {
    var total = 0.0;
    for (final w in _store.workers) {
      total += getOutstandingAdvanceBalance(w.id);
    }
    return total;
  }

  @override
  double getTotalPaidAdvances() {
    return _store.transactions
        .where((t) => t.type == TransactionType.advancePaid)
        .fold<double>(0, (sum, t) => sum + t.amount);
  }

  @override
  List<TransactionModel> getTransactions({String? workerId}) {
    final list = workerId == null
        ? List<TransactionModel>.from(_store.transactions)
        : _store.transactions.where((t) => t.workerId == workerId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }
}
