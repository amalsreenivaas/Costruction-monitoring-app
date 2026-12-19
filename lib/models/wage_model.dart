enum WageType {
  daily,
  monthly,
  hourly,
}

extension WageTypeX on WageType {
  String get label {
    switch (this) {
      case WageType.daily:
        return 'Daily Wage';
      case WageType.monthly:
        return 'Monthly Salary';
      case WageType.hourly:
        return 'Hourly Wage';
    }
  }
}

class WageHistoryModel {
  final String id;
  final String workerId;
  final String workerName;
  final WageType wageType;
  final double dailyWage;
  final double? monthlySalary;
  final double hourlyWage;
  final double overtimeRate;
  final double halfDayRate;
  final DateTime effectiveDate;
  final String changedBy;
  final String reason;

  const WageHistoryModel({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.wageType,
    required this.dailyWage,
    this.monthlySalary,
    required this.hourlyWage,
    required this.overtimeRate,
    required this.halfDayRate,
    required this.effectiveDate,
    required this.changedBy,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker_id': workerId,
        'worker_name': workerName,
        'wage_type': wageType.name,
        'daily_wage': dailyWage,
        'monthly_salary': monthlySalary,
        'hourly_wage': hourlyWage,
        'overtime_rate': overtimeRate,
        'half_day_rate': halfDayRate,
        'effective_date': effectiveDate.toIso8601String(),
        'changed_by': changedBy,
        'reason': reason,
      };

  factory WageHistoryModel.fromJson(Map<String, dynamic> json) =>
      WageHistoryModel(
        id: json['id'] as String,
        workerId: json['worker_id'] as String,
        workerName: json['worker_name'] as String,
        wageType: WageType.values.firstWhere(
          (e) => e.name == json['wage_type'],
          orElse: () => WageType.daily,
        ),
        dailyWage: (json['daily_wage'] as num).toDouble(),
        monthlySalary: (json['monthly_salary'] as num?)?.toDouble(),
        hourlyWage: (json['hourly_wage'] as num).toDouble(),
        overtimeRate: (json['overtime_rate'] as num).toDouble(),
        halfDayRate: (json['half_day_rate'] as num).toDouble(),
        effectiveDate: DateTime.parse(json['effective_date'] as String),
        changedBy: json['changed_by'] as String,
        reason: json['reason'] as String,
      );
}
