import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/attendance_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/status_badge.dart';

class WorkerAttendanceScreen extends StatelessWidget {
  const WorkerAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final workerId = context.watch<AuthProvider>().currentUser?.workerId ?? '';
    final worker = context.watch<WorkerProvider>().getById(workerId);
    final attProv = context.watch<AttendanceProvider>();
    final site = worker != null
        ? context.watch<SiteProvider>().getById(worker.assignedSiteId)
        : null;

    if (worker == null) {
      return const Scaffold(body: Center(child: Text('Worker not found.')));
    }

    final today = AppFormatters.todayIst();
    final todayRec = attProv.getTodayForWorker(worker.id);
    final history = attProv.getRecordsForWorker(worker.id);
    final summary =
        attProv.getMonthlySummaryForWorker(worker.id, today.year, today.month);
    final myRequests = attProv.getCorrectionRequests(workerId: worker.id);

    final isCheckedIn = todayRec?.checkInTime != null;
    final isCheckedOut = todayRec?.checkOutTime != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Attendance'),
        actions: [
          TextButton.icon(
            onPressed: () => _showCorrectionRequestModal(context, worker.id),
            icon: const Icon(
              Icons.edit_calendar_rounded,
              color: AppColors.constructionOrange,
              size: 18,
            ),
            label: const Text(
              'Fix Entry',
              style: TextStyle(color: AppColors.white),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Today Check-In / Check-Out Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primaryNavy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppFormatters.date(today),
                      style: const TextStyle(
                        color: AppColors.constructionOrange,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    StatusBadge.fromStatus(
                      todayRec?.status.label ?? 'Not Checked In',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  site?.name ?? 'Assigned Site',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Simulated Site GPS: ${site?.gpsCoordinates ?? '18.5204° N, 73.8567° E'}',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _LightStat(
                        'Check In',
                        todayRec?.checkInTime != null
                            ? AppFormatters.time(todayRec!.checkInTime!)
                            : '--',
                      ),
                    ),
                    Expanded(
                      child: _LightStat(
                        'Check Out',
                        todayRec?.checkOutTime != null
                            ? AppFormatters.time(todayRec!.checkOutTime!)
                            : '--',
                      ),
                    ),
                    Expanded(
                      child: _LightStat(
                        'Working Hrs',
                        AppFormatters.hours(todayRec?.totalWorkingHours ?? 0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: isCheckedIn
                              ? null
                              : () {
                                  try {
                                    final r = attProv.checkIn(worker.id);
                                    NotificationService.showSuccess(
                                      context,
                                      'Check-In confirmed at ${AppFormatters.time(r.checkInTime!)}!',
                                    );
                                  } catch (e) {
                                    NotificationService.showError(
                                      context,
                                      e.toString().replaceFirst('Exception: ', ''),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.successGreen,
                          ),
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Check In'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: (!isCheckedIn || isCheckedOut)
                              ? null
                              : () {
                                  try {
                                    final r = attProv.checkOut(worker.id);
                                    NotificationService.showSuccess(
                                      context,
                                      'Check-Out confirmed! Working hours: ${AppFormatters.hours(r.totalWorkingHours)}',
                                    );
                                  } catch (e) {
                                    NotificationService.showError(
                                      context,
                                      e.toString().replaceFirst('Exception: ', ''),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.constructionOrange,
                            foregroundColor: AppColors.primaryNavy,
                          ),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Check Out'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Monthly Summary
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: '${AppFormatters.monthYear(today.year, today.month)} Summary',
                  subtitle:
                      'Total hours: ${(summary['totalHours'] as double).toStringAsFixed(1)}h • Overtime: ${(summary['overtimeHours'] as double).toStringAsFixed(1)}h',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MonthStat('Full', '${summary['fullDays']}', AppColors.successGreen),
                    const SizedBox(width: 8),
                    _MonthStat('Half', '${summary['halfDays']}', AppColors.warningAmber),
                    const SizedBox(width: 8),
                    _MonthStat('Leave', '${summary['leaveDays']}', AppColors.purpleAccent),
                    const SizedBox(width: 8),
                    _MonthStat('Absent', '${summary['absentDays']}', AppColors.errorRed),
                  ],
                ),
              ],
            ),
          ),

          if (myRequests.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionHeader(title: 'My Correction Requests'),
            const SizedBox(height: 8),
            ...myRequests.map(
              (req) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${AppFormatters.date(req.date)} → ${req.requestedStatus.label}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              req.reason,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge.fromStatus(req.status),
                    ],
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),
          SectionHeader(
            title: 'Attendance History (${history.length})',
            actionLabel: 'Request Correction',
            onAction: () => _showCorrectionRequestModal(context, worker.id),
          ),
          const SizedBox(height: 10),
          ...history.map((r) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${r.date.day}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          Text(
                            AppFormatters.shortDate(r.date).split(' ').last,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.siteName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'In: ${r.checkInTime != null ? AppFormatters.time(r.checkInTime!) : '--'} • Out: ${r.checkOutTime != null ? AppFormatters.time(r.checkOutTime!) : '--'}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (r.totalWorkingHours > 0)
                            Text(
                              'Hours: ${AppFormatters.hours(r.totalWorkingHours)}${r.overtimeHours > 0 ? ' (+${r.overtimeHours}h OT)' : ''}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryNavy,
                              ),
                            ),
                        ],
                      ),
                    ),
                    StatusBadge.fromStatus(r.status.label),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showCorrectionRequestModal(BuildContext context, String workerId) {
    DateTime selectedDate =
        AppFormatters.todayIst().subtract(const Duration(days: 1));
    AttendanceStatus requestedStatus = AttendanceStatus.present;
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Request Attendance Correction',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2024),
                      lastDate: AppFormatters.todayIst(),
                    );
                    if (picked != null) {
                      setSheetState(() => selectedDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    child: Text(AppFormatters.date(selectedDate)),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AttendanceStatus>(
                  initialValue: requestedStatus,
                  decoration:
                      const InputDecoration(labelText: 'Correct Status Should Be'),
                  items: const [
                    DropdownMenuItem(
                      value: AttendanceStatus.present,
                      child: Text('Present (Full Day)'),
                    ),
                    DropdownMenuItem(
                      value: AttendanceStatus.halfDay,
                      child: Text('Half Day'),
                    ),
                  ],
                  onChanged: (v) => setSheetState(() => requestedStatus = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Reason *',
                    hintText: 'e.g. Forgot to tap check-in on site',
                  ),
                  validator: (v) => AppValidators.requiredField(v, 'Reason'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    context.read<AttendanceProvider>().submitCorrectionRequest(
                          workerId: workerId,
                          date: selectedDate,
                          requestedStatus: requestedStatus,
                          reason: reasonCtrl.text.trim(),
                        );
                    Navigator.of(ctx).pop();
                    NotificationService.showSuccess(
                      context,
                      'Correction request sent to contractor for review.',
                    );
                  },
                  child: const Text('Submit Request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LightStat extends StatelessWidget {
  final String label;
  final String value;

  const _LightStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.white.withValues(alpha: 0.7),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.white,
          ),
        ),
      ],
    );
  }
}

class _MonthStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MonthStat(this.label, this.value, this.color);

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
                fontSize: 11,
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
