enum WorkerStatus {
  active,
  inactive,
}

extension WorkerStatusX on WorkerStatus {
  String get label => this == WorkerStatus.active ? 'Active' : 'Inactive';
}

class WorkerModel {
  final String id;
  final String fullName;
  final String mobileNumber;
  final String? alternativeMobileNumber;
  final String? profilePhotoPath;
  final String gender;
  final String address;
  final String profession;
  final DateTime joiningDate;
  final double dailyWage;
  final double? monthlySalary;
  final double hourlyWage;
  final double overtimeRate;
  final double halfDayRate;
  final String assignedSiteId;
  final String emergencyContact;
  final WorkerStatus status;
  final String username;
  final String password; // Demo only

  const WorkerModel({
    required this.id,
    required this.fullName,
    required this.mobileNumber,
    this.alternativeMobileNumber,
    this.profilePhotoPath,
    required this.gender,
    required this.address,
    required this.profession,
    required this.joiningDate,
    required this.dailyWage,
    this.monthlySalary,
    required this.hourlyWage,
    required this.overtimeRate,
    required this.halfDayRate,
    required this.assignedSiteId,
    required this.emergencyContact,
    required this.status,
    required this.username,
    required this.password,
  });

  bool get isActive => status == WorkerStatus.active;

  WorkerModel copyWith({
    String? id,
    String? fullName,
    String? mobileNumber,
    String? alternativeMobileNumber,
    String? profilePhotoPath,
    String? gender,
    String? address,
    String? profession,
    DateTime? joiningDate,
    double? dailyWage,
    double? monthlySalary,
    double? hourlyWage,
    double? overtimeRate,
    double? halfDayRate,
    String? assignedSiteId,
    String? emergencyContact,
    WorkerStatus? status,
    String? username,
    String? password,
  }) {
    return WorkerModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      alternativeMobileNumber:
          alternativeMobileNumber ?? this.alternativeMobileNumber,
      profilePhotoPath: profilePhotoPath ?? this.profilePhotoPath,
      gender: gender ?? this.gender,
      address: address ?? this.address,
      profession: profession ?? this.profession,
      joiningDate: joiningDate ?? this.joiningDate,
      dailyWage: dailyWage ?? this.dailyWage,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      hourlyWage: hourlyWage ?? this.hourlyWage,
      overtimeRate: overtimeRate ?? this.overtimeRate,
      halfDayRate: halfDayRate ?? this.halfDayRate,
      assignedSiteId: assignedSiteId ?? this.assignedSiteId,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      status: status ?? this.status,
      username: username ?? this.username,
      password: password ?? this.password,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'mobile_number': mobileNumber,
        'alternative_mobile_number': alternativeMobileNumber,
        'profile_photo_path': profilePhotoPath,
        'gender': gender,
        'address': address,
        'profession': profession,
        'joining_date': joiningDate.toIso8601String(),
        'daily_wage': dailyWage,
        'monthly_salary': monthlySalary,
        'hourly_wage': hourlyWage,
        'overtime_rate': overtimeRate,
        'half_day_rate': halfDayRate,
        'assigned_site_id': assignedSiteId,
        'emergency_contact': emergencyContact,
        'status': status.name,
        'username': username,
      };

  factory WorkerModel.fromJson(Map<String, dynamic> json) => WorkerModel(
        id: json['id'] as String,
        fullName: json['full_name'] as String,
        mobileNumber: json['mobile_number'] as String,
        alternativeMobileNumber: json['alternative_mobile_number'] as String?,
        profilePhotoPath: json['profile_photo_path'] as String?,
        gender: json['gender'] as String,
        address: json['address'] as String,
        profession: json['profession'] as String,
        joiningDate: DateTime.parse(json['joining_date'] as String),
        dailyWage: (json['daily_wage'] as num).toDouble(),
        monthlySalary: (json['monthly_salary'] as num?)?.toDouble(),
        hourlyWage: (json['hourly_wage'] as num).toDouble(),
        overtimeRate: (json['overtime_rate'] as num).toDouble(),
        halfDayRate: (json['half_day_rate'] as num).toDouble(),
        assignedSiteId: json['assigned_site_id'] as String,
        emergencyContact: json['emergency_contact'] as String,
        status: json['status'] == 'inactive'
            ? WorkerStatus.inactive
            : WorkerStatus.active,
        username: json['username'] as String,
        password: (json['password'] as String?) ?? '',
      );
}
