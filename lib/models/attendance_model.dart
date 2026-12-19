enum AttendanceStatus {
  present,
  absent,
  halfDay,
  leave,
  holiday,
  pendingVerification,
}

extension AttendanceStatusX on AttendanceStatus {
  String get label {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.halfDay:
        return 'Half Day';
      case AttendanceStatus.leave:
        return 'Leave';
      case AttendanceStatus.holiday:
        return 'Holiday';
      case AttendanceStatus.pendingVerification:
        return 'Pending Verification';
    }
  }
}

class AttendanceModel {
  final String id;
  final String workerId;
  final String workerName;
  final DateTime date;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String siteId;
  final String siteName;
  final double totalWorkingHours;
  final double overtimeHours;
  final AttendanceStatus status;
  final String gpsCoordinates;
  final String remarks;
  final bool isCorrected;

  const AttendanceModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    required this.siteId,
    required this.siteName,
    this.totalWorkingHours = 0,
    this.overtimeHours = 0,
    required this.status,
    this.gpsCoordinates = '18.5204° N, 73.8567° E',
    this.remarks = '',
    this.isCorrected = false,
  });

  AttendanceModel copyWith({
    String? id,
    String? workerId,
    String? workerName,
    DateTime? date,
    DateTime? checkInTime,
    bool clearCheckIn = false,
    DateTime? checkOutTime,
    bool clearCheckOut = false,
    String? siteId,
    String? siteName,
    double? totalWorkingHours,
    double? overtimeHours,
    AttendanceStatus? status,
    String? gpsCoordinates,
    String? remarks,
    bool? isCorrected,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      workerName: workerName ?? this.workerName,
      date: date ?? this.date,
      checkInTime: clearCheckIn ? null : (checkInTime ?? this.checkInTime),
      checkOutTime: clearCheckOut ? null : (checkOutTime ?? this.checkOutTime),
      siteId: siteId ?? this.siteId,
      siteName: siteName ?? this.siteName,
      totalWorkingHours: totalWorkingHours ?? this.totalWorkingHours,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      status: status ?? this.status,
      gpsCoordinates: gpsCoordinates ?? this.gpsCoordinates,
      remarks: remarks ?? this.remarks,
      isCorrected: isCorrected ?? this.isCorrected,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker_id': workerId,
        'worker_name': workerName,
        'date': date.toIso8601String(),
        'check_in_time': checkInTime?.toIso8601String(),
        'check_out_time': checkOutTime?.toIso8601String(),
        'site_id': siteId,
        'site_name': siteName,
        'total_working_hours': totalWorkingHours,
        'overtime_hours': overtimeHours,
        'status': status.name,
        'gps_coordinates': gpsCoordinates,
        'remarks': remarks,
        'is_corrected': isCorrected,
      };

  factory AttendanceModel.fromJson(Map<String, dynamic> json) => AttendanceModel(
        id: json['id'] as String,
        workerId: json['worker_id'] as String,
        workerName: json['worker_name'] as String,
        date: DateTime.parse(json['date'] as String),
        checkInTime: json['check_in_time'] != null
            ? DateTime.parse(json['check_in_time'] as String)
            : null,
        checkOutTime: json['check_out_time'] != null
            ? DateTime.parse(json['check_out_time'] as String)
            : null,
        siteId: json['site_id'] as String,
        siteName: json['site_name'] as String,
        totalWorkingHours: (json['total_working_hours'] as num).toDouble(),
        overtimeHours: (json['overtime_hours'] as num?)?.toDouble() ?? 0,
        status: AttendanceStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => AttendanceStatus.present,
        ),
        gpsCoordinates: (json['gps_coordinates'] as String?) ?? '',
        remarks: (json['remarks'] as String?) ?? '',
        isCorrected: (json['is_corrected'] as bool?) ?? false,
      );
}

class AttendanceCorrectionAudit {
  final String id;
  final String attendanceId;
  final String workerId;
  final String workerName;
  final DateTime attendanceDate;
  final AttendanceStatus previousStatus;
  final AttendanceStatus newStatus;
  final double previousHours;
  final double newHours;
  final String reason;
  final String correctedBy;
  final DateTime correctedAt;

  const AttendanceCorrectionAudit({
    required this.id,
    required this.attendanceId,
    required this.workerId,
    required this.workerName,
    required this.attendanceDate,
    required this.previousStatus,
    required this.newStatus,
    required this.previousHours,
    required this.newHours,
    required this.reason,
    required this.correctedBy,
    required this.correctedAt,
  });
}

class AttendanceCorrectionRequest {
  final String id;
  final String workerId;
  final String workerName;
  final DateTime date;
  final AttendanceStatus requestedStatus;
  final String reason;
  final String status; // Pending, Approved, Rejected
  final DateTime createdAt;

  const AttendanceCorrectionRequest({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.date,
    required this.requestedStatus,
    required this.reason,
    this.status = 'Pending',
    required this.createdAt,
  });

  AttendanceCorrectionRequest copyWith({String? status}) {
    return AttendanceCorrectionRequest(
      id: id,
      workerId: workerId,
      workerName: workerName,
      date: date,
      requestedStatus: requestedStatus,
      reason: reason,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
