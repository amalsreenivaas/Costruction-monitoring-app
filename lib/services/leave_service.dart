import '../core/utils/formatters.dart';
import '../models/attendance_model.dart';
import '../models/leave_model.dart';
import 'local_demo_store.dart';

abstract class LeaveService {
  List<LeaveRequestModel> getAllLeaves();
  List<LeaveRequestModel> getLeavesForWorker(String workerId);
  LeaveRequestModel applyLeave({
    required String workerId,
    required String leaveType,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  });
  LeaveRequestModel approveLeave({
    required String leaveId,
    String? decisionReason,
  });
  LeaveRequestModel rejectLeave({
    required String leaveId,
    required String decisionReason,
  });
}

class LocalLeaveService implements LeaveService {
  final LocalDemoStore _store;

  LocalLeaveService(this._store);

  @override
  List<LeaveRequestModel> getAllLeaves() {
    final list = List<LeaveRequestModel>.from(_store.leaveRequests);
    list.sort((a, b) => b.appliedDate.compareTo(a.appliedDate));
    return list;
  }

  @override
  List<LeaveRequestModel> getLeavesForWorker(String workerId) {
    final list =
        _store.leaveRequests.where((l) => l.workerId == workerId).toList();
    list.sort((a, b) => b.appliedDate.compareTo(a.appliedDate));
    return list;
  }

  @override
  LeaveRequestModel applyLeave({
    required String workerId,
    required String leaveType,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  }) {
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');
    final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final end = DateTime(toDate.year, toDate.month, toDate.day);
    if (end.isBefore(start)) {
      throw Exception('End date cannot be before start date.');
    }

    final req = LeaveRequestModel(
      id: _store.nextLeaveId(),
      workerId: worker.id,
      workerName: worker.fullName,
      leaveType: leaveType,
      fromDate: start,
      toDate: end,
      reason: reason.trim(),
      status: LeaveStatus.pending,
      appliedDate: AppFormatters.nowIst(),
    );
    _store.leaveRequests.insert(0, req);
    return req;
  }

  @override
  LeaveRequestModel approveLeave({
    required String leaveId,
    String? decisionReason,
  }) {
    final idx = _store.leaveRequests.indexWhere((l) => l.id == leaveId);
    if (idx == -1) throw Exception('Leave request not found');
    final req = _store.leaveRequests[idx];
    final updated = req.copyWith(
      status: LeaveStatus.approved,
      decisionReason:
          (decisionReason != null && decisionReason.trim().isNotEmpty)
              ? decisionReason.trim()
              : 'Approved by contractor',
      decisionDate: AppFormatters.nowIst(),
    );
    _store.leaveRequests[idx] = updated;

    // Reflect approved leave on attendance calendar
    final worker = _store.findWorker(req.workerId);
    final site = worker != null ? _store.findSite(worker.assignedSiteId) : null;
    if (worker != null) {
      var cursor = req.fromDate;
      while (!cursor.isAfter(req.toDate)) {
        final existingIdx = _store.attendanceRecords.indexWhere(
          (a) =>
              a.workerId == worker.id && AppFormatters.isSameDay(a.date, cursor),
        );
        final leaveAtt = AttendanceModel(
          id: existingIdx != -1
              ? _store.attendanceRecords[existingIdx].id
              : _store.nextAttendanceId(),
          workerId: worker.id,
          workerName: worker.fullName,
          date: cursor,
          siteId: worker.assignedSiteId,
          siteName: site?.name ?? 'Assigned Site',
          status: AttendanceStatus.leave,
          gpsCoordinates: site?.gpsCoordinates ?? '18.5204° N, 73.8567° E',
          remarks: 'Approved ${req.leaveType} (${req.id})',
        );
        if (existingIdx != -1) {
          _store.attendanceRecords[existingIdx] = leaveAtt;
        } else {
          _store.attendanceRecords.insert(0, leaveAtt);
        }
        cursor = cursor.add(const Duration(days: 1));
      }
    }

    return updated;
  }

  @override
  LeaveRequestModel rejectLeave({
    required String leaveId,
    required String decisionReason,
  }) {
    final idx = _store.leaveRequests.indexWhere((l) => l.id == leaveId);
    if (idx == -1) throw Exception('Leave request not found');
    if (decisionReason.trim().isEmpty) {
      throw Exception('Rejection reason is required.');
    }
    final updated = _store.leaveRequests[idx].copyWith(
      status: LeaveStatus.rejected,
      decisionReason: decisionReason.trim(),
      decisionDate: AppFormatters.nowIst(),
    );
    _store.leaveRequests[idx] = updated;
    return updated;
  }
}
