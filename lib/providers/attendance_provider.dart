import 'package:flutter/foundation.dart';
import '../core/utils/formatters.dart';
import '../models/attendance_model.dart';
import '../services/attendance_service.dart';

class AttendanceProvider extends ChangeNotifier {
  final AttendanceService _service;

  AttendanceProvider(this._service);

  List<AttendanceModel> get allRecords => _service.getAllRecords();

  List<AttendanceModel> getRecordsForDate(DateTime date) =>
      _service.getRecordsForDate(date);

  List<AttendanceModel> get todayRecords =>
      _service.getRecordsForDate(AppFormatters.todayIst());

  List<AttendanceModel> getRecordsForWorker(String workerId) =>
      _service.getRecordsForWorker(workerId);

  AttendanceModel? getTodayForWorker(String workerId) =>
      _service.getTodayRecordForWorker(workerId);

  List<AttendanceCorrectionAudit> get auditHistory => _service.getAuditHistory();

  List<AttendanceCorrectionRequest> getCorrectionRequests({String? workerId}) =>
      _service.getCorrectionRequests(workerId: workerId);

  int get pendingCorrectionRequestsCount => _service
      .getCorrectionRequests()
      .where((r) => r.status == 'Pending')
      .length;

  int countByStatusForDate(DateTime date, AttendanceStatus status) {
    return getRecordsForDate(date).where((r) => r.status == status).length;
  }

  int get presentTodayCount => todayRecords
      .where(
        (r) =>
            r.status == AttendanceStatus.present ||
            r.status == AttendanceStatus.halfDay,
      )
      .length;

  int get onLeaveTodayCount =>
      todayRecords.where((r) => r.status == AttendanceStatus.leave).length;

  int absentTodayCount(int totalActiveWorkers) {
    final accounted = todayRecords
        .where(
          (r) =>
              r.status == AttendanceStatus.present ||
              r.status == AttendanceStatus.halfDay ||
              r.status == AttendanceStatus.leave ||
              r.status == AttendanceStatus.holiday,
        )
        .map((r) => r.workerId)
        .toSet()
        .length;
    final abs = totalActiveWorkers - accounted;
    return abs < 0 ? 0 : abs;
  }

  /// Current month attendance summary for a single worker
  Map<String, num> getMonthlySummaryForWorker(
    String workerId,
    int year,
    int month,
  ) {
    final records = getRecordsForWorker(workerId)
        .where((r) => r.date.year == year && r.date.month == month)
        .toList();
    int full = 0;
    int half = 0;
    int absent = 0;
    int leave = 0;
    double hours = 0;
    double overtime = 0;

    for (final r in records) {
      hours += r.totalWorkingHours;
      overtime += r.overtimeHours;
      switch (r.status) {
        case AttendanceStatus.present:
          full++;
        case AttendanceStatus.halfDay:
          half++;
        case AttendanceStatus.absent:
          absent++;
        case AttendanceStatus.leave:
          leave++;
        case AttendanceStatus.holiday:
        case AttendanceStatus.pendingVerification:
          break;
      }
    }
    return {
      'fullDays': full,
      'halfDays': half,
      'absentDays': absent,
      'leaveDays': leave,
      'totalHours': hours,
      'overtimeHours': overtime,
    };
  }

  AttendanceModel checkIn(String workerId, {String? gpsOverride}) {
    final record = _service.checkIn(workerId, gpsOverride: gpsOverride);
    notifyListeners();
    return record;
  }

  AttendanceModel checkOut(String workerId, {String? gpsOverride}) {
    final record = _service.checkOut(workerId, gpsOverride: gpsOverride);
    notifyListeners();
    return record;
  }

  AttendanceModel adminMarkOrCorrect({
    required String workerId,
    required DateTime date,
    required AttendanceStatus newStatus,
    required double totalWorkingHours,
    double overtimeHours = 0,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    required String reason,
    required String adminName,
    String remarks = '',
  }) {
    final record = _service.adminMarkOrCorrect(
      workerId: workerId,
      date: date,
      newStatus: newStatus,
      totalWorkingHours: totalWorkingHours,
      overtimeHours: overtimeHours,
      checkInTime: checkInTime,
      checkOutTime: checkOutTime,
      reason: reason,
      adminName: adminName,
      remarks: remarks,
    );
    notifyListeners();
    return record;
  }

  AttendanceCorrectionRequest submitCorrectionRequest({
    required String workerId,
    required DateTime date,
    required AttendanceStatus requestedStatus,
    required String reason,
  }) {
    final req = _service.submitCorrectionRequest(
      workerId: workerId,
      date: date,
      requestedStatus: requestedStatus,
      reason: reason,
    );
    notifyListeners();
    return req;
  }

  void reviewCorrectionRequest({
    required String requestId,
    required bool approve,
    required String adminName,
  }) {
    _service.reviewCorrectionRequest(
      requestId: requestId,
      approve: approve,
      adminName: adminName,
    );
    notifyListeners();
  }

  void refresh() => notifyListeners();
}
