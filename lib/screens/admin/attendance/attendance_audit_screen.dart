import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/attendance_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';

class AttendanceAuditScreen extends StatelessWidget {
  const AttendanceAuditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final attProv = context.watch<AttendanceProvider>();
    final audits = attProv.auditHistory;
    final requests = attProv.getCorrectionRequests();
    final adminName =
        context.read<AuthProvider>().currentUser?.fullName ?? 'Admin';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Corrections & Audit Log'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Worker Requests (${requests.length})'),
              Tab(text: 'Audit Trail (${audits.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Worker Correction Requests
            requests.isEmpty
                ? const EmptyState(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'No Correction Requests',
                    message: 'Workers have no pending attendance correction requests.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final req = requests[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${req.workerName} (${req.workerId})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                StatusBadge.fromStatus(req.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Date: ${AppFormatters.date(req.date)} • Requested: ${req.requestedStatus.label}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                                color: AppColors.primaryNavy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Reason: ${req.reason}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (req.status == 'Pending') ...[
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
                                      onPressed: () {
                                        attProv.reviewCorrectionRequest(
                                          requestId: req.id,
                                          approve: false,
                                          adminName: adminName,
                                        );
                                        NotificationService.showInfo(
                                          context,
                                          'Correction request rejected.',
                                        );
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
                                        attProv.reviewCorrectionRequest(
                                          requestId: req.id,
                                          approve: true,
                                          adminName: adminName,
                                        );
                                        NotificationService.showSuccess(
                                          context,
                                          'Approved & attendance updated.',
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

            // Tab 2: Audit Trail
            audits.isEmpty
                ? const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No Corrections Logged',
                    message:
                        'Every admin attendance edit with its mandatory reason is recorded here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: audits.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final a = audits[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${a.workerName} (${a.workerId})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  a.id,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Attendance Date: ${AppFormatters.date(a.attendanceDate)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondaryNavy,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                StatusBadge.fromStatus(a.previousStatus.label),
                                const Icon(Icons.arrow_forward_rounded, size: 16),
                                StatusBadge.fromStatus(a.newStatus.label),
                                Text(
                                  '(${a.previousHours}h → ${a.newHours}h)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Reason: ${a.reason}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'By ${a.correctedBy} • ${AppFormatters.dateTime(a.correctedAt)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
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
}
