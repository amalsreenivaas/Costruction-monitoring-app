import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/advance_model.dart';
import '../../../models/transaction_model.dart';
import '../../../models/worker_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class AdminAdvancesScreen extends StatefulWidget {
  const AdminAdvancesScreen({super.key});

  @override
  State<AdminAdvancesScreen> createState() => _AdminAdvancesScreenState();
}

class _AdminAdvancesScreenState extends State<AdminAdvancesScreen> {
  String _statusFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final advProv = context.watch<AdvanceProvider>();
    final workerProv = context.watch<WorkerProvider>();

    final allRequests = advProv.allRequests;
    final filteredRequests = allRequests.where((r) {
      if (_statusFilter == 'All') return true;
      if (_statusFilter == 'Awaiting Payout') return r.canBePaid;
      return r.status.label == _statusFilter;
    }).toList();

    final txns = advProv.getTransactions();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Advances & Ledger'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Requests (${advProv.pendingRequestsCount})'),
              const Tab(text: 'Balances'),
              const Tab(text: 'Ledger'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Advance Requests
            Column(
              children: [
                // Financial Rule Banner + Summary
                Container(
                  color: AppColors.white,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _SummaryPill(
                            'Pending',
                            '${advProv.pendingRequestsCount}',
                            AppColors.warningAmber,
                          ),
                          const SizedBox(width: 8),
                          _SummaryPill(
                            'Awaiting Payout',
                            '${advProv.approvedAwaitingPayment.length}',
                            AppColors.infoBlue,
                          ),
                          const SizedBox(width: 8),
                          _SummaryPill(
                            'Outstanding',
                            AppFormatters.compactCurrency(
                              advProv.totalOutstandingAdvances,
                            ),
                            AppColors.errorRed,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            'All',
                            'Pending',
                            'Awaiting Payout',
                            'Paid',
                            'Rejected',
                          ].map((label) {
                            final selected = _statusFilter == label;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  label,
                                  style: TextStyle(
                                    color: selected
                                        ? AppColors.white
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppColors.primaryNavy,
                                onSelected: (_) =>
                                    setState(() => _statusFilter = label),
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
                  child: filteredRequests.isEmpty
                      ? const EmptyState(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'No Advance Requests',
                          message:
                              'No advance requests match the selected filter.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredRequests.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, idx) {
                            final req = filteredRequests[idx];
                            final bal =
                                advProv.getOutstandingBalance(req.workerId);
                            return _AdvanceRequestCard(
                              request: req,
                              currentOutstanding: bal,
                              onApprove: () => _showApproveDialog(req),
                              onReject: () => _showRejectDialog(req),
                              onRecordPayment: () =>
                                  _showRecordPaymentDialog(req),
                            );
                          },
                        ),
                ),
              ],
            ),

            // TAB 2: Worker-wise Outstanding Advance Balances
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavy,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Outstanding Worker Advances',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.75),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFormatters.currency(
                              advProv.totalOutstandingAdvances,
                            ),
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total Paid',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.75),
                              fontSize: 11.5,
                            ),
                          ),
                          Text(
                            AppFormatters.currency(advProv.totalPaidAdvances),
                            style: const TextStyle(
                              color: AppColors.constructionOrange,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...workerProv.workers.map((w) {
                  final bal = advProv.getOutstandingBalance(w.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              WorkerAvatar(
                                name: w.fullName,
                                photoPath: w.profilePhotoPath,
                                radius: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      w.fullName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    Text(
                                      '${w.id} • ${w.profession}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Outstanding',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.currency(bal),
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: bal > 0
                                          ? AppColors.errorRed
                                          : AppColors.successGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (bal > 0)
                                TextButton.icon(
                                  onPressed: () =>
                                      _showRepaymentDialog(w, bal),
                                  icon: const Icon(
                                    Icons.replay_circle_filled_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Record Repayment'),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: AppColors.successGreen,
                                  ),
                                ),
                              TextButton.icon(
                                onPressed: () => _showAdjustmentDialog(w),
                                icon: const Icon(Icons.tune_rounded, size: 17),
                                label: const Text('Adjustment'),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),

            // TAB 3: Transaction Ledger
            txns.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No Transactions Yet',
                    message:
                        'Advance payouts, repayments, and adjustments will appear here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: txns.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final t = txns[index];
                      final color = t.isIncomingToWorker
                          ? AppColors.successGreen
                          : AppColors.errorRed;
                      return AppCard(
                        padding: const EdgeInsets.all(13),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: color.withValues(alpha: 0.12),
                              child: Icon(
                                t.isIncomingToWorker
                                    ? Icons.south_west_rounded
                                    : Icons.north_east_rounded,
                                color: color,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${t.workerName} • ${t.type.label}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.description,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${AppFormatters.dateTime(t.date)} • ${t.paymentMethod}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${t.isIncomingToWorker ? '+' : '-'}${AppFormatters.currency(t.amount)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  void _showApproveDialog(AdvanceRequestModel req) {
    final amtCtrl = TextEditingController(
      text: req.requestedAmount.toStringAsFixed(0),
    );
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Advance Request'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${req.workerName} requested ${AppFormatters.currency(req.requestedAmount)}.',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.infoSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Financial Rule: Approving does NOT change the worker\'s advance balance until you record the actual cash/bank payment.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Approved Amount (₹)',
                  helperText: 'You may approve a different / partial amount',
                  prefixText: '₹ ',
                ),
                validator: (v) => AppValidators.positiveAmount(v, 'Amount'),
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
              final amount = double.parse(amtCtrl.text.trim());
              try {
                context.read<AdvanceProvider>().approveAdvance(
                      requestId: req.id,
                      approvedAmount: amount,
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Approved ${AppFormatters.currency(amount)}. Record payment when cash/bank transfer is made.',
                );
              } catch (e) {
                NotificationService.showError(
                  context,
                  e.toString().replaceFirst('Exception: ', ''),
                );
              }
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  Future<void> _showRejectDialog(AdvanceRequestModel req) async {
    final reason = await ConfirmDialog.promptReason(
      context,
      title: 'Reject Advance Request',
      subtitle:
          'Rejecting ${req.workerName}\'s request for ${AppFormatters.currency(req.requestedAmount)} will NOT impact their financial balance.',
      label: 'Rejection Reason *',
      hint: 'Enter reason for rejection...',
      confirmLabel: 'Reject Request',
      confirmColor: AppColors.errorRed,
    );
    if (reason != null && mounted) {
      context.read<AdvanceProvider>().rejectAdvance(
            requestId: req.id,
            rejectionReason: reason,
          );
      NotificationService.showInfo(
        context,
        'Advance request ${req.id} rejected.',
      );
    }
  }

  void _showRecordPaymentDialog(AdvanceRequestModel req) {
    final amtCtrl = TextEditingController(
      text: req.payableAmount.toStringAsFixed(0),
    );
    final remarksCtrl = TextEditingController();
    String method = AppConstants.paymentMethods.first;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Record Advance Payment'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Disbursement to ${req.workerName} (${req.id})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Approved: ${AppFormatters.currency(req.approvedAmount ?? req.requestedAmount)} • Remaining to Pay: ${AppFormatters.currency(req.payableAmount)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Payment Amount (₹) *',
                      prefixText: '₹ ',
                    ),
                    validator: (v) {
                      final err = AppValidators.positiveAmount(v, 'Amount');
                      if (err != null) return err;
                      final val = double.parse(v!.trim());
                      if (val > req.payableAmount + 0.01) {
                        return 'Cannot exceed ${AppFormatters.currency(req.payableAmount)}';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'Payment Method *',
                    ),
                    items: AppConstants.paymentMethods
                        .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                        .toList(),
                    onChanged: (v) => setDlgState(() => method = v!),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: remarksCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Reference / Remarks (Optional)',
                      hintText: 'e.g. Paid in cash at site / UPI Ref',
                    ),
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
            ElevatedButton.icon(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final amount = double.parse(amtCtrl.text.trim());
                final confirmed = await ConfirmDialog.show(
                  ctx,
                  title: 'Confirm Disbursement',
                  message:
                      'Record ${AppFormatters.currency(amount)} paid via $method to ${req.workerName}? This will increase their outstanding advance balance by ${AppFormatters.currency(amount)}.',
                  confirmLabel: 'Confirm Payment',
                  confirmColor: AppColors.primaryNavy,
                  icon: Icons.payments_rounded,
                );
                if (!confirmed || !mounted) return;

                context.read<AdvanceProvider>().recordPayment(
                      requestId: req.id,
                      amount: amount,
                      paymentMethod: method,
                      remarks: remarksCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Paid ${AppFormatters.currency(amount)} via $method. Worker advance balance updated.',
                );
              },
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: const Text('Record Payment'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRepaymentDialog(WorkerModel worker, double outstanding) {
    final amtCtrl = TextEditingController(text: outstanding.toStringAsFixed(0));
    final descCtrl = TextEditingController(
      text: 'Direct advance repayment received',
    );
    String method = AppConstants.paymentMethods.first;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Record Repayment • ${worker.fullName}'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Repayment Amount (₹)',
                    helperText:
                        'Current balance: ${AppFormatters.currency(outstanding)}',
                    prefixText: '₹ ',
                  ),
                  validator: (v) => AppValidators.positiveAmount(v, 'Amount'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: AppConstants.paymentMethods
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setDlgState(() => method = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description *'),
                  validator: (v) =>
                      AppValidators.requiredField(v, 'Description'),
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
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                context.read<AdvanceProvider>().recordRepayment(
                      workerId: worker.id,
                      amount: double.parse(amtCtrl.text.trim()),
                      paymentMethod: method,
                      description: descCtrl.text.trim(),
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Repayment recorded for ${worker.fullName}.',
                );
              },
              child: const Text('Save Repayment'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAdjustmentDialog(WorkerModel worker) {
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool increasesBalance = false;
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Authorized Adjustment • ${worker.fullName}'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<bool>(
                  initialValue: increasesBalance,
                  decoration: const InputDecoration(labelText: 'Adjustment Type'),
                  items: const [
                    DropdownMenuItem(
                      value: false,
                      child: Text('Reduce Advance Balance (Waiver / Credit)'),
                    ),
                    DropdownMenuItem(
                      value: true,
                      child: Text('Add to Advance Balance (Debit)'),
                    ),
                  ],
                  onChanged: (v) => setDlgState(() => increasesBalance = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹) *',
                    prefixText: '₹ ',
                  ),
                  validator: (v) => AppValidators.positiveAmount(v, 'Amount'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Authorized Reason *',
                  ),
                  validator: (v) => AppValidators.requiredField(v, 'Reason'),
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
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                context.read<AdvanceProvider>().recordAdjustment(
                      workerId: worker.id,
                      amount: double.parse(amtCtrl.text.trim()),
                      increasesAdvanceBalance: increasesBalance,
                      paymentMethod: 'Authorized Adjustment',
                      description: descCtrl.text.trim(),
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Authorized adjustment logged for ${worker.fullName}.',
                );
              },
              child: const Text('Apply Adjustment'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryPill(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

class _AdvanceRequestCard extends StatelessWidget {
  final AdvanceRequestModel request;
  final double currentOutstanding;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onRecordPayment;

  const _AdvanceRequestCard({
    required this.request,
    required this.currentOutstanding,
    required this.onApprove,
    required this.onReject,
    required this.onRecordPayment,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WorkerAvatar(name: request.workerName, radius: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.workerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${request.id} • ${request.workerId} • ${AppFormatters.date(request.requestDate)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge.fromStatus(request.status.label),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _AmtCol('Requested', request.requestedAmount),
                if (request.approvedAmount != null)
                  _AmtCol('Approved', request.approvedAmount!),
                _AmtCol(
                  'Paid',
                  request.paidAmount,
                  color: request.paidAmount > 0
                      ? AppColors.successGreen
                      : AppColors.textMuted,
                ),
                _AmtCol(
                  'Worker Bal.',
                  currentOutstanding,
                  color: currentOutstanding > 0
                      ? AppColors.errorRed
                      : AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Reason: ${request.reason}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          if (request.rejectionReason != null) ...[
            const SizedBox(height: 4),
            Text(
              'Rejection Note: ${request.rejectionReason}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.errorRed,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (request.paymentDate != null) ...[
            const SizedBox(height: 4),
            Text(
              'Paid via ${request.paymentMethod} on ${AppFormatters.date(request.paymentDate!)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.successGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (request.status == AdvanceStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.errorRed,
                      side: const BorderSide(color: AppColors.errorRed),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onApprove,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.successGreen,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ] else if (request.canBePaid) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onRecordPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.constructionOrange,
                  foregroundColor: AppColors.primaryNavy,
                ),
                icon: const Icon(Icons.payments_rounded, size: 18),
                label: Text(
                  'Record Actual Payment (${AppFormatters.currency(request.payableAmount)})',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AmtCol extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _AmtCol(this.label, this.amount, {this.color = AppColors.primaryNavy});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
        ),
        Text(
          AppFormatters.currency(amount),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
