import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../models/attendance_model.dart';
import '../../../models/worker_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  DateTime _selectedDate = AppFormatters.todayIst();
  String _search = '';
  String _selectedSiteId = 'All';
  String _selectedProfession = 'All';
  String _selectedStatus = 'All';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: AppFormatters.todayIst().add(const Duration(days: 7)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _exportAttendancePdf(
    List<(WorkerModel, AttendanceModel?)> entries,
  ) async {
    final rows = entries.map((e) {
      final w = e.$1;
      final a = e.$2;
      return [
        w.id,
        w.fullName,
        w.profession,
        a?.status.label ?? 'Absent',
        a?.checkInTime != null ? AppFormatters.time(a!.checkInTime!) : '-',
        a?.checkOutTime != null ? AppFormatters.time(a!.checkOutTime!) : '-',
        a != null ? '${a.totalWorkingHours.toStringAsFixed(1)}h' : '0h',
      ];
    }).toList();

    final pdfBytes = await PdfGenerator.buildReportPdf(
      title: 'Daily Attendance Report',
      subtitle: AppFormatters.date(_selectedDate),
      headers: const [
        'Worker ID',
        'Name',
        'Trade',
        'Status',
        'Check-In',
        'Check-Out',
        'Hours',
      ],
      rows: rows,
      footerSummary: 'Total Workers Listed: ${entries.length}',
    );

    if (!mounted) return;
    await Printing.layoutPdf(
      onLayout: (_) async => pdfBytes,
      name: 'BuildTrack_Attendance_${AppFormatters.isoDate(_selectedDate)}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    final workerProv = context.watch<WorkerProvider>();
    final siteProv = context.watch<SiteProvider>();
    final attProv = context.watch<AttendanceProvider>();

    final dayRecords = attProv.getRecordsForDate(_selectedDate);
    final recordMap = {for (final r in dayRecords) r.workerId: r};

    final entries = <(WorkerModel, AttendanceModel?)>[];
    int presentCount = 0;
    int halfDayCount = 0;
    int leaveCount = 0;
    int absentCount = 0;

    for (final w in workerProv.activeWorkers) {
      final rec = recordMap[w.id];
      final status = rec?.status ?? AttendanceStatus.absent;

      if (status == AttendanceStatus.present) presentCount++;
      if (status == AttendanceStatus.halfDay) halfDayCount++;
      if (status == AttendanceStatus.leave) leaveCount++;
      if (status == AttendanceStatus.absent) absentCount++;

      final q = _search.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          w.fullName.toLowerCase().contains(q) ||
          w.id.toLowerCase().contains(q);
      final matchesSite =
          _selectedSiteId == 'All' || w.assignedSiteId == _selectedSiteId;
      final matchesProf =
          _selectedProfession == 'All' || w.profession == _selectedProfession;
      final matchesStatus =
          _selectedStatus == 'All' || status.label == _selectedStatus;

      if (matchesSearch && matchesSite && matchesProf && matchesStatus) {
        entries.add((w, rec));
      }
    }

    final pendingReqCount = attProv.pendingCorrectionRequestsCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Register'),
        actions: [
          IconButton(
            tooltip: 'Audit History & Requests',
            onPressed: () => context.push('/admin/attendance/audit'),
            icon: Badge(
              isLabelVisible: pendingReqCount > 0,
              label: Text('$pendingReqCount'),
              child: const Icon(Icons.history_edu_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Preview / Export PDF',
            onPressed: () => _exportAttendancePdf(entries),
            icon: const Icon(Icons.picture_as_pdf_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Date Strip & Summary Counters
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(
                        () => _selectedDate =
                            _selectedDate.subtract(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryNavy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.calendar_month_rounded,
                                size: 18,
                                color: AppColors.primaryNavy,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppFormatters.date(_selectedDate),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(
                        () => _selectedDate =
                            _selectedDate.add(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _MiniCounter('Present', presentCount, AppColors.successGreen),
                    const SizedBox(width: 6),
                    _MiniCounter('Half Day', halfDayCount, AppColors.warningAmber),
                    const SizedBox(width: 6),
                    _MiniCounter('Leave', leaveCount, AppColors.purpleAccent),
                    const SizedBox(width: 6),
                    _MiniCounter('Absent', absentCount, AppColors.errorRed),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search worker name or ID...',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ChipDropdown(
                        value: _selectedStatus,
                        items: [
                          'All',
                          ...AttendanceStatus.values.map((e) => e.label),
                        ],
                        prefix: 'Status',
                        onChanged: (v) => setState(() => _selectedStatus = v!),
                      ),
                      const SizedBox(width: 8),
                      _ChipDropdown(
                        value: _selectedSiteId,
                        items: ['All', ...siteProv.sites.map((s) => s.id)],
                        prefix: 'Site',
                        labelMapper: (id) =>
                            id == 'All' ? 'All Sites' : (siteProv.getById(id)?.name ?? id),
                        onChanged: (v) => setState(() => _selectedSiteId = v!),
                      ),
                      const SizedBox(width: 8),
                      _ChipDropdown(
                        value: _selectedProfession,
                        items: ['All', ...AppConstants.professions],
                        prefix: 'Trade',
                        onChanged: (v) =>
                            setState(() => _selectedProfession = v!),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final worker = entries[index].$1;
                final record = entries[index].$2;
                final status = record?.status ?? AttendanceStatus.absent;
                final site = siteProv.getById(worker.assignedSiteId);

                return AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          WorkerAvatar(
                            name: worker.fullName,
                            photoPath: worker.profilePhotoPath,
                            radius: 21,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  worker.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  '${worker.id} • ${worker.profession} • ${site?.name ?? '-'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge.fromStatus(status.label),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _InfoChip(
                            Icons.login_rounded,
                            'In: ${record?.checkInTime != null ? AppFormatters.time(record!.checkInTime!) : '--'}',
                          ),
                          _InfoChip(
                            Icons.logout_rounded,
                            'Out: ${record?.checkOutTime != null ? AppFormatters.time(record!.checkOutTime!) : '--'}',
                          ),
                          _InfoChip(
                            Icons.schedule_rounded,
                            'Hrs: ${AppFormatters.hours(record?.totalWorkingHours ?? 0)}',
                          ),
                          if ((record?.overtimeHours ?? 0) > 0)
                            _InfoChip(
                              Icons.bolt_rounded,
                              'OT: ${record!.overtimeHours.toStringAsFixed(1)}h',
                            ),
                        ],
                      ),
                      if (record != null && record.gpsCoordinates.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'GPS: ${record.gpsCoordinates}${record.isCorrected ? ' • Admin Corrected' : ''}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      if (record != null && record.remarks.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Note: ${record.remarks}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              _showCorrectAttendanceModal(worker, record),
                          icon: const Icon(Icons.edit_calendar_rounded, size: 17),
                          label: Text(
                            record == null
                                ? 'Mark Attendance'
                                : 'Correct Attendance',
                          ),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.primaryNavy,
                          ),
                        ),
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

  void _showCorrectAttendanceModal(WorkerModel worker, AttendanceModel? existing) {
    AttendanceStatus status = existing?.status ?? AttendanceStatus.present;
    final hoursCtrl = TextEditingController(
      text: (existing?.totalWorkingHours ?? 8.5).toStringAsFixed(1),
    );
    final otCtrl = TextEditingController(
      text: (existing?.overtimeHours ?? 0).toStringAsFixed(1),
    );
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
                  Text(
                    'Update Attendance • ${worker.fullName}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Date: ${AppFormatters.date(_selectedDate)} (Audit log recorded)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<AttendanceStatus>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Attendance Status *',
                    ),
                    items: AttendanceStatus.values
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setSheetState(() {
                        status = v;
                        if (v == AttendanceStatus.present) {
                          hoursCtrl.text = '8.5';
                        } else if (v == AttendanceStatus.halfDay) {
                          hoursCtrl.text = '4.5';
                          otCtrl.text = '0.0';
                        } else {
                          hoursCtrl.text = '0.0';
                          otCtrl.text = '0.0';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: hoursCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Working Hours',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: otCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Overtime Hours',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: reasonCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Mandatory Reason for Correction *',
                      hintText: 'e.g. Verified on site register / biometric offline',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 3) {
                        return 'Reason is mandatory for attendance corrections';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final adminName =
                          context.read<AuthProvider>().currentUser?.fullName ??
                              'Admin';
                      context.read<AttendanceProvider>().adminMarkOrCorrect(
                            workerId: worker.id,
                            date: _selectedDate,
                            newStatus: status,
                            totalWorkingHours:
                                double.tryParse(hoursCtrl.text.trim()) ?? 0,
                            overtimeHours:
                                double.tryParse(otCtrl.text.trim()) ?? 0,
                            reason: reasonCtrl.text.trim(),
                            adminName: adminName,
                          );
                      Navigator.of(ctx).pop();
                      NotificationService.showSuccess(
                        context,
                        'Attendance updated for ${worker.fullName} & audit logged.',
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Save Attendance Correction'),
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

class _MiniCounter extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _MiniCounter(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 16,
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

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.secondaryNavy),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ChipDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final String prefix;
  final String Function(String)? labelMapper;
  final ValueChanged<String?> onChanged;

  const _ChipDropdown({
    required this.value,
    required this.items,
    required this.prefix,
    this.labelMapper,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isDense: true,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          items: items.map((e) {
            final label = labelMapper != null ? labelMapper!(e) : e;
            return DropdownMenuItem(
              value: e,
              child: Text(e == 'All' ? '$prefix: All' : label),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
