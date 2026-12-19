import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/attendance_model.dart';
import '../../../models/transaction_model.dart';
import '../../../models/wage_model.dart';
import '../../../models/worker_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/stat_card.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class WorkerProfileScreen extends StatelessWidget {
  final String workerId;

  const WorkerProfileScreen({super.key, required this.workerId});

  @override
  Widget build(BuildContext context) {
    final workerProv = context.watch<WorkerProvider>();
    final siteProv = context.watch<SiteProvider>();
    final attProv = context.watch<AttendanceProvider>();
    final advProv = context.watch<AdvanceProvider>();
    final payrollProv = context.watch<PayrollProvider>();

    final worker = workerProv.getById(workerId);
    if (worker == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Worker Profile')),
        body: const Center(child: Text('Worker not found.')),
      );
    }

    final site = siteProv.getById(worker.assignedSiteId);
    final attendance = attProv.getRecordsForWorker(worker.id);
    final presentDays =
        attendance.where((a) => a.status == AttendanceStatus.present).length;
    final halfDays =
        attendance.where((a) => a.status == AttendanceStatus.halfDay).length;
    final totalEarnedWages = payrollProv
            .getPayrollsForWorker(worker.id)
            .fold<double>(0, (sum, p) => sum + p.earnedWages) +
        (presentDays * worker.dailyWage) +
        (halfDays * worker.halfDayRate);

    final txns = advProv.getTransactions(workerId: worker.id);
    final totalAdvancesPaid = txns
        .where((t) => t.type == TransactionType.advancePaid)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final outstandingAdv = advProv.getOutstandingBalance(worker.id);
    final wageHistory = workerProv.getWageHistory(workerId: worker.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(worker.id),
        actions: [
          IconButton(
            tooltip: 'Edit Worker',
            onPressed: () => context.push('/admin/workers/edit/${worker.id}'),
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Header Profile Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                WorkerAvatar(
                  name: worker.fullName,
                  photoPath: worker.profilePhotoPath,
                  radius: 34,
                  backgroundColor: AppColors.constructionOrange,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              worker.fullName,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                          StatusBadge.fromStatus(worker.status.label),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${worker.id} • ${worker.profession}',
                        style: const TextStyle(
                          color: AppColors.constructionOrange,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${site?.name ?? 'Unassigned'} • ${AppFormatters.currency(worker.dailyWage)}/day',
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.82),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Action Buttons Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/admin/workers/edit/${worker.id}'),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/admin/wages'),
                  icon: const Icon(Icons.currency_rupee_rounded, size: 18),
                  label: const Text('Wages'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: worker.isActive
                        ? AppColors.errorRed
                        : AppColors.successGreen,
                    side: BorderSide(
                      color: worker.isActive
                          ? AppColors.errorRed
                          : AppColors.successGreen,
                    ),
                  ),
                  onPressed: () async {
                    final action = worker.isActive ? 'Deactivate' : 'Activate';
                    final ok = await ConfirmDialog.show(
                      context,
                      title: '$action Worker',
                      message:
                          'Are you sure you want to $action ${worker.fullName} (${worker.id})?',
                      confirmLabel: action,
                      confirmColor: worker.isActive
                          ? AppColors.errorRed
                          : AppColors.successGreen,
                    );
                    if (ok && context.mounted) {
                      workerProv.toggleStatus(worker.id);
                      NotificationService.showSuccess(
                        context,
                        '${worker.fullName} marked as ${worker.isActive ? 'Inactive' : 'Active'}.',
                      );
                    }
                  },
                  icon: Icon(
                    worker.isActive
                        ? Icons.person_off_outlined
                        : Icons.person_outline_rounded,
                    size: 18,
                  ),
                  label: Text(worker.isActive ? 'Deactivate' : 'Activate'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 4 Financial & Attendance KPIs
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.4,
            children: [
              StatCard(
                title: 'Total Attendance',
                value: '$presentDays F / $halfDays H',
                subtitle: '${attendance.length} logged days',
                icon: Icons.fact_check_rounded,
                accentColor: AppColors.successGreen,
              ),
              StatCard(
                title: 'Earned Wages (Est.)',
                value: AppFormatters.compactCurrency(totalEarnedWages),
                subtitle: '${AppFormatters.currency(worker.dailyWage)}/day',
                icon: Icons.payments_rounded,
                accentColor: AppColors.primaryNavy,
              ),
              StatCard(
                title: 'Total Advances Paid',
                value: AppFormatters.currency(totalAdvancesPaid),
                subtitle: 'Disbursed to date',
                icon: Icons.account_balance_wallet_rounded,
                accentColor: AppColors.infoBlue,
              ),
              StatCard(
                title: 'Outstanding Advance',
                value: AppFormatters.currency(outstandingAdv),
                subtitle: outstandingAdv > 0 ? 'Pending recovery' : 'All clear',
                icon: Icons.warning_amber_rounded,
                accentColor: outstandingAdv > 0
                    ? AppColors.errorRed
                    : AppColors.successGreen,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Worker Details Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Worker Details'),
                const SizedBox(height: 10),
                _DetailRow('Mobile Number', worker.mobileNumber),
                if (worker.alternativeMobileNumber != null)
                  _DetailRow('Alt. Mobile', worker.alternativeMobileNumber!),
                _DetailRow('Emergency Contact', worker.emergencyContact),
                _DetailRow('Gender', worker.gender),
                _DetailRow('Address', worker.address),
                _DetailRow('Joining Date', AppFormatters.date(worker.joiningDate)),
                _DetailRow('Current Site', site?.name ?? 'Unassigned'),
                _DetailRow(
                  'Wage Rates',
                  '${AppFormatters.currency(worker.dailyWage)}/day • Half ${AppFormatters.currency(worker.halfDayRate)} • OT ${AppFormatters.currency(worker.overtimeRate)}/hr',
                ),
                _DetailRow('Demo Login', '${worker.username} / ${worker.password}'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Wage History Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Wage Revision History',
                  actionLabel: 'Update Wage',
                  onAction: () => context.push('/admin/wages'),
                ),
                const SizedBox(height: 8),
                ...wageHistory.take(4).map(
                  (wh) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.orangeSoft,
                      child: Icon(
                        Icons.trending_up_rounded,
                        size: 18,
                        color: AppColors.orangeDark,
                      ),
                    ),
                    title: Text(
                      '${AppFormatters.currency(wh.dailyWage)}/day (${wh.wageType.label})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      'Effective ${AppFormatters.date(wh.effectiveDate)} • ${wh.reason}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Payment & Transaction History
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  title: 'Payment & Ledger History',
                  subtitle: 'Advances, repayments, and salary disbursements',
                ),
                const SizedBox(height: 8),
                if (txns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No payment transactions recorded for this worker yet.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...txns.take(10).map((t) {
                    final color = t.isIncomingToWorker
                        ? AppColors.successGreen
                        : AppColors.errorRed;
                    final sign = t.isIncomingToWorker ? '+' : '-';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        t.type.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${t.description}\n${AppFormatters.date(t.date)} • ${t.paymentMethod}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        '$sign${AppFormatters.currency(t.amount)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: color,
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
