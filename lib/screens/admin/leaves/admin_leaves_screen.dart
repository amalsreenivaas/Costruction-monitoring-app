import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/leave_model.dart';
import '../../../providers/leave_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class AdminLeavesScreen extends StatefulWidget {
  const AdminLeavesScreen({super.key});

  @override
  State<AdminLeavesScreen> createState() => _AdminLeavesScreenState();
}

class _AdminLeavesScreenState extends State<AdminLeavesScreen> {
  String _statusFilter = 'All';
  String _workerFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final leaveProv = context.watch<LeaveProvider>();
    final workers = context.watch<WorkerProvider>().workers;

    final filtered = leaveProv.allLeaves.where((l) {
      final matchStatus =
          _statusFilter == 'All' || l.status.label == _statusFilter;
      final matchWorker =
          _workerFilter == 'All' || l.workerId == _workerFilter;
      return matchStatus && matchWorker;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Leave Management (${leaveProv.pendingLeaves.length} Pending)'),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'Pending', 'Approved', 'Rejected']
                        .map((status) {
                      final selected = _statusFilter == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            status,
                            style: TextStyle(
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
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _workerFilter,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Worker',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'All',
                      child: Text('All Workers'),
                    ),
                    ...workers.map(
                      (w) => DropdownMenuItem(
                        value: w.id,
                        child: Text('${w.fullName} (${w.id})'),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _workerFilter = v!),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyState(
                    icon: Icons.event_available_rounded,
                    title: 'No Leave Requests',
                    message: 'No leave requests match your filters.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final leave = filtered[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                WorkerAvatar(name: leave.workerName, radius: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        leave.workerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        '${leave.id} • ${leave.leaveType}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryNavy,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge.fromStatus(leave.status.label),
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
                                  Text(
                                    '${AppFormatters.date(leave.fromDate)} → ${AppFormatters.date(leave.toDate)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    '${leave.totalDays} ${leave.totalDays == 1 ? 'Day' : 'Days'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: AppColors.primaryNavy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Reason: ${leave.reason}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            if (leave.decisionReason != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Admin Note: ${leave.decisionReason}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            if (leave.status == LeaveStatus.pending) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.errorRed,
                                        side: const BorderSide(
                                          color: AppColors.errorRed,
                                        ),
                                      ),
                                      onPressed: () async {
                                        final reason =
                                            await ConfirmDialog.promptReason(
                                          context,
                                          title: 'Reject Leave',
                                          subtitle:
                                              'Provide a reason for rejecting ${leave.workerName}\'s leave request.',
                                          confirmLabel: 'Reject',
                                          confirmColor: AppColors.errorRed,
                                        );
                                        if (reason != null && context.mounted) {
                                          leaveProv.rejectLeave(
                                            leave.id,
                                            reason: reason,
                                          );
                                          NotificationService.showInfo(
                                            context,
                                            'Leave request rejected.',
                                          );
                                        }
                                      },
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.successGreen,
                                      ),
                                      onPressed: () {
                                        leaveProv.approveLeave(leave.id);
                                        NotificationService.showSuccess(
                                          context,
                                          'Leave approved & synced to attendance register.',
                                        );
                                      },
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                ],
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
}
