import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/payroll_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class AdminPayrollScreen extends StatefulWidget {
  const AdminPayrollScreen({super.key});

  @override
  State<AdminPayrollScreen> createState() => _AdminPayrollScreenState();
}

class _AdminPayrollScreenState extends State<AdminPayrollScreen> {
  String _statusFilter = 'All';
  late int _selectedMonth;
  late int _selectedYear;
  bool _showAllMonths = true;

  @override
  void initState() {
    super.initState();
    final today = AppFormatters.todayIst();
    _selectedMonth = today.month;
    _selectedYear = today.year;
  }

  @override
  Widget build(BuildContext context) {
    final payrollProv = context.watch<PayrollProvider>();
    final allPayrolls = payrollProv.allPayrolls;

    final filtered = allPayrolls.where((p) {
      final matchMonth = _showAllMonths ||
          (p.month == _selectedMonth && p.year == _selectedYear);
      final matchStatus =
          _statusFilter == 'All' || p.status.label == _statusFilter;
      return matchMonth && matchStatus;
    }).toList();

    final totalNet = filtered.fold<double>(0, (s, p) => s + p.netPayable);
    final totalPaid = filtered.fold<double>(0, (s, p) => s + p.amountPaid);
    final totalRemaining =
        filtered.fold<double>(0, (s, p) => s + p.remainingPayable);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payroll & Salary'),
        actions: [
          IconButton(
            tooltip: 'Wage Rates',
            onPressed: () => context.push('/admin/wages'),
            icon: const Icon(Icons.currency_rupee_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGeneratePayrollSheet(),
        icon: const Icon(Icons.calculate_rounded),
        label: const Text(
          'Generate Salary',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                // Financial Summary Strip
                Row(
                  children: [
                    _PayStat('Net Payable', totalNet, AppColors.primaryNavy),
                    const SizedBox(width: 8),
                    _PayStat('Paid', totalPaid, AppColors.successGreen),
                    const SizedBox(width: 8),
                    _PayStat('Balance Due', totalRemaining, AppColors.errorRed),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilterChip(
                      label: Text(
                        _showAllMonths
                            ? 'All Periods'
                            : AppFormatters.monthYear(
                                _selectedYear,
                                _selectedMonth,
                              ),
                      ),
                      selected: !_showAllMonths,
                      onSelected: (_) =>
                          setState(() => _showAllMonths = !_showAllMonths),
                    ),
                    if (!_showAllMonths) ...[
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() {
                            final prev =
                                DateTime(_selectedYear, _selectedMonth - 1, 1);
                            _selectedYear = prev.year;
                            _selectedMonth = prev.month;
                          });
                        },
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() {
                            final next =
                                DateTime(_selectedYear, _selectedMonth + 1, 1);
                            _selectedYear = next.year;
                            _selectedMonth = next.month;
                          });
                        },
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'All',
                      ...PayrollStatus.values.map((s) => s.label),
                    ].map((status) {
                      final selected = _statusFilter == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            status,
                            style: TextStyle(
                              fontSize: 12,
                              color: selected
                                  ? AppColors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          selected: selected,
                          selectedColor: AppColors.primaryNavy,
                          onSelected: (_) =>
                              setState(() => _statusFilter = status),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.payments_outlined,
                    title: 'No Payroll Records',
                    message:
                        'Generate monthly or weekly payroll for your construction workers.',
                    actionLabel: 'Generate Salary',
                    onAction: _showGeneratePayrollSheet,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final p = filtered[index];
                      final periodLabel =
                          p.periodType == PayrollPeriodType.monthly
                              ? AppFormatters.monthYear(p.year, p.month)
                              : 'Weekly (${AppFormatters.shortDate(p.periodStart)} - ${AppFormatters.shortDate(p.periodEnd)})';

                      return AppCard(
                        onTap: () => context.push('/admin/payroll/${p.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                WorkerAvatar(name: p.workerName, radius: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.workerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        '${p.profession} • $periodLabel',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge.fromStatus(p.status.label),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _MiniField(
                                    'Earned',
                                    AppFormatters.currency(p.earnedWages),
                                  ),
                                  _MiniField(
                                    'Adv. Ded.',
                                    AppFormatters.currency(p.advancesDeducted),
                                    color: AppColors.warningAmber,
                                  ),
                                  _MiniField(
                                    'Net Pay',
                                    AppFormatters.currency(p.netPayable),
                                    color: AppColors.primaryNavy,
                                  ),
                                  _MiniField(
                                    'Due',
                                    AppFormatters.currency(p.remainingPayable),
                                    color: p.remainingPayable > 0
                                        ? AppColors.errorRed
                                        : AppColors.successGreen,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${p.fullDays} Full • ${p.halfDays} Half • ${p.overtimeHours.toStringAsFixed(1)}h OT',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Review & Payslip',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryNavy,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: AppColors.primaryNavy,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showGeneratePayrollSheet() {
    final workers = context.read<WorkerProvider>().activeWorkers;
    if (workers.isEmpty) return;

    final today = AppFormatters.todayIst();
    String selectedWorkerId = workers.first.id;
    int year = today.year;
    int month = today.month;
    PayrollPeriodType periodType = PayrollPeriodType.monthly;
    final otherEarnCtrl = TextEditingController(text: '0');
    final otherDedCtrl = TextEditingController(text: '0');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final worker =
              context.read<WorkerProvider>().getById(selectedWorkerId);
          final outstandingAdv = context
              .read<AdvanceProvider>()
              .getOutstandingBalance(selectedWorkerId);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Generate Worker Salary',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Automatically calculates wages from attendance records and latest wage rates.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedWorkerId,
                    decoration: const InputDecoration(labelText: 'Select Worker'),
                    items: workers
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(
                              '${w.fullName} (${w.profession} • ${AppFormatters.currency(w.dailyWage)}/d)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setSheetState(() => selectedWorkerId = v!),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<PayrollPeriodType>(
                          initialValue: periodType,
                          decoration:
                              const InputDecoration(labelText: 'Period Type'),
                          items: PayrollPeriodType.values
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setSheetState(() => periodType = v!),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: month,
                          decoration: const InputDecoration(labelText: 'Month'),
                          items: List.generate(12, (i) => i + 1)
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(
                                    AppFormatters.monthYear(year, m)
                                        .split(' ')
                                        .first,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setSheetState(() => month = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (worker != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Rate: ${AppFormatters.currency(worker.dailyWage)}/day • Half: ${AppFormatters.currency(worker.halfDayRate)} • OT: ${AppFormatters.currency(worker.overtimeRate)}/hr',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Unpaid Paid-Advances Available to Deduct: ${AppFormatters.currency(outstandingAdv)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: outstandingAdv > 0
                                  ? AppColors.warningAmber
                                  : AppColors.successGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: otherEarnCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Other Earnings (₹)',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: otherDedCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Other Deductions (₹)',
                            prefixText: '₹ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      try {
                        final created =
                            context.read<PayrollProvider>().generatePayroll(
                                  workerId: selectedWorkerId,
                                  year: year,
                                  month: month,
                                  periodType: periodType,
                                  otherEarnings: double.tryParse(
                                        otherEarnCtrl.text.trim(),
                                      ) ??
                                      0,
                                  otherDeductions: double.tryParse(
                                        otherDedCtrl.text.trim(),
                                      ) ??
                                      0,
                                );
                        Navigator.of(ctx).pop();
                        NotificationService.showSuccess(
                          context,
                          'Draft payroll generated for ${created.workerName}.',
                        );
                        context.push('/admin/payroll/${created.id}');
                      } catch (e) {
                        NotificationService.showError(
                          context,
                          e.toString().replaceFirst('Exception: ', ''),
                        );
                      }
                    },
                    icon: const Icon(Icons.calculate_rounded),
                    label: const Text('Generate Draft Salary'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PayStat extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _PayStat(this.label, this.amount, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                AppFormatters.compactCurrency(amount),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniField extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniField(
    this.label,
    this.value, {
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
