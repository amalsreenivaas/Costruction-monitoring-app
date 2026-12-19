import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimalFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _shortDateFormat = DateFormat('dd MMM');
  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _timeFormat = DateFormat('hh:mm a');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');
  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');

  /// Returns current date/time in Asia/Kolkata (IST, UTC+05:30).
  static DateTime nowIst() {
    final utcNow = DateTime.now().toUtc();
    final ist = utcNow.add(AppConstants.istOffset);
    return DateTime(
      ist.year,
      ist.month,
      ist.day,
      ist.hour,
      ist.minute,
      ist.second,
    );
  }

  static DateTime todayIst() {
    final n = nowIst();
    return DateTime(n.year, n.month, n.day);
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String currency(double amount, {bool showDecimals = false}) {
    final hasFraction = (amount - amount.truncateToDouble()).abs() > 0.005;
    if (showDecimals || hasFraction) {
      return _inrDecimalFormat.format(amount);
    }
    return _inrFormat.format(amount);
  }

  static String currencySigned(double amount) {
    final sign = amount >= 0 ? '+' : '-';
    return '$sign${currency(amount.abs())}';
  }

  static String compactCurrency(double amount) {
    final abs = amount.abs();
    final prefix = amount < 0 ? '-₹' : '₹';
    if (abs >= 10000000) {
      return '$prefix${(abs / 10000000).toStringAsFixed(1)}Cr';
    }
    if (abs >= 100000) {
      return '$prefix${(abs / 100000).toStringAsFixed(1)}L';
    }
    if (abs >= 1000) {
      return '$prefix${(abs / 1000).toStringAsFixed(1)}K';
    }
    return currency(amount);
  }

  static String date(DateTime d) => _dateFormat.format(d);
  static String shortDate(DateTime d) => _shortDateFormat.format(d);
  static String dateTime(DateTime d) => _dateTimeFormat.format(d);
  static String time(DateTime d) => _timeFormat.format(d);
  static String monthYear(int year, int month) =>
      _monthYearFormat.format(DateTime(year, month, 1));
  static String isoDate(DateTime d) => _isoDateFormat.format(d);

  static String hours(double h) {
    if (h <= 0) return '0 hrs';
    final whole = h.floor();
    final mins = ((h - whole) * 60).round();
    if (mins == 0) return '${whole}h';
    return '${whole}h ${mins}m';
  }
}
