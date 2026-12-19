import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/advance_model.dart';
import '../../../models/attendance_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/stat_card.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class WorkerDashboardScreen extends StatelessWidget {
  const WorkerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final workerId = auth.currentUser?.workerId ?? '';
    final worker = context.watch<WorkerProvider>().getById(workerId);

    if (worker == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppConstants.appName)),
        body: const Center(child: Text('Worker profile unavailable.')),
      );
    }

    final site = context.watch<SiteProvider>().getById(worker.assignedSiteId);
    final attProv = context.watch<AttendanceProvider>();
    final advProv = context.watch<AdvanceProvider>();
    final payrollProv = context.watch<PayrollProvider>();

    final today = AppFormatters.todayIst();
    final todayRec = attProv.getTodayForWorker(worker.id);
    final monthSummary =
        attProv.getMonthlySummaryForWorker(worker.id, today.year, today.month);
    final fullDays = monthSummary['fullDays'] as int;
    final halfDays = monthSummary['halfDays'] as int;
    final otHours = monthSummary['overtimeHours'] as double;

    final estimatedEarned = (fullDays * worker.dailyWage) +
        (halfDays * worker.halfDayRate) +
        (otHours * worker.overtimeRate);

    final advBalance = advProv.getOutstandingBalance(worker.id);
    final workerAdvReqs = advProv.getRequestsForWorker(worker.id);
    final pendingAdvCount =
        workerAdvReqs.where((r) => r.status == AdvanceStatus.pending).length;

    final payrolls = payrollProv.getPayrollsForWorker(worker.id);
    final latestPayroll = payrolls.isNotEmpty ? payrolls.first : null;

    final isCheckedIn = todayRec?.checkInTime != null;
    final isCheckedOut = todayRec?.checkOutTime != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Transactions',
            onPressed: () => context.push('/worker/transactions'),
            icon: const Icon(Icons.receipt_long_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              final ok = await ConfirmDialog.show(
                context,
                title: 'Sign Out',
                message: 'Are you sure you want to log out?',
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
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Welcome Worker Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                WorkerAvatar(
                  name: worker.fullName,
                  photoPath: worker.profilePhotoPath,
                  radius: 32,
                  backgroundColor: AppColors.constructionOrange,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, ${worker.fullName}',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${worker.id} • ${worker.profession}',
                        style: const TextStyle(
                          color: AppColors.constructionOrange,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              site?.name ?? 'Assigned Site',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.white.withValues(alpha: 0.82),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Daily Wage: ${AppFormatters.currency(worker.dailyWage)}/day',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Today's Attendance & Large Check-In / Check-Out Action Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Today's Attendance",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${AppFormatters.date(today)} (IST)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge.fromStatus(
                      todayRec?.status.label ?? 'Not Checked In',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _TimeBlock(
                        'Check In',
                        todayRec?.checkInTime != null
                            ? AppFormatters.time(todayRec!.checkInTime!)
                            : '--:--',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TimeBlock(
                        'Check Out',
                        todayRec?.checkOutTime != null
                            ? AppFormatters.time(todayRec!.checkOutTime!)
                            : '--:--',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TimeBlock(
                        'Working Hrs',
                        AppFormatters.hours(todayRec?.totalWorkingHours ?? 0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: isCheckedIn
                              ? null
                              : () {
                                  try {
                                    final rec = attProv.checkIn(worker.id);
                                    NotificationService.showSuccess(
                                      context,
                                      'Checked In at ${AppFormatters.time(rec.checkInTime!)} (${rec.siteName})',
                                    );
                                  } catch (e) {
                                    NotificationService.showError(
                                      context,
                                      e.toString().replaceFirst('Exception: ', ''),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.successGreen,
                          ),
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Check In'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: (!isCheckedIn || isCheckedOut)
                              ? null
                              : () {
                                  try {
                                    final rec = attProv.checkOut(worker.id);
                                    NotificationService.showSuccess(
                                      context,
                                      'Checked Out! Total working time: ${AppFormatters.hours(rec.totalWorkingHours)}',
                                    );
                                  } catch (e) {
                                    NotificationService.showError(
                                      context,
                                      e.toString().replaceFirst('Exception: ', ''),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.constructionOrange,
                            foregroundColor: AppColors.primaryNavy,
                          ),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Check Out'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Summary Statistics Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.32,
            children: [
              StatCard(
                title: 'This Month Attendance',
                value: '$fullDays Full / $halfDays Half',
                subtitle: '${otHours.toStringAsFixed(1)}h overtime',
                icon: Icons.calendar_month_rounded,
                accentColor: AppColors.successGreen,
                onTap: () => context.go('/worker/attendance'),
              ),
              StatCard(
                title: 'Earned Wages (Est.)',
                value: AppFormatters.currency(estimatedEarned),
                subtitle: AppFormatters.monthYear(today.year, today.month),
                icon: Icons.currency_rupee_rounded,
                accentColor: AppColors.primaryNavy,
                darkStyle: true,
                onTap: () => context.go('/worker/salary'),
              ),
              StatCard(
                title: 'Advance Balance',
                value: AppFormatters.currency(advBalance),
                subtitle: '$pendingAdvCount pending request(s)',
                icon: Icons.account_balance_wallet_rounded,
                accentColor: advBalance > 0
                    ? AppColors.errorRed
                    : AppColors.successGreen,
                onTap: () => context.go('/worker/advances'),
              ),
              StatCard(
                title: 'Latest Salary Paid',
                value: latestPayroll != null
                    ? AppFormatters.currency(latestPayroll.amountPaid)
                    : '₹0',
                subtitle: latestPayroll != null
                    ? AppFormatters.monthYear(
                        latestPayroll.year,
                        latestPayroll.month,
                      )
                    : 'No payslip yet',
                icon: Icons.payments_rounded,
                accentColor: AppColors.infoBlue,
                onTap: () => context.go('/worker/salary'),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),

          // Large Touch-Friendly Quick Action Buttons
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.35,
            children: [
              _QuickActionTile(
                icon: Icons.request_quote_rounded,
                label: 'Request Advance',
                color: AppColors.constructionOrange,
                onTap: () => context.go('/worker/advances'),
              ),
              _QuickActionTile(
                icon: Icons.payments_rounded,
                label: 'My Salary',
                color: AppColors.primaryNavy,
                onTap: () => context.go('/worker/salary'),
              ),
              _QuickActionTile(
                icon: Icons.history_rounded,
                label: 'Attendance History',
                color: AppColors.successGreen,
                onTap: () => context.go('/worker/attendance'),
              ),
              _QuickActionTile(
                icon: Icons.receipt_long_rounded,
                label: 'Transactions',
                color: AppColors.infoBlue,
                onTap: () => context.push('/worker/transactions'),
              ),
              _QuickActionTile(
                icon: Icons.beach_access_rounded,
                label: 'Apply Leave',
                color: AppColors.purpleAccent,
                onTap: () => context.push('/worker/leaves'),
              ),
              _QuickActionTile(
                icon: Icons.person_rounded,
                label: 'My Profile',
                color: AppColors.secondaryNavy,
                onTap: () => context.go('/worker/profile'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  final String label;
  final String value;

  const _TimeBlock(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
