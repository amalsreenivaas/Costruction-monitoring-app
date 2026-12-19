import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/leave_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/leave_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';

class WorkerLeavesScreen extends StatelessWidget {
  const WorkerLeavesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final workerId = context.watch<AuthProvider>().currentUser?.workerId ?? '';
    final leaves = context.watch<LeaveProvider>().getLeavesForWorker(workerId);

    return Scaffold(
      appBar: AppBar(title: const Text('My Leave Requests')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showApplyLeaveSheet(context, workerId),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Apply Leave',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: leaves.isEmpty
          ? EmptyState(
              icon: Icons.beach_access_rounded,
              title: 'No Leave Requests',
              message: 'Tap "Apply Leave" to request time off from work.',
              actionLabel: 'Apply Leave',
              onAction: () => _showApplyLeaveSheet(context, workerId),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              itemCount: leaves.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final l = leaves[index];
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l.leaveType,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          StatusBadge.fromStatus(l.status.label),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${AppFormatters.date(l.fromDate)} → ${AppFormatters.date(l.toDate)} (${l.totalDays} ${l.totalDays == 1 ? 'Day' : 'Days'})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Reason: ${l.reason}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (l.decisionReason != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Contractor Note: ${l.decisionReason}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: l.status == LeaveStatus.rejected
                                ? AppColors.errorRed
                                : AppColors.successGreen,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showApplyLeaveSheet(BuildContext context, String workerId) {
    String leaveType = AppConstants.leaveTypes.first;
    DateTime fromDate = AppFormatters.todayIst().add(const Duration(days: 1));
    DateTime toDate = fromDate;
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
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
                    'Apply for Leave',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: leaveType,
                    decoration: const InputDecoration(labelText: 'Leave Type'),
                    items: AppConstants.leaveTypes
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) => setSheetState(() => leaveType = v!),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: fromDate,
                              firstDate: AppFormatters.todayIst(),
                              lastDate: AppFormatters.todayIst()
                                  .add(const Duration(days: 180)),
                            );
                            if (picked != null) {
                              setSheetState(() {
                                fromDate = picked;
                                if (toDate.isBefore(fromDate)) toDate = fromDate;
                              });
                            }
                          },
                          child: InputDecorator(
                            decoration:
                                const InputDecoration(labelText: 'From Date'),
                            child: Text(AppFormatters.date(fromDate)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: toDate,
                              firstDate: fromDate,
                              lastDate: AppFormatters.todayIst()
                                  .add(const Duration(days: 180)),
                            );
                            if (picked != null) {
                              setSheetState(() => toDate = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration:
                                const InputDecoration(labelText: 'To Date'),
                            child: Text(AppFormatters.date(toDate)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: reasonCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Reason *',
                      hintText: 'Explain why you need leave...',
                    ),
                    validator: (v) => AppValidators.requiredField(v, 'Reason'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        context.read<LeaveProvider>().applyLeave(
                              workerId: workerId,
                              leaveType: leaveType,
                              fromDate: fromDate,
                              toDate: toDate,
                              reason: reasonCtrl.text.trim(),
                            );
                        Navigator.of(ctx).pop();
                        NotificationService.showSuccess(
                          context,
                          'Leave application submitted to contractor.',
                        );
                      },
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Submit Leave Request'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
