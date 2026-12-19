import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/advance_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';

class WorkerAdvancesScreen extends StatefulWidget {
  const WorkerAdvancesScreen({super.key});

  @override
  State<WorkerAdvancesScreen> createState() => _WorkerAdvancesScreenState();
}

class _WorkerAdvancesScreenState extends State<WorkerAdvancesScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final workerId = context.watch<AuthProvider>().currentUser?.workerId ?? '';
    final advProv = context.watch<AdvanceProvider>();

    final allReqs = advProv.getRequestsForWorker(workerId);
    final balance = advProv.getOutstandingBalance(workerId);

    final filtered = allReqs.where((r) {
      if (_filter == 'All') return true;
      if (_filter == 'Approved') {
        return r.status == AdvanceStatus.approved ||
            r.status == AdvanceStatus.partiallyApproved;
      }
      return r.status.label == _filter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My Advances')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRequestAdvanceModal(workerId),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Request Advance',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppColors.white,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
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
                            'Outstanding Advance Balance',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.75),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFormatters.currency(balance),
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Only paid advances are added to your balance.',
                            style: TextStyle(
                              color: AppColors.constructionOrange,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: AppColors.constructionOrange,
                        size: 36,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'Pending', 'Approved', 'Paid', 'Rejected']
                        .map((label) {
                      final selected = _filter == label;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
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
                          onSelected: (_) => setState(() => _filter = label),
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
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'No Advance Requests',
                    message:
                        'Tap "Request Advance" below if you need a salary advance from your contractor.',
                    actionLabel: 'Request Advance',
                    onAction: () => _showRequestAdvanceModal(workerId),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final req = filtered[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  AppFormatters.currency(req.requestedAmount),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryNavy,
                                  ),
                                ),
                                StatusBadge.fromStatus(req.status.label),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${req.id} • Requested on ${AppFormatters.date(req.requestDate)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Reason: ${req.reason}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (req.remarks.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                'Remarks: ${req.remarks}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            if (req.approvedAmount != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Approved Amount: ${AppFormatters.currency(req.approvedAmount!)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.infoBlue,
                                ),
                              ),
                            ],
                            if (req.paidAmount > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Paid: ${AppFormatters.currency(req.paidAmount)} via ${req.paymentMethod ?? 'Cash'} on ${req.paymentDate != null ? AppFormatters.date(req.paymentDate!) : '-'}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.successGreen,
                                ),
                              ),
                            ],
                            if (req.rejectionReason != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Rejection Reason: ${req.rejectionReason}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.errorRed,
                                ),
                              ),
                            ],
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

  void _showRequestAdvanceModal(String workerId) {
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();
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
                  'Request Salary Advance',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your request will be sent to the contractor for approval and payment.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Requested Amount (₹) *',
                    hintText: 'e.g. 500',
                    prefixText: '₹ ',
                  ),
                  validator: (v) => AppValidators.positiveAmount(v, 'Amount'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reason *',
                    hintText: 'e.g. Family medical expense / school fees',
                  ),
                  validator: (v) => AppValidators.requiredField(v, 'Reason'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: remarksCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Optional Remarks',
                    hintText: 'Any additional details...',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final amount = double.parse(amountCtrl.text.trim());
                      context.read<AdvanceProvider>().requestAdvance(
                            workerId: workerId,
                            amount: amount,
                            reason: reasonCtrl.text.trim(),
                            remarks: remarksCtrl.text.trim(),
                          );
                      Navigator.of(ctx).pop();
                      NotificationService.showSuccess(
                        context,
                        'Advance request for ${AppFormatters.currency(amount)} submitted!',
                      );
                    },
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Submit Request'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
