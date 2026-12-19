import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/leave_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';

class AdminMoreScreen extends StatelessWidget {
  const AdminMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sitesCount = context.watch<SiteProvider>().sites.length;
    final pendingLeaves = context.watch<LeaveProvider>().pendingLeaves.length;
    final pendingCorrections =
        context.watch<AttendanceProvider>().pendingCorrectionRequestsCount;

    return Scaffold(
      appBar: AppBar(title: const Text('More Modules & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            color: AppColors.primaryNavy,
            borderColor: AppColors.secondaryNavy,
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.constructionOrange,
                  child: Icon(
                    Icons.admin_panel_settings_rounded,
                    color: AppColors.primaryNavy,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.currentUser?.fullName ?? 'Contractor Admin',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        AppConstants.companyName,
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.78),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Role: Admin • ${AppConstants.timezoneName}',
                        style: const TextStyle(
                          color: AppColors.constructionOrange,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          _MenuTile(
            icon: Icons.apartment_rounded,
            color: AppColors.primaryNavy,
            title: 'Construction Sites',
            subtitle: '$sitesCount active sites • Assign & transfer workers',
            onTap: () => context.push('/admin/sites'),
          ),
          const SizedBox(height: 10),
          _MenuTile(
            icon: Icons.currency_rupee_rounded,
            color: AppColors.constructionOrange,
            title: 'Wage Management',
            subtitle: 'Set daily, monthly, hourly, OT & half-day rates',
            onTap: () => context.push('/admin/wages'),
          ),
          const SizedBox(height: 10),
          _MenuTile(
            icon: Icons.event_busy_rounded,
            color: AppColors.purpleAccent,
            title: 'Leave Management',
            subtitle: '$pendingLeaves pending worker leave requests',
            badgeCount: pendingLeaves,
            onTap: () => context.push('/admin/leaves'),
          ),
          const SizedBox(height: 10),
          _MenuTile(
            icon: Icons.analytics_rounded,
            color: AppColors.infoBlue,
            title: 'Reports & Analytics',
            subtitle: 'Attendance, wages, advances, site expenses • PDF & CSV',
            onTap: () => context.push('/admin/reports'),
          ),
          const SizedBox(height: 10),
          _MenuTile(
            icon: Icons.history_edu_rounded,
            color: AppColors.successGreen,
            title: 'Attendance Audit & Corrections',
            subtitle: 'Review worker requests & view correction trail',
            badgeCount: pendingCorrections,
            onTap: () => context.push('/admin/attendance/audit'),
          ),

          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'System & Backend Architecture Status',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mode: Local In-Memory Demo (Shared across Admin & Worker)',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Future API Target: ${ApiConfig.baseUrl} (Django REST Framework + PostgreSQL + JWT)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorRed,
                side: const BorderSide(color: AppColors.errorRed),
              ),
              onPressed: () async {
                final ok = await ConfirmDialog.show(
                  context,
                  title: 'Sign Out',
                  message:
                      'Log out of Admin Portal? You can log in as Worker to test live shared data.',
                  confirmLabel: 'Logout',
                  confirmColor: AppColors.errorRed,
                  icon: Icons.logout_rounded,
                );
                if (ok && context.mounted) {
                  await context.read<AuthProvider>().logout();
                  if (context.mounted) context.go('/login');
                }
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out / Switch Role'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (badgeCount > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.errorRed,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
