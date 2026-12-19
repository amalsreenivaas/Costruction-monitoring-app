import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/attendance_model.dart';
import '../../../models/site_model.dart';
import '../../../models/worker_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class SiteDetailScreen extends StatelessWidget {
  final String siteId;

  const SiteDetailScreen({super.key, required this.siteId});

  @override
  Widget build(BuildContext context) {
    final siteProv = context.watch<SiteProvider>();
    final workerProv = context.watch<WorkerProvider>();
    final attProv = context.watch<AttendanceProvider>();

    final site = siteProv.getById(siteId);
    if (site == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Site Details')),
        body: const Center(child: Text('Construction site not found.')),
      );
    }

    final siteWorkers = siteProv.getWorkersForSite(site.id);
    final otherWorkers =
        workerProv.activeWorkers.where((w) => w.assignedSiteId != site.id).toList();
    final presentCount = attProv.todayRecords
        .where(
          (r) =>
              r.siteId == site.id &&
              (r.status == AttendanceStatus.present ||
                  r.status == AttendanceStatus.halfDay),
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(site.id),
        actions: [
          IconButton(
            tooltip: 'Edit Site',
            onPressed: () => context.push('/admin/sites/edit/${site.id}'),
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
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
                      child: Text(
                        site.name,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge.fromStatus(site.status.label),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Client: ${site.clientName}',
                  style: const TextStyle(
                    color: AppColors.constructionOrange,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  site.address,
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.82),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _BannerStat('Workers', '${siteWorkers.length}'),
                    const SizedBox(width: 16),
                    _BannerStat('Present Today', '$presentCount'),
                    const SizedBox(width: 16),
                    _BannerStat(
                      'Target End',
                      AppFormatters.shortDate(site.expectedCompletionDate),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Project Details'),
                const SizedBox(height: 10),
                Text(
                  site.description,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const Divider(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Start: ${AppFormatters.date(site.startDate)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'GPS: ${site.gpsCoordinates}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          SectionHeader(
            title: 'Assigned Workers (${siteWorkers.length})',
            subtitle: 'Tap Transfer to move a worker to another site',
            actionLabel: otherWorkers.isNotEmpty ? 'Assign Worker' : null,
            onAction: otherWorkers.isNotEmpty
                ? () => _showAssignWorkerDialog(context, site, otherWorkers)
                : null,
          ),
          const SizedBox(height: 10),

          if (siteWorkers.isEmpty)
            const AppCard(
              child: Text(
                'No workers currently assigned to this site.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ...siteWorkers.map((worker) {
              final todayAtt = attProv.getTodayForWorker(worker.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => context.push('/admin/workers/${worker.id}'),
                  child: Row(
                    children: [
                      WorkerAvatar(
                        name: worker.fullName,
                        photoPath: worker.profilePhotoPath,
                        radius: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              worker.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              '${worker.id} • ${worker.profession} • ${AppFormatters.currency(worker.dailyWage)}/day',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            StatusBadge.fromStatus(
                              todayAtt?.status.label ?? 'Not Checked In',
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: siteProv.sites.length > 1
                            ? () => _showTransferDialog(
                                  context,
                                  worker,
                                  site,
                                  siteProv.sites,
                                )
                            : null,
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Transfer'),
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

  void _showTransferDialog(
    BuildContext context,
    WorkerModel worker,
    SiteModel currentSite,
    List<SiteModel> allSites,
  ) {
    final targets = allSites.where((s) => s.id != currentSite.id).toList();
    String selectedTargetId = targets.first.id;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Transfer ${worker.fullName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Site: ${currentSite.name}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: selectedTargetId,
                decoration: const InputDecoration(labelText: 'Transfer To Site'),
                items: targets
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => selectedTargetId = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<SiteProvider>().transferWorker(
                      workerId: worker.id,
                      targetSiteId: selectedTargetId,
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  '${worker.fullName} transferred successfully.',
                );
              },
              child: const Text('Confirm Transfer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignWorkerDialog(
    BuildContext context,
    SiteModel targetSite,
    List<WorkerModel> availableWorkers,
  ) {
    String selectedWorkerId = availableWorkers.first.id;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Assign Worker to Site'),
          content: DropdownButtonFormField<String>(
            initialValue: selectedWorkerId,
            decoration: const InputDecoration(labelText: 'Select Worker'),
            items: availableWorkers
                .map(
                  (w) => DropdownMenuItem(
                    value: w.id,
                    child: Text(
                      '${w.fullName} (${w.profession})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => selectedWorkerId = v!),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<SiteProvider>().transferWorker(
                      workerId: selectedWorkerId,
                      targetSiteId: targetSite.id,
                    );
                Navigator.of(ctx).pop();
                NotificationService.showSuccess(
                  context,
                  'Worker assigned to ${targetSite.name}.',
                );
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;

  const _BannerStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors.white.withValues(alpha: 0.72),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}
