import 'package:flutter/foundation.dart';
import '../models/leave_model.dart';
import '../services/leave_service.dart';

class LeaveProvider extends ChangeNotifier {
  final LeaveService _service;
  final VoidCallback? onAttendanceChanged;

  LeaveProvider(this._service, {this.onAttendanceChanged});

  List<LeaveRequestModel> get allLeaves => _service.getAllLeaves();

  List<LeaveRequestModel> get pendingLeaves =>
      allLeaves.where((l) => l.status == LeaveStatus.pending).toList();

  List<LeaveRequestModel> getLeavesForWorker(String workerId) =>
      _service.getLeavesForWorker(workerId);

  LeaveRequestModel applyLeave({
    required String workerId,
    required String leaveType,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  }) {
    final req = _service.applyLeave(
      workerId: workerId,
      leaveType: leaveType,
      fromDate: fromDate,
      toDate: toDate,
      reason: reason,
    );
    notifyListeners();
    return req;
  }

  LeaveRequestModel approveLeave(String leaveId, {String? reason}) {
    final req = _service.approveLeave(leaveId: leaveId, decisionReason: reason);
    notifyListeners();
    onAttendanceChanged?.call();
    return req;
  }

  LeaveRequestModel rejectLeave(String leaveId, {required String reason}) {
    final req = _service.rejectLeave(leaveId: leaveId, decisionReason: reason);
    notifyListeners();
    return req;
  }

  void refresh() => notifyListeners();
}
