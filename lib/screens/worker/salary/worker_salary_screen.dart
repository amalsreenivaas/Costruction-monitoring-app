import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/payroll_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/status_badge.dart';

class WorkerSalaryScreen extends StatelessWidget {
  const WorkerSalaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final workerId = context.watch<AuthProvider>().currentUser?.workerId ?? '';
    final worker = context.watch<WorkerProvider>().getById(workerId);
    final attProv = context.watch<AttendanceProvider>();
    final advProv = context.watch<AdvanceProvider>();
    final payrollProv = context.watch<PayrollProvider>();

    if (worker == null) {
      return const Scaffold(body: Center(child: Text('Worker not found.')));
    }

    final today = AppFormatters.todayIst();
    final monthSummary =
        attProv.getMonthlySummaryForWorker(worker.id, today.year, today.month);
    final fullDays = monthSummary['fullDays'] as int;
    final halfDays = monthSummary['halfDays'] as int;
    final otHours = monthSummary['overtimeHours'] as double;

    final fullWages = fullDays * worker.dailyWage;
    final halfWages = halfDays * worker.halfDayRate;
    final otWages = otHours * worker.overtimeRate;
    final totalEarnings = fullWages + halfWages + otWages;
    final advBalance = advProv.getOutstandingBalance(worker.id);
    final estimatedNet =
        (totalEarnings - advBalance).clamp(0.0, double.infinity);

    final payrolls = payrollProv.getPayrollsForWorker(worker.id);

    return Scaffold(
      appBar: AppBar(title: const Text('My Salary & Payslips')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Current Month Live Wage Summary
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${AppFormatters.monthYear(today.year, today.month)} (Running Estimate)',
                  style: const TextStyle(
                    color: AppColors.constructionOrange,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.currency(estimatedNet),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Estimated Net Payable (after ${AppFormatters.currency(advBalance)} advance balance)',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _LineItem(
                        'Daily Wage Rate',
                        '${AppFormatters.currency(worker.dailyWage)}/day',
                      ),
                      _LineItem(
                        'Full Working Days ($fullDays)',
                        AppFormatters.currency(fullWages),
                      ),
                      _LineItem(
                        'Half Working Days ($halfDays)',
                        AppFormatters.currency(halfWages),
                      ),
                      _LineItem(
                        'Overtime (${otHours.toStringAsFixed(1)} hrs)',
                        AppFormatters.currency(otWages),
                      ),
                      const Divider(color: Colors.white24),
                      _LineItem(
                        'Total Earnings So Far',
                        AppFormatters.currency(totalEarnings),
                        bold: true,
                      ),
                      _LineItem(
                        'Advances to Adjust',
                        '-${AppFormatters.currency(advBalance)}',
                        valueColor: AppColors.constructionOrange,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SectionHeader(
            title: 'Monthly Salary History (${payrolls.length})',
            subtitle: 'Tap any payslip to view or download PDF',
          ),
          const SizedBox(height: 10),

          if (payrolls.isEmpty)
            const EmptyState(
              icon: Icons.payments_outlined,
              title: 'No Generated Payslips Yet',
              message:
                  'Once your contractor generates salary for a period, it will appear here.',
            )
          else
            ...payrolls.map((p) {
              final period = p.periodType == PayrollPeriodType.monthly
                  ? AppFormatters.monthYear(p.year, p.month)
                  : '${AppFormatters.shortDate(p.periodStart)} - ${AppFormatters.shortDate(p.periodEnd)}';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            period,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          StatusBadge.fromStatus(p.status.label),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${p.fullDays} Full Days • ${p.halfDays} Half Days • ${p.overtimeHours.toStringAsFixed(1)}h OT',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _DarkRow('Total Earnings', AppFormatters.currency(p.totalEarnings)),
                      _DarkRow(
                        'Advances & Deductions',
                        '-${AppFormatters.currency(p.totalDeductions)}',
                        color: AppColors.errorRed,
                      ),
                      _DarkRow(
                        'Net Payable',
                        AppFormatters.currency(p.netPayable),
                        bold: true,
                      ),
                      _DarkRow(
                        'Amount Paid',
                        AppFormatters.currency(p.amountPaid),
                        color: AppColors.successGreen,
                        bold: true,
                      ),
                      _DarkRow(
                        'Remaining Balance',
                        AppFormatters.currency(p.remainingPayable),
                        color: p.remainingPayable > 0
                            ? AppColors.errorRed
                            : AppColors.successGreen,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/payslip/${p.id}'),
                          icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                          label: const Text('View / Download PDF Payslip'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _LineItem extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color valueColor;

  const _LineItem(
    this.label,
    this.value, {
    this.bold = false,
    this.valueColor = AppColors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.white.withValues(alpha: bold ? 1.0 : 0.8),
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color color;

  const _DarkRow(
    this.label,
    this.value, {
    this.bold = false,
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
