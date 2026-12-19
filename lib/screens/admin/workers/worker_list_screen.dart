import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/worker_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/worker_avatar.dart';

class WorkerListScreen extends StatefulWidget {
  const WorkerListScreen({super.key});

  @override
  State<WorkerListScreen> createState() => _WorkerListScreenState();
}

class _WorkerListScreenState extends State<WorkerListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedProfession = 'All';
  String _selectedStatus = 'All';
  String _selectedSiteId = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workerProv = context.watch<WorkerProvider>();
    final siteProv = context.watch<SiteProvider>();
    final advProv = context.watch<AdvanceProvider>();

    final filtered = workerProv.workers.where((w) {
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          w.fullName.toLowerCase().contains(q) ||
          w.id.toLowerCase().contains(q) ||
          w.mobileNumber.contains(q);
      final matchesProf = _selectedProfession == 'All' ||
          w.profession == _selectedProfession;
      final matchesStatus = _selectedStatus == 'All' ||
          (_selectedStatus == 'Active' && w.isActive) ||
          (_selectedStatus == 'Inactive' && !w.isActive);
      final matchesSite =
          _selectedSiteId == 'All' || w.assignedSiteId == _selectedSiteId;
      return matchesSearch && matchesProf && matchesStatus && matchesSite;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Workers (${filtered.length})'),
        actions: [
          IconButton(
            tooltip: 'Wage Management',
            onPressed: () => context.push('/admin/wages'),
            icon: const Icon(Icons.currency_rupee_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/workers/add'),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Add Worker',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Search & Filters Container
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by worker name, ID (WRK0001) or phone...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterDropdown(
                        label: 'Profession',
                        value: _selectedProfession,
                        items: ['All', ...AppConstants.professions],
                        onChanged: (v) =>
                            setState(() => _selectedProfession = v!),
                      ),
                      const SizedBox(width: 8),
                      _FilterDropdown(
                        label: 'Status',
                        value: _selectedStatus,
                        items: const ['All', 'Active', 'Inactive'],
                        onChanged: (v) => setState(() => _selectedStatus = v!),
                      ),
                      const SizedBox(width: 8),
                      _FilterDropdown(
                        label: 'Site',
                        value: _selectedSiteId,
                        items: ['All', ...siteProv.sites.map((s) => s.id)],
                        labelMapper: (id) {
                          if (id == 'All') return 'All Sites';
                          return siteProv.getById(id)?.name ?? id;
                        },
                        onChanged: (v) => setState(() => _selectedSiteId = v!),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.person_search_rounded,
                    title: 'No Workers Found',
                    message:
                        'Try adjusting your search or filters, or add a new construction worker.',
                    actionLabel: 'Add Worker',
                    onAction: () => context.push('/admin/workers/add'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final worker = filtered[index];
                      final site = siteProv.getById(worker.assignedSiteId);
                      final balance = advProv.getOutstandingBalance(worker.id);

                      return AppCard(
                        onTap: () =>
                            context.push('/admin/workers/${worker.id}'),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            WorkerAvatar(
                              name: worker.fullName,
                              photoPath: worker.profilePhotoPath,
                              radius: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          worker.fullName,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      StatusBadge.fromStatus(
                                        worker.status.label,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${worker.id} • ${worker.profession}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.secondaryNavy,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: Text(
                                          site?.name ?? 'Unassigned',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${AppFormatters.currency(worker.dailyWage)}/day',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryNavy,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (balance > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.warningSoft,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'Adv: ${AppFormatters.currency(balance)}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.warningAmber,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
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
}

class _FilterDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final String Function(String)? labelMapper;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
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
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          items: items.map((item) {
            final text = labelMapper != null ? labelMapper!(item) : item;
            return DropdownMenuItem(
              value: item,
              child: Text(
                item == 'All' ? '$label: All' : text,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
