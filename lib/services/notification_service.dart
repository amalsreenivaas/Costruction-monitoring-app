import 'package:material_ui/material_ui.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';

class AppNotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final String targetRole; // 'admin', 'worker', or 'all'
  final bool isRead;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.targetRole = 'all',
    this.isRead = false,
  });
}

class NotificationService {
  final List<AppNotificationItem> _items = [];

  List<AppNotificationItem> getNotifications(String role) {
    return _items
        .where((n) => n.targetRole == 'all' || n.targetRole == role)
        .toList();
  }

  void push({
    required String title,
    required String message,
    String targetRole = 'all',
  }) {
    _items.insert(
      0,
      AppNotificationItem(
        id: 'NTF-${_items.length + 1}',
        title: title,
        message: message,
        timestamp: AppFormatters.nowIst(),
        targetRole: targetRole,
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: AppColors.successGreen,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  static void showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: AppColors.errorRed,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  static void showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.info_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: AppColors.primaryNavy,
          duration: const Duration(seconds: 3),
        ),
      );
  }
}
