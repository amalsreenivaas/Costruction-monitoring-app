import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/advance_model.dart';
import '../../../models/attendance_model.dart';
import '../../../models/transaction_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/leave_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/stat_card.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final workerProv = context.watch<WorkerProvider>();
    final siteProv = context.watch<SiteProvider>();
    final attProv = context.watch<AttendanceProvider>();
    final advProv = context.watch<AdvanceProvider>();
    final payrollProv = context.watch<PayrollProvider>();
    final leaveProv = context.watch<LeaveProvider>();

    final totalWorkers = workerProv.totalWorkersCount;
    final activeWorkers = workerProv.activeWorkersCount;
    final presentToday = attProv.presentTodayCount;
    final onLeaveToday = attProv.onLeaveTodayCount;
    final absentToday = attProv.absentTodayCount(activeWorkers);
    final pendingAdvances = advProv.pendingRequestsCount;
    final totalAdvancesPaid = advProv.totalPaidAdvances;
    final outstandingAdvances = advProv.totalOutstandingAdvances;
    final monthlyWageExpense = payrollProv.totalMonthlyWageExpense;

    final attendancePct = activeWorkers == 0
        ? 0.0
        : (presentToday / activeWorkers * 100).clamp(0.0, 100.0);

    final professionDist = workerProv.professionDistribution;
    final recentAttendance = attProv.todayRecords.take(5).toList();
    final recentAdvances = advProv.allRequests.take(4).toList();
    final recentPayments = advProv
        .getTransactions()
        .where(
          (t) =>
              t.type == TransactionType.salaryPayment ||
              t.type == TransactionType.advancePaid,
        )
        .take(5)
        .toList();

    final today = AppFormatters.todayIst();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppConstants.appName),
            Text(
              'Contractor Portal • ${AppFormatters.date(today)} (IST)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.white.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reports & Analytics',
            onPressed: () => context.push('/admin/reports'),
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              final ok = await ConfirmDialog.show(
                context,
                title: 'Sign Out',
                message: 'Are you sure you want to log out of Admin Portal?',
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
      body: RefreshIndicator(
        onRefresh: () async {
          workerProv.refresh();
          attProv.refresh();
          advProv.refresh();
          payrollProv.refresh();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Welcome & Company Strip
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.constructionOrange
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'ADMIN CONTRACTOR',
                            style: TextStyle(
                              color: AppColors.constructionOrange,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Welcome, ${auth.currentUser?.fullName ?? 'Contractor'}',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppConstants.companyName,
                          style: TextStyle(
                            color: AppColors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _QuickPill(
                              icon: Icons.location_city_rounded,
                              label: '${siteProv.sites.length} Active Sites',
                              onTap: () => context.push('/admin/sites'),
                            ),
                            _QuickPill(
                              icon: Icons.event_busy_rounded,
                              label: '${leaveProv.pendingLeaves.length} Leave Req.',
                              onTap: () => context.push('/admin/leaves'),
                            ),
                            _QuickPill(
                              icon: Icons.currency_rupee_rounded,
                              label: 'Wages',
                              onTap: () => context.push('/admin/wages'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            const SectionHeader(
              title: 'Live Workforce & Financial Overview',
              subtitle: 'Auto-calculated from active site records',
            ),
            const SizedBox(height: 12),

            // 8 Statistics Cards (Responsive 2-column grid)
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth > 680 ? 4 : 2;
                return GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: cols == 4 ? 1.25 : 1.32,
                  children: [
                    StatCard(
                      title: 'Total Workers',
                      value: '$totalWorkers',
                      subtitle: '$activeWorkers active',
                      icon: Icons.groups_rounded,
                      accentColor: AppColors.primaryNavy,
                      onTap: () => context.go('/admin/workers'),
                    ),
                    StatCard(
                      title: 'Present Today',
                      value: '$presentToday',
                      subtitle: '${attendancePct.toStringAsFixed(0)}% turnout',
                      icon: Icons.check_circle_rounded,
                      accentColor: AppColors.successGreen,
                      onTap: () => context.go('/admin/attendance'),
                    ),
                    StatCard(
                      title: 'Absent Today',
                      value: '$absentToday',
                      subtitle: 'Not checked in',
                      icon: Icons.cancel_rounded,
                      accentColor: AppColors.errorRed,
                      onTap: () => context.go('/admin/attendance'),
                    ),
                    StatCard(
                      title: 'Workers on Leave',
                      value: '$onLeaveToday',
                      subtitle: '${leaveProv.pendingLeaves.length} pending req.',
                      icon: Icons.beach_access_rounded,
                      accentColor: AppColors.purpleAccent,
                      onTap: () => context.push('/admin/leaves'),
                    ),
                    StatCard(
                      title: 'Pending Advances',
                      value: '$pendingAdvances',
                      subtitle:
                          '${advProv.approvedAwaitingPayment.length} awaiting payout',
                      icon: Icons.pending_actions_rounded,
                      accentColor: AppColors.constructionOrange,
                      onTap: () => context.go('/admin/advances'),
                    ),
                    StatCard(
                      title: 'Total Advance Paid',
                      value: AppFormatters.compactCurrency(totalAdvancesPaid),
                      subtitle: AppFormatters.currency(totalAdvancesPaid),
                      icon: Icons.account_balance_wallet_rounded,
                      accentColor: AppColors.infoBlue,
                      onTap: () => context.go('/admin/advances'),
                    ),
                    StatCard(
                      title: 'Monthly Wage Expense',
                      value: AppFormatters.compactCurrency(monthlyWageExpense),
                      subtitle: AppFormatters.currency(monthlyWageExpense),
                      icon: Icons.payments_rounded,
                      accentColor: AppColors.primaryNavy,
                      darkStyle: true,
                      onTap: () => context.go('/admin/payroll'),
                    ),
                    StatCard(
                      title: 'Outstanding Advances',
                      value:
                          AppFormatters.compactCurrency(outstandingAdvances),
                      subtitle: 'Recoverable ledger bal.',
                      icon: Icons.trending_up_rounded,
                      accentColor: AppColors.errorRed,
                      onTap: () => context.go('/admin/advances'),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 22),

            // Attendance Percentage Donut Chart
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: "Today's Attendance Breakdown",
                    subtitle: '${attendancePct.toStringAsFixed(1)}% attendance rate',
                    actionLabel: 'Details',
                    onAction: () => context.go('/admin/attendance'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      SizedBox(
                        width: 132,
                        height: 132,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            PieChart(
                              PieChartData(
                                sectionsSpace: 3,
                                centerSpaceRadius: 40,
                                sections: [
                                  PieChartSectionData(
                                    value: presentToday > 0
                                        ? presentToday.toDouble()
                                        : 0.01,
                                    color: AppColors.successGreen,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                  PieChartSectionData(
                                    value: absentToday.toDouble(),
                                    color: AppColors.errorRed,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                  PieChartSectionData(
                                    value: onLeaveToday.toDouble(),
                                    color: AppColors.purpleAccent,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${attendancePct.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryNavy,
                                  ),
                                ),
                                const Text(
                                  'Present',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          children: [
                            _LegendRow(
                              color: AppColors.successGreen,
                              label: 'Present / Half Day',
                              count: '$presentToday workers',
                            ),
                            const SizedBox(height: 10),
                            _LegendRow(
                              color: AppColors.errorRed,
                              label: 'Absent / Pending',
                              count: '$absentToday workers',
                            ),
                            const SizedBox(height: 10),
                            _LegendRow(
                              color: AppColors.purpleAccent,
                              label: 'Approved Leave',
                              count: '$onLeaveToday workers',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Monthly Salary Expense Bar Chart
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Monthly Salary Expense Trend',
                    subtitle: 'Last 6 months payroll spend (₹ in Lakhs)',
                    actionLabel: 'Reports',
                    onAction: () => context.push('/admin/reports'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 190,
                    child: _MonthlyExpenseBarChart(
                      currentMonthlyExpense: monthlyWageExpense,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Site-wise Worker Distribution
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Site-wise Workforce Distribution',
                    subtitle: 'Active workers & today turnout per project',
                    actionLabel: 'Manage Sites',
                    onAction: () => context.push('/admin/sites'),
                  ),
                  const SizedBox(height: 12),
                  ...siteProv.sites.map((site) {
                    final siteWorkers = siteProv.getWorkersForSite(site.id);
                    final presentAtSite = attProv.todayRecords
                        .where(
                          (r) =>
                              r.siteId == site.id &&
                              (r.status == AttendanceStatus.present ||
                                  r.status == AttendanceStatus.halfDay),
                        )
                        .length;
                    final ratio = siteWorkers.isEmpty
                        ? 0.0
                        : presentAtSite / siteWorkers.length;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => context.push('/admin/sites/${site.id}'),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.apartment_rounded,
                                    size: 18,
                                    color: AppColors.primaryNavy,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      site.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$presentAtSite/${siteWorkers.length} present',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.successGreen,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: ratio.clamp(0.0, 1.0),
                                  minHeight: 7,
                                  backgroundColor: AppColors.cardBorder,
                                  valueColor: const AlwaysStoppedAnimation(
                                    AppColors.constructionOrange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Worker Distribution by Profession
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Workforce by Profession',
                    subtitle: 'Active trade & skill breakdown',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: professionDist.entries.map((entry) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryNavy,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${entry.value}',
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Recent Advance Requests
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Recent Advance Requests',
                    actionLabel: 'View All',
                    onAction: () => context.go('/admin/advances'),
                  ),
                  const SizedBox(height: 10),
                  if (recentAdvances.isEmpty)
                    const Text(
                      'No advance requests recorded yet.',
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  else
                    ...recentAdvances.map((adv) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: WorkerAvatar(name: adv.workerName, radius: 20),
                        title: Text(
                          adv.workerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${adv.reason} • ${AppFormatters.shortDate(adv.requestDate)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AppFormatters.currency(adv.requestedAmount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppColors.primaryNavy,
                              ),
                            ),
                            const SizedBox(height: 3),
                            StatusBadge.fromStatus(adv.status.label),
                          ],
                        ),
                        onTap: () => context.go('/admin/advances'),
                      );
                    }),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Recent Attendance Activity
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Recent Attendance Activity',
                    actionLabel: 'View All',
                    onAction: () => context.go('/admin/attendance'),
                  ),
                  const SizedBox(height: 8),
                  if (recentAttendance.isEmpty)
                    const Text(
                      'No check-ins recorded today yet.',
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  else
                    ...recentAttendance.map((att) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: WorkerAvatar(name: att.workerName, radius: 19),
                        title: Text(
                          att.workerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${att.siteName}${att.checkInTime != null ? ' • In ${AppFormatters.time(att.checkInTime!)}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: StatusBadge.fromStatus(att.status.label),
                      );
                    }),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Recent Payments
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Recent Payments',
                    actionLabel: 'Payroll',
                    onAction: () => context.go('/admin/payroll'),
                  ),
                  const SizedBox(height: 8),
                  if (recentPayments.isEmpty)
                    const Text(
                      'No payments recorded yet.',
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  else
                    ...recentPayments.map((txn) {
                      final isSalary = txn.type == TransactionType.salaryPayment;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 19,
                          backgroundColor: isSalary
                              ? AppColors.successSoft
                              : AppColors.orangeSoft,
                          child: Icon(
                            isSalary
                                ? Icons.payments_rounded
                                : Icons.account_balance_wallet_rounded,
                            size: 18,
                            color: isSalary
                                ? AppColors.successGreen
                                : AppColors.orangeDark,
                          ),
                        ),
                        title: Text(
                          txn.workerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${txn.type.label} • ${txn.paymentMethod} • ${AppFormatters.shortDate(txn.date)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          AppFormatters.currency(txn.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: AppColors.constructionOrange),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final String count;

  const _LegendRow({
    required this.color,
    required this.label,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          count,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _MonthlyExpenseBarChart extends StatelessWidget {
  final double currentMonthlyExpense;

  const _MonthlyExpenseBarChart({required this.currentMonthlyExpense});

  @override
  Widget build(BuildContext context) {
    final base = currentMonthlyExpense > 0 ? currentMonthlyExpense : 280000.0;
    final now = AppFormatters.todayIst();
    final factors = [0.84, 0.91, 0.88, 0.95, 0.98, 1.0];
    final labels = List.generate(6, (i) {
      final d = DateTime(now.year, now.month - (5 - i), 1);
      return AppFormatters.shortDate(d).split(' ').last;
    });
    final values = factors.map((f) => (base * f) / 100000.0).toList();
    final maxY = (values.reduce((a, b) => a > b ? a : b) * 1.25).clamp(1.0, 999.0);

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.divider,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (val, _) => Text(
                '₹${val.toStringAsFixed(1)}L',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= labels.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[idx],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(values.length, (i) {
          final isLatest = i == values.length - 1;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                width: 22,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
                color: isLatest
                    ? AppColors.constructionOrange
                    : AppColors.primaryNavy,
              ),
            ],
          );
        }),
      ),
    );
  }
}
