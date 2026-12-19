import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/attendance_model.dart';
import '../../../models/site_model.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';

class SiteListScreen extends StatelessWidget {
  const SiteListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final siteProv = context.watch<SiteProvider>();
    final attProv = context.watch<AttendanceProvider>();
    final sites = siteProv.sites;

    return Scaffold(
      appBar: AppBar(
        title: Text('Construction Sites (${sites.length})'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/sites/add'),
        icon: const Icon(Icons.add_business_rounded),
        label: const Text(
          'Add Site',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: sites.isEmpty
          ? EmptyState(
              icon: Icons.location_city_rounded,
              title: 'No Construction Sites',
              message: 'Add your first construction project site to assign workers.',
              actionLabel: 'Add Site',
              onAction: () => context.push('/admin/sites/add'),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              itemCount: sites.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final site = sites[index];
                final workers = siteProv.getWorkersForSite(site.id);
                final presentCount = attProv.todayRecords
                    .where(
                      (r) =>
                          r.siteId == site.id &&
                          (r.status == AttendanceStatus.present ||
                              r.status == AttendanceStatus.halfDay),
                    )
                    .length;

                return AppCard(
                  onTap: () => context.push('/admin/sites/${site.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryNavy.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.apartment_rounded,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  site.name,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${site.id} • ${site.clientName}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge.fromStatus(site.status.label),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              site.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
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
                            _SiteMetric(
                              icon: Icons.groups_rounded,
                              label: 'Assigned',
                              value: '${workers.length} workers',
                            ),
                            _SiteMetric(
                              icon: Icons.check_circle_rounded,
                              label: 'Present Today',
                              value: '$presentCount / ${workers.length}',
                              color: AppColors.successGreen,
                            ),
                            _SiteMetric(
                              icon: Icons.event_rounded,
                              label: 'Target',
                              value: AppFormatters.shortDate(
                                site.expectedCompletionDate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _SiteMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SiteMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.color = AppColors.primaryNavy,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
