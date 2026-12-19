import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/payroll_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/status_badge.dart';

class PayrollDetailScreen extends StatelessWidget {
  final String payrollId;

  const PayrollDetailScreen({super.key, required this.payrollId});

  @override
  Widget build(BuildContext context) {
    final payrollProv = context.watch<PayrollProvider>();
    final advProv = context.watch<AdvanceProvider>();
    final payroll = payrollProv.getById(payrollId);

    if (payroll == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Salary Details')),
        body: const Center(child: Text('Payroll record not found.')),
      );
    }

    final periodLabel = payroll.periodType == PayrollPeriodType.monthly
        ? AppFormatters.monthYear(payroll.year, payroll.month)
        : '${AppFormatters.date(payroll.periodStart)} – ${AppFormatters.date(payroll.periodEnd)}';
    final currentWorkerAdvBalance =
        advProv.getOutstandingBalance(payroll.workerId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary Breakdown'),
        actions: [
          IconButton(
            tooltip: 'Preview PDF Payslip',
            onPressed: () => context.push('/payslip/${payroll.id}'),
            icon: const Icon(Icons.picture_as_pdf_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Header Card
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            payroll.workerName,
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${payroll.workerId} • ${payroll.profession} • ${payroll.siteName}',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge.fromStatus(payroll.status.label),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Period: $periodLabel (${payroll.periodType.label})',
                  style: const TextStyle(
                    color: AppColors.constructionOrange,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TopAmt('Net Payable', payroll.netPayable, AppColors.white),
                    _TopAmt(
                      'Paid',
                      payroll.amountPaid,
                      const Color(0xFF86EFAC),
                    ),
                    _TopAmt(
                      'Remaining',
                      payroll.remainingPayable,
                      AppColors.constructionOrange,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Workflow Action Buttons
          _buildWorkflowBar(context, payroll, currentWorkerAdvBalance),

          const SizedBox(height: 16),

          // Attendance Summary
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Attendance Summary'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _CountTile('Full Days', '${payroll.fullDays}', AppColors.successGreen),
                    const SizedBox(width: 8),
                    _CountTile('Half Days', '${payroll.halfDays}', AppColors.warningAmber),
                    const SizedBox(width: 8),
                    _CountTile('Absent', '${payroll.absentDays}', AppColors.errorRed),
                    const SizedBox(width: 8),
                    _CountTile('Leave', '${payroll.leaveDays}', AppColors.purpleAccent),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Earnings & Deductions Calculation Breakdown
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Salary Calculation',
                  subtitle: payroll.isLocked
                      ? 'Locked after finalization (use Authorized Adjustment for corrections)'
                      : 'Editable while in ${payroll.status.label} state',
                ),
                const SizedBox(height: 12),
                const Text(
                  'EARNINGS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.successGreen,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                _CalcRow(
                  'Full Days (${payroll.fullDays} × ${AppFormatters.currency(payroll.dailyWage)})',
                  payroll.fullDays * payroll.dailyWage,
                ),
                _CalcRow(
                  'Half Days (${payroll.halfDays} × ${AppFormatters.currency(payroll.halfDayRate)})',
                  payroll.halfDays * payroll.halfDayRate,
                ),
                _CalcRow(
                  'Approved Overtime (${payroll.overtimeHours.toStringAsFixed(1)}h × ${AppFormatters.currency(payroll.overtimeRate)})',
                  payroll.approvedOvertimeAmount,
                ),
                _CalcRow('Other Earnings', payroll.otherEarnings),
                const Divider(),
                _CalcRow('Earned & Gross Total', payroll.totalEarnings, bold: true),

                const SizedBox(height: 14),
                const Text(
                  'DEDUCTIONS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.errorRed,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                _CalcRow(
                  'Advances Actually Paid (Deducted)',
                  -payroll.advancesDeducted,
                  isDeduction: true,
                ),
                _CalcRow(
                  'Other Authorized Deductions',
                  -payroll.otherDeductions,
                  isDeduction: true,
                ),
                _CalcRow(
                  'Previous Outstanding Applied',
                  -payroll.previousOutstandingApplied,
                  isDeduction: true,
                ),
                if (payroll.adjustments.isNotEmpty) ...[
                  const Divider(),
                  const Text(
                    'AUTHORIZED POST-FINALIZATION ADJUSTMENTS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.infoBlue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...payroll.adjustments.map(
                    (adj) => _CalcRow(
                      '${adj.description} (${adj.reason})',
                      adj.amount,
                      isDeduction: adj.amount < 0,
                    ),
                  ),
                ],
                const Divider(thickness: 1.4),
                _CalcRow(
                  'NET PAYABLE SALARY',
                  payroll.netPayable,
                  bold: true,
                  highlight: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Payment History
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Payment History'),
                const SizedBox(height: 8),
                if (payroll.payments.isEmpty)
                  const Text(
                    'No salary payment recorded yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  ...payroll.payments.map(
                    (pay) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.successSoft,
                        child: Icon(
                          Icons.check_rounded,
                          color: AppColors.successGreen,
                        ),
                      ),
                      title: Text(
                        '${AppFormatters.currency(pay.amount)} via ${pay.paymentMethod}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        '${AppFormatters.dateTime(pay.paymentDate)}\n${pay.referenceNote}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      isThreeLine: true,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/payslip/${payroll.id}'),
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('Preview & Download PDF Payslip'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkflowBar(
    BuildContext context,
    PayrollModel payroll,
    double currentWorkerAdvBalance,
  ) {
    final payrollProv = context.read<PayrollProvider>();

    if (!payroll.isLocked) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showEditDraftSheet(
                    context,
                    payroll,
                    currentWorkerAdvBalance,
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Edit Draft'),
                ),
              ),
              const SizedBox(width: 10),
              if (payroll.status == PayrollStatus.draft)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      payrollProv.markReviewed(payroll.id);
                      NotificationService.showInfo(
                        context,
                        'Payroll marked as Reviewed.',
                      );
                    },
                    icon: const Icon(Icons.rate_review_rounded, size: 18),
                    label: const Text('Mark Reviewed'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryNavy,
              ),
              onPressed: () async {
                final ok = await ConfirmDialog.show(
                  context,
                  title: 'Finalize & Lock Payroll?',
                  message:
                      'Finalizing locks this payroll so it cannot be silently edited. '
                      'Deducted advances (${AppFormatters.currency(payroll.advancesDeducted)}) will be settled in the worker\'s ledger immediately so they are never deducted twice.',
                  confirmLabel: 'Finalize Salary',
                  icon: Icons.lock_rounded,
                );
                if (ok && context.mounted) {
                  payrollProv.finalizePayroll(payroll.id);
                  NotificationService.showSuccess(
                    context,
                    'Salary finalized! Advance ledger settled cleanly.',
                  );
                }
              },
              icon: const Icon(Icons.lock_outline_rounded),
              label: const Text('Finalize Salary'),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        if (payroll.remainingPayable > 0.01)
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.successGreen,
              ),
              onPressed: () => _showRecordPaymentDialog(context, payroll),
              icon: const Icon(Icons.payments_rounded, size: 18),
              label: Text(
                'Pay ${AppFormatters.currency(payroll.remainingPayable)}',
              ),
            ),
          ),
        if (payroll.remainingPayable > 0.01) const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _showAuthorizedAdjustmentDialog(context, payroll),
            icon: const Icon(Icons.tune_rounded, size: 17),
            label: const Text('Adjust'),
          ),
        ),
      ],
    );
  }

  void _showEditDraftSheet(
    BuildContext context,
    PayrollModel payroll,
    double maxAdvance,
  ) {
    final otCtrl = TextEditingController(
      text: payroll.approvedOvertimeAmount.toStringAsFixed(0),
    );
    final earnCtrl =
        TextEditingController(text: payroll.otherEarnings.toStringAsFixed(0));
    final advCtrl = TextEditingController(
      text: payroll.advancesDeducted.toStringAsFixed(0),
    );
    final dedCtrl =
        TextEditingController(text: payroll.otherDeductions.toStringAsFixed(0));
    final prevCtrl = TextEditingController(
      text: payroll.previousOutstandingApplied.toStringAsFixed(0),
    );
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Edit Draft Salary',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: otCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Approved Overtime Amount (₹)',
                    prefixText: '₹ ',
                  ),
                  validator: (v) => AppValidators.nonNegativeAmount(v),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: earnCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Other Earnings / Bonus (₹)',
                    prefixText: '₹ ',
                  ),
                  validator: (v) => AppValidators.nonNegativeAmount(v),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: advCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Advance Deduction (₹)',
                    helperText:
                        'Max unpaid advance balance: ${AppFormatters.currency(maxAdvance)}',
                    prefixText: '₹ ',
                  ),
                  validator: (v) {
                    final err = AppValidators.nonNegativeAmount(v);
                    if (err != null) return err;
                    final val = double.parse(v!.trim());
                    if (val > maxAdvance + 0.01) {
                      return 'Cannot exceed worker unpaid advance (${AppFormatters.currency(maxAdvance)})';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: dedCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Other Deductions',
                          prefixText: '₹ ',
                        ),
                        validator: (v) => AppValidators.nonNegativeAmount(v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: prevCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prev. Outstanding',
                          prefixText: '₹ ',
                        ),
                        validator: (v) => AppValidators.nonNegativeAmount(v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    try {
                      context.read<PayrollProvider>().updateDraft(
                            payrollId: payroll.id,
                            approvedOvertimeAmount:
                                double.parse(otCtrl.text.trim()),
                            otherEarnings: double.parse(earnCtrl.text.trim()),
                            advancesDeducted: double.parse(advCtrl.text.trim()),
                            otherDeductions: double.parse(dedCtrl.text.trim()),
                            previousOutstandingApplied:
                                double.parse(prevCtrl.text.trim()),
                          );
                      Navigator.of(ctx).pop();
                      NotificationService.showSuccess(
                        context,
                        'Draft salary updated.',
                      );
                    } catch (e) {
                      NotificationService.showError(
                        context,
                        e.toString().replaceFirst('Exception: ', ''),
                      );
                    }
                  },
                  child: const Text('Save Draft Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showRecordPaymentDialog(BuildContext context, PayrollModel payroll) {
    final amtCtrl =
        TextEditingController(text: payroll.remainingPayable.toStringAsFixed(0));
    final noteCtrl = TextEditingController();
    String method = AppConstants.paymentMethods.first;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Record Salary Payment'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Payment Amount (₹) *',
                    helperText:
                        'Remaining payable: ${AppFormatters.currency(payroll.remainingPayable)}',
                    prefixText: '₹ ',
                  ),
                  validator: (v) {
                    final err = AppValidators.positiveAmount(v);
                    if (err != null) return err;
                    final val = double.parse(v!.trim());
                    if (val > payroll.remainingPayable + 0.01) {
                      return 'Cannot exceed remaining payable';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: AppConstants.paymentMethods
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setDlgState(() => method = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reference Note (Optional)',
                    hintText: 'e.g. NEFT Ref / Cash voucher #12',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.successGreen,
              ),
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final amt = double.parse(amtCtrl.text.trim());
                context.read<PayrollProvider>().recordPayment(
                      payrollId: payroll.id,
                      amount: amt,
                      paymentMethod: method,
                      referenceNote: noteCtrl.text.trim(),
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Salary payment of ${AppFormatters.currency(amt)} recorded!',
                );
              },
              child: const Text('Confirm Payment'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAuthorizedAdjustmentDialog(
    BuildContext context,
    PayrollModel payroll,
  ) {
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    bool isAddition = true;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Authorized Payroll Adjustment'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Finalized payroll cannot be silently edited. Enter an authorized adjustment with a mandatory audit reason.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<bool>(
                    initialValue: isAddition,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: const [
                      DropdownMenuItem(
                        value: true,
                        child: Text('Add Earning (+)'),
                      ),
                      DropdownMenuItem(
                        value: false,
                        child: Text('Add Deduction (-)'),
                      ),
                    ],
                    onChanged: (v) => setDlgState(() => isAddition = v!),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount (₹) *',
                      prefixText: '₹ ',
                    ),
                    validator: (v) => AppValidators.positiveAmount(v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      hintText: 'e.g. Missed overtime hours bonus',
                    ),
                    validator: (v) =>
                        AppValidators.requiredField(v, 'Description'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Mandatory Audit Reason *',
                    ),
                    validator: (v) => AppValidators.requiredField(v, 'Reason'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final raw = double.parse(amtCtrl.text.trim());
                final signed = isAddition ? raw : -raw;
                final admin =
                    context.read<AuthProvider>().currentUser?.fullName ??
                        'Admin';
                context.read<PayrollProvider>().addAdjustment(
                      payrollId: payroll.id,
                      amount: signed,
                      description: descCtrl.text.trim(),
                      reason: reasonCtrl.text.trim(),
                      adjustedBy: admin,
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Authorized adjustment applied & logged.',
                );
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopAmt extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _TopAmt(this.label, this.amount, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.white.withValues(alpha: 0.72),
          ),
        ),
        Text(
          AppFormatters.currency(amount),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _CountTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CountTile(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalcRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool bold;
  final bool isDeduction;
  final bool highlight;

  const _CalcRow(
    this.label,
    this.amount, {
    this.bold = false,
    this.isDeduction = false,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = highlight
        ? AppColors.primaryNavy
        : (isDeduction && amount != 0
            ? AppColors.errorRed
            : AppColors.textPrimary);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: highlight ? 14 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: highlight ? AppColors.primaryNavy : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount < 0
                ? '-${AppFormatters.currency(amount.abs())}'
                : AppFormatters.currency(amount),
            style: TextStyle(
              fontSize: highlight ? 16 : 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
