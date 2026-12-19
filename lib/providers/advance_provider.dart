import 'package:flutter/foundation.dart';
import '../models/advance_model.dart';
import '../models/transaction_model.dart';
import '../services/advance_service.dart';

class AdvanceProvider extends ChangeNotifier {
  final AdvanceService _service;

  AdvanceProvider(this._service);

  List<AdvanceRequestModel> get allRequests => _service.getAllRequests();

  List<AdvanceRequestModel> get pendingRequests =>
      allRequests.where((r) => r.status == AdvanceStatus.pending).toList();

  List<AdvanceRequestModel> get approvedAwaitingPayment =>
      allRequests.where((r) => r.canBePaid).toList();

  List<AdvanceRequestModel> getRequestsForWorker(String workerId) =>
      _service.getRequestsForWorker(workerId);

  double getOutstandingBalance(String workerId) =>
      _service.getOutstandingAdvanceBalance(workerId);

  double get totalOutstandingAdvances => _service.getTotalOutstandingAdvances();

  double get totalPaidAdvances => _service.getTotalPaidAdvances();

  int get pendingRequestsCount => pendingRequests.length;

  List<TransactionModel> getTransactions({String? workerId}) =>
      _service.getTransactions(workerId: workerId);

  AdvanceRequestModel requestAdvance({
    required String workerId,
    required double amount,
    required String reason,
    String remarks = '',
  }) {
    final req = _service.requestAdvance(
      workerId: workerId,
      amount: amount,
      reason: reason,
      remarks: remarks,
    );
    notifyListeners();
    return req;
  }

  AdvanceRequestModel approveAdvance({
    required String requestId,
    required double approvedAmount,
  }) {
    final req = _service.approveAdvance(
      requestId: requestId,
      approvedAmount: approvedAmount,
    );
    notifyListeners();
    return req;
  }

  AdvanceRequestModel rejectAdvance({
    required String requestId,
    required String rejectionReason,
  }) {
    final req = _service.rejectAdvance(
      requestId: requestId,
      rejectionReason: rejectionReason,
    );
    notifyListeners();
    return req;
  }

  AdvanceRequestModel recordPayment({
    required String requestId,
    required double amount,
    required String paymentMethod,
    String remarks = '',
  }) {
    final req = _service.recordAdvancePayment(
      requestId: requestId,
      amount: amount,
      paymentMethod: paymentMethod,
      remarks: remarks,
    );
    notifyListeners();
    return req;
  }

  TransactionModel recordRepayment({
    required String workerId,
    required double amount,
    required String paymentMethod,
    required String description,
  }) {
    final txn = _service.recordRepayment(
      workerId: workerId,
      amount: amount,
      paymentMethod: paymentMethod,
      description: description,
    );
    notifyListeners();
    return txn;
  }

  TransactionModel recordAdjustment({
    required String workerId,
    required double amount,
    required bool increasesAdvanceBalance,
    required String paymentMethod,
    required String description,
  }) {
    final txn = _service.recordAdjustment(
      workerId: workerId,
      amount: amount,
      increasesAdvanceBalance: increasesAdvanceBalance,
      paymentMethod: paymentMethod,
      description: description,
    );
    notifyListeners();
    return txn;
  }

  void refresh() => notifyListeners();
}
