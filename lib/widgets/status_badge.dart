import 'package:material_ui/material_ui.dart';
import '../core/constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
  });

  factory StatusBadge.fromStatus(String status) {
    final normalized = status.toLowerCase();
    if (normalized.contains('present') ||
        normalized.contains('paid') && !normalized.contains('partially') && !normalized.contains('unpaid') ||
        normalized == 'active' ||
        normalized == 'approved' ||
        normalized == 'completed') {
      return StatusBadge(
        label: status,
        color: AppColors.successGreen,
        backgroundColor: AppColors.successSoft,
      );
    }
    if (normalized.contains('absent') ||
        normalized.contains('reject') ||
        normalized == 'inactive' ||
        normalized == 'cancelled') {
      return StatusBadge(
        label: status,
        color: AppColors.errorRed,
        backgroundColor: AppColors.errorSoft,
      );
    }
    if (normalized.contains('pending') ||
        normalized.contains('half') ||
        normalized.contains('partially') ||
        normalized.contains('on hold') ||
        normalized == 'draft') {
      return StatusBadge(
        label: status,
        color: AppColors.warningAmber,
        backgroundColor: AppColors.warningSoft,
      );
    }
    if (normalized.contains('leave') ||
        normalized.contains('holiday') ||
        normalized.contains('review')) {
      return StatusBadge(
        label: status,
        color: AppColors.purpleAccent,
        backgroundColor: AppColors.purpleSoft,
      );
    }
    if (normalized.contains('finalized') || normalized.contains('ongoing')) {
      return StatusBadge(
        label: status,
        color: AppColors.infoBlue,
        backgroundColor: AppColors.infoSoft,
      );
    }
    return StatusBadge(
      label: status,
      color: AppColors.secondaryNavy,
      backgroundColor: AppColors.background,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
