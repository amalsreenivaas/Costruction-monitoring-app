class AppConstants {
  AppConstants._();

  static const String appName = 'BuildTrack';
  static const String appTagline = 'Construction Workforce & Wage Management';
  static const String companyName = 'Apex BuildTech Contractors Pvt. Ltd.';
  static const String companyAddress = 'Plot 42, Industrial Estate, Pune, Maharashtra 411019';
  static const String companyPhone = '+91 98201 44500';
  static const String companyGstin = '27AABCA8492K1Z5';
  static const String timezoneName = 'Asia/Kolkata';
  static const Duration istOffset = Duration(hours: 5, minutes: 30);

  // Demo credentials
  static const String demoAdminUsername = 'admin';
  static const String demoAdminPassword = 'admin123';
  static const String demoWorkerUsername = 'worker';
  static const String demoWorkerPassword = 'worker123';

  static const List<String> professions = [
    'Plumber',
    'Electrician',
    'Mason',
    'Carpenter',
    'Painter',
    'Helper',
    'Welder',
    'Other',
  ];

  static const List<String> genders = [
    'Male',
    'Female',
    'Other',
  ];

  static const List<String> leaveTypes = [
    'Casual Leave',
    'Sick Leave',
    'Emergency Leave',
    'Festival Leave',
    'Unpaid Leave',
  ];

  static const List<String> paymentMethods = [
    'Cash',
    'Bank Transfer',
    'UPI',
  ];

  static const Map<String, double> defaultDailyWages = {
    'Plumber': 800,
    'Mason': 900,
    'Electrician': 1000,
    'Carpenter': 850,
    'Helper': 600,
    'Painter': 750,
    'Welder': 950,
    'Other': 650,
  };
}
