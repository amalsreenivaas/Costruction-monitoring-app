import '../core/utils/formatters.dart';
import '../models/attendance_model.dart';
import 'local_demo_store.dart';

abstract class AttendanceService {
  List<AttendanceModel> getAllRecords();
  List<AttendanceModel> getRecordsForDate(DateTime date);
  List<AttendanceModel> getRecordsForWorker(String workerId);
  AttendanceModel? getTodayRecordForWorker(String workerId);
  AttendanceModel checkIn(String workerId, {String? gpsOverride});
  AttendanceModel checkOut(String workerId, {String? gpsOverride});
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
  });
  List<AttendanceCorrectionAudit> getAuditHistory();
  List<AttendanceCorrectionRequest> getCorrectionRequests({String? workerId});
  AttendanceCorrectionRequest submitCorrectionRequest({
    required String workerId,
    required DateTime date,
    required AttendanceStatus requestedStatus,
    required String reason,
  });
  void reviewCorrectionRequest({
    required String requestId,
    required bool approve,
    required String adminName,
  });
}

class LocalAttendanceService implements AttendanceService {
  final LocalDemoStore _store;

  LocalAttendanceService(this._store);

  @override
  List<AttendanceModel> getAllRecords() =>
      List.unmodifiable(_store.attendanceRecords);

  @override
  List<AttendanceModel> getRecordsForDate(DateTime date) {
    return _store.attendanceRecords
        .where((r) => AppFormatters.isSameDay(r.date, date))
        .toList();
  }

  @override
  List<AttendanceModel> getRecordsForWorker(String workerId) {
    final list = _store.attendanceRecords
        .where((r) => r.workerId == workerId)
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  AttendanceModel? getTodayRecordForWorker(String workerId) {
    final today = AppFormatters.todayIst();
    for (final r in _store.attendanceRecords) {
      if (r.workerId == workerId && AppFormatters.isSameDay(r.date, today)) {
        return r;
      }
    }
    return null;
  }

  @override
  AttendanceModel checkIn(String workerId, {String? gpsOverride}) {
    final worker = _store.findWorker(workerId);
    if (worker == null) {
      throw Exception('Worker not found');
    }

    final existing = getTodayRecordForWorker(workerId);
    if (existing != null && existing.checkInTime != null) {
      throw Exception('Duplicate check-in prevented: already checked in today.');
    }

    final site = _store.findSite(worker.assignedSiteId);
    final now = AppFormatters.nowIst();
    final today = DateTime(now.year, now.month, now.day);
    final gps = gpsOverride ?? site?.gpsCoordinates ?? '18.5204° N, 73.8567° E';

    final record = AttendanceModel(
      id: existing?.id ?? _store.nextAttendanceId(),
      workerId: worker.id,
      workerName: worker.fullName,
      date: today,
      checkInTime: now,
      checkOutTime: null,
      siteId: worker.assignedSiteId,
      siteName: site?.name ?? 'Assigned Site',
      totalWorkingHours: 0,
      overtimeHours: 0,
      status: AttendanceStatus.present,
      gpsCoordinates: gps,
      remarks: 'Checked in via mobile app (IST)',
    );

    if (existing != null) {
      final idx =
          _store.attendanceRecords.indexWhere((r) => r.id == existing.id);
      _store.attendanceRecords[idx] = record;
    } else {
      _store.attendanceRecords.insert(0, record);
    }

    return record;
  }

  @override
  AttendanceModel checkOut(String workerId, {String? gpsOverride}) {
    final existing = getTodayRecordForWorker(workerId);
    if (existing == null || existing.checkInTime == null) {
      throw Exception('Cannot check out without a valid check-in today.');
    }
    if (existing.checkOutTime != null) {
      throw Exception('Already checked out for today.');
    }

    final now = AppFormatters.nowIst();
    final diffSeconds = now.difference(existing.checkInTime!).inSeconds;
    // Calculate exact hours; ensure non-zero feedback even during quick live demos
    final calculatedHours = diffSeconds < 60
        ? 0.25
        : double.parse((diffSeconds / 3600.0).toStringAsFixed(2));
    final overtime = calculatedHours > 8.0
        ? double.parse((calculatedHours - 8.0).toStringAsFixed(2))
        : 0.0;

    final status = (calculatedHours >= 5.0 || diffSeconds < 60)
        ? AttendanceStatus.present
        : AttendanceStatus.halfDay;

    final updated = existing.copyWith(
      checkOutTime: now,
      totalWorkingHours: calculatedHours,
      overtimeHours: overtime,
      status: status,
      gpsCoordinates: gpsOverride ?? existing.gpsCoordinates,
      remarks: diffSeconds < 60
          ? 'Checked out via mobile app (demo session)'
          : 'Checked out via mobile app (${AppFormatters.hours(calculatedHours)})',
    );

    final idx =
        _store.attendanceRecords.indexWhere((r) => r.id == existing.id);
    _store.attendanceRecords[idx] = updated;
    return updated;
  }

  @override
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
    if (reason.trim().isEmpty) {
      throw Exception('A mandatory reason is required for attendance updates.');
    }
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');
    final site = _store.findSite(worker.assignedSiteId);

    final normalizedDate = DateTime(date.year, date.month, date.day);
    final idx = _store.attendanceRecords.indexWhere(
      (r) =>
          r.workerId == workerId && AppFormatters.isSameDay(r.date, normalizedDate),
    );

    final effectiveHours = (newStatus == AttendanceStatus.absent ||
            newStatus == AttendanceStatus.leave ||
            newStatus == AttendanceStatus.holiday)
        ? 0.0
        : totalWorkingHours;

    final effectiveOt = newStatus == AttendanceStatus.present ? overtimeHours : 0.0;

    if (idx != -1) {
      final prev = _store.attendanceRecords[idx];
      final updated = prev.copyWith(
        status: newStatus,
        totalWorkingHours: effectiveHours,
        overtimeHours: effectiveOt,
        checkInTime: checkInTime,
        clearCheckIn: effectiveHours == 0,
        checkOutTime: checkOutTime,
        clearCheckOut: effectiveHours == 0,
        remarks: remarks.isNotEmpty ? remarks : 'Admin correction: $reason',
        isCorrected: true,
      );
      _store.attendanceRecords[idx] = updated;

      _store.attendanceAudits.insert(
        0,
        AttendanceCorrectionAudit(
          id: _store.nextAuditId(),
          attendanceId: updated.id,
          workerId: worker.id,
          workerName: worker.fullName,
          attendanceDate: normalizedDate,
          previousStatus: prev.status,
          newStatus: newStatus,
          previousHours: prev.totalWorkingHours,
          newHours: effectiveHours,
          reason: reason.trim(),
          correctedBy: adminName,
          correctedAt: AppFormatters.nowIst(),
        ),
      );
      return updated;
    } else {
      final created = AttendanceModel(
        id: _store.nextAttendanceId(),
        workerId: worker.id,
        workerName: worker.fullName,
        date: normalizedDate,
        checkInTime: effectiveHours > 0
            ? (checkInTime ??
                DateTime(normalizedDate.year, normalizedDate.month,
                    normalizedDate.day, 8, 30))
            : null,
        checkOutTime: effectiveHours > 0
            ? (checkOutTime ??
                DateTime(normalizedDate.year, normalizedDate.month,
                    normalizedDate.day, 17, 0))
            : null,
        siteId: worker.assignedSiteId,
        siteName: site?.name ?? 'Assigned Site',
        totalWorkingHours: effectiveHours,
        overtimeHours: effectiveOt,
        status: newStatus,
        gpsCoordinates: site?.gpsCoordinates ?? '18.5204° N, 73.8567° E',
        remarks: remarks.isNotEmpty ? remarks : 'Marked by Admin: $reason',
        isCorrected: true,
      );
      _store.attendanceRecords.insert(0, created);

      _store.attendanceAudits.insert(
        0,
        AttendanceCorrectionAudit(
          id: _store.nextAuditId(),
          attendanceId: created.id,
          workerId: worker.id,
          workerName: worker.fullName,
          attendanceDate: normalizedDate,
          previousStatus: AttendanceStatus.absent,
          newStatus: newStatus,
          previousHours: 0,
          newHours: effectiveHours,
          reason: reason.trim(),
          correctedBy: adminName,
          correctedAt: AppFormatters.nowIst(),
        ),
      );
      return created;
    }
  }

  @override
  List<AttendanceCorrectionAudit> getAuditHistory() =>
      List.unmodifiable(_store.attendanceAudits);

  @override
  List<AttendanceCorrectionRequest> getCorrectionRequests({String? workerId}) {
    final list = workerId == null
        ? List<AttendanceCorrectionRequest>.from(
            _store.attendanceCorrectionRequests)
        : _store.attendanceCorrectionRequests
            .where((r) => r.workerId == workerId)
            .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  AttendanceCorrectionRequest submitCorrectionRequest({
    required String workerId,
    required DateTime date,
    required AttendanceStatus requestedStatus,
    required String reason,
  }) {
    final worker = _store.findWorker(workerId);
    if (worker == null) throw Exception('Worker not found');
    final req = AttendanceCorrectionRequest(
      id: _store.nextCorrectionReqId(),
      workerId: worker.id,
      workerName: worker.fullName,
      date: DateTime(date.year, date.month, date.day),
      requestedStatus: requestedStatus,
      reason: reason.trim(),
      status: 'Pending',
      createdAt: AppFormatters.nowIst(),
    );
    _store.attendanceCorrectionRequests.insert(0, req);
    return req;
  }

  @override
  void reviewCorrectionRequest({
    required String requestId,
    required bool approve,
    required String adminName,
  }) {
    final idx = _store.attendanceCorrectionRequests
        .indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    final req = _store.attendanceCorrectionRequests[idx];
    _store.attendanceCorrectionRequests[idx] =
        req.copyWith(status: approve ? 'Approved' : 'Rejected');

    if (approve) {
      final hours = req.requestedStatus == AttendanceStatus.present
          ? 8.5
          : (req.requestedStatus == AttendanceStatus.halfDay ? 4.5 : 0.0);
      adminMarkOrCorrect(
        workerId: req.workerId,
        date: req.date,
        newStatus: req.requestedStatus,
        totalWorkingHours: hours,
        reason: 'Approved worker correction request (${req.id}): ${req.reason}',
        adminName: adminName,
      );
    }
  }
}
