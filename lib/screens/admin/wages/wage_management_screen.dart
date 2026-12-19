import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/wage_model.dart';
import '../../../models/worker_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/worker_avatar.dart';

class WageManagementScreen extends StatefulWidget {
  const WageManagementScreen({super.key});

  @override
  State<WageManagementScreen> createState() => _WageManagementScreenState();
}

class _WageManagementScreenState extends State<WageManagementScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final workerProv = context.watch<WorkerProvider>();
    final workers = workerProv.workers.where((w) {
      final q = _search.trim().toLowerCase();
      return q.isEmpty ||
          w.fullName.toLowerCase().contains(q) ||
          w.profession.toLowerCase().contains(q) ||
          w.id.toLowerCase().contains(q);
    }).toList();
    final history = workerProv.getWageHistory();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wage Management'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Worker Wage Rates'),
              Tab(text: 'Wage History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Current Worker Rates
            Column(
              children: [
                Container(
                  color: AppColors.white,
                  padding: const EdgeInsets.all(14),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search worker or profession...',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: workers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final w = workers[index];
                      return AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                WorkerAvatar(
                                  name: w.fullName,
                                  photoPath: w.profilePhotoPath,
                                  radius: 21,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.fullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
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
                                ElevatedButton(
                                  onPressed: () => _showUpdateWageSheet(w),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  child: const Text(
                                    'Edit Rate',
                                    style: TextStyle(fontSize: 12.5),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _RateItem('Daily', '${AppFormatters.currency(w.dailyWage)}/d'),
                                  _RateItem(
                                    'Monthly',
                                    AppFormatters.compactCurrency(
                                      w.monthlySalary ?? w.dailyWage * 26,
                                    ),
                                  ),
                                  _RateItem('Hourly', '${AppFormatters.currency(w.hourlyWage)}/h'),
                                  _RateItem('OT Rate', '${AppFormatters.currency(w.overtimeRate)}/h'),
                                  _RateItem('Half Day', AppFormatters.currency(w.halfDayRate)),
                                ],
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

            // Tab 2: Wage History
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final h = history[index];
                return AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${h.workerName} (${h.workerId})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            AppFormatters.date(h.effectiveDate),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Daily: ${AppFormatters.currency(h.dailyWage)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.successGreen,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'Half: ${AppFormatters.currency(h.halfDayRate)}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          Text(
                            'OT: ${AppFormatters.currency(h.overtimeRate)}/h',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          Text(
                            'Type: ${h.wageType.label}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${h.reason} • By ${h.changedBy}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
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

  void _showUpdateWageSheet(WorkerModel worker) {
    WageType wageType = WageType.daily;
    final dailyCtrl =
        TextEditingController(text: worker.dailyWage.toStringAsFixed(0));
    final monthlyCtrl = TextEditingController(
      text: (worker.monthlySalary ?? worker.dailyWage * 26).toStringAsFixed(0),
    );
    final hourlyCtrl =
        TextEditingController(text: worker.hourlyWage.toStringAsFixed(0));
    final otCtrl =
        TextEditingController(text: worker.overtimeRate.toStringAsFixed(0));
    final halfCtrl =
        TextEditingController(text: worker.halfDayRate.toStringAsFixed(0));
    final reasonCtrl = TextEditingController();
    DateTime effectiveDate = AppFormatters.todayIst();
    final formKey = GlobalKey<FormState>();

    void syncFromDaily(String val) {
      final d = double.tryParse(val);
      if (d != null && d > 0) {
        monthlyCtrl.text = (d * 26).toStringAsFixed(0);
        hourlyCtrl.text = (d / 8).round().toString();
        otCtrl.text = ((d / 8) * 1.5).round().toString();
        halfCtrl.text = (d / 2).round().toString();
      }
    }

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
                    'Update Wage • ${worker.fullName}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'New rates apply automatically to future payroll calculations.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<WageType>(
                    initialValue: wageType,
                    decoration: const InputDecoration(labelText: 'Primary Wage Basis'),
                    items: WageType.values
                        .map(
                          (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                        )
                        .toList(),
                    onChanged: (v) => setSheetState(() => wageType = v!),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: dailyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Daily Wage (₹) *',
                            prefixText: '₹ ',
                          ),
                          onChanged: syncFromDaily,
                          validator: (v) =>
                              AppValidators.positiveAmount(v, 'Daily Wage'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: monthlyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Monthly Salary (₹)',
                            prefixText: '₹ ',
                          ),
                          onChanged: (val) {
                            if (wageType == WageType.monthly) {
                              final m = double.tryParse(val);
                              if (m != null && m > 0) {
                                final d = (m / 26).round();
                                dailyCtrl.text = '$d';
                                hourlyCtrl.text = (d / 8).round().toString();
                                otCtrl.text = ((d / 8) * 1.5).round().toString();
                                halfCtrl.text = (d / 2).round().toString();
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: hourlyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Hourly (₹)',
                            prefixText: '₹ ',
                          ),
                          validator: (v) =>
                              AppValidators.positiveAmount(v, 'Hourly Rate'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: otCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'OT / hr (₹)',
                            prefixText: '₹ ',
                          ),
                          validator: (v) =>
                              AppValidators.positiveAmount(v, 'OT Rate'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: halfCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Half Day (₹)',
                            prefixText: '₹ ',
                          ),
                          validator: (v) =>
                              AppValidators.positiveAmount(v, 'Half-Day Rate'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: effectiveDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setSheetState(() => effectiveDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Effective Date',
                        prefixIcon: Icon(Icons.calendar_today_rounded),
                      ),
                      child: Text(AppFormatters.date(effectiveDate)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Reason for Revision *',
                      hintText: 'e.g. Performance increment / skill upgrade',
                    ),
                    validator: (v) => AppValidators.requiredField(v, 'Reason'),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final admin =
                          context.read<AuthProvider>().currentUser?.fullName ??
                              'Admin';
                      context.read<WorkerProvider>().updateWage(
                            workerId: worker.id,
                            wageType: wageType,
                            dailyWage: double.parse(dailyCtrl.text.trim()),
                            monthlySalary:
                                double.tryParse(monthlyCtrl.text.trim()),
                            hourlyWage: double.parse(hourlyCtrl.text.trim()),
                            overtimeRate: double.parse(otCtrl.text.trim()),
                            halfDayRate: double.parse(halfCtrl.text.trim()),
                            effectiveDate: effectiveDate,
                            changedBy: admin,
                            reason: reasonCtrl.text.trim(),
                          );
                      Navigator.of(ctx).pop();
                      NotificationService.showSuccess(
                        context,
                        'Updated wage for ${worker.fullName} to ${AppFormatters.currency(double.parse(dailyCtrl.text.trim()))}/day.',
                      );
                    },
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Save New Wage Rate'),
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

class _RateItem extends StatelessWidget {
  final String label;
  final String value;

  const _RateItem(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryNavy,
          ),
        ),
      ],
    );
  }
}
