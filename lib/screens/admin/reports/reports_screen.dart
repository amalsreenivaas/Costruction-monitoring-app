import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../models/advance_model.dart';
import '../../../models/attendance_model.dart';
import '../../../models/payroll_model.dart';
import '../../../providers/advance_provider.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_header.dart';

enum ReportCategory {
  dailyAttendance('Daily Attendance Report'),
  monthlyAttendance('Monthly Attendance Report'),
  workerWiseWage('Worker-wise Wage Report'),
  advanceReport('Advance Report'),
  outstandingAdvance('Outstanding Advance Report'),
  salaryPayment('Salary Payment Report'),
  siteWiseExpense('Site-wise Expenses Report'),
  workerWiseExpense('Worker-wise Expense Report');

  final String title;
  const ReportCategory(this.title);
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportCategory _selected = ReportCategory.siteWiseExpense;
  DateTime _selectedDate = AppFormatters.todayIst();

  @override
  Widget build(BuildContext context) {
    final workerProv = context.watch<WorkerProvider>();
    final siteProv = context.watch<SiteProvider>();
    final attProv = context.watch<AttendanceProvider>();
    final advProv = context.watch<AdvanceProvider>();
    final payrollProv = context.watch<PayrollProvider>();

    final reportData = _buildReportData(
      workerProv: workerProv,
      siteProv: siteProv,
      attProv: attProv,
      advProv: advProv,
      payrollProv: payrollProv,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Export PDF',
            onPressed: () => _exportPdf(reportData),
            icon: const Icon(Icons.picture_as_pdf_rounded),
          ),
          IconButton(
            tooltip: 'Export Excel (CSV)',
            onPressed: () => _exportCsv(reportData),
            icon: const Icon(Icons.table_view_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Report Selector & Date Filter
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<ReportCategory>(
                  initialValue: _selected,
                  decoration: const InputDecoration(
                    labelText: 'Select Report Type',
                    prefixIcon: Icon(Icons.assessment_rounded),
                  ),
                  items: ReportCategory.values
                      .map(
                        (r) => DropdownMenuItem(value: r, child: Text(r.title)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selected = v!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() => _selectedDate = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Reference Date / Month',
                            prefixIcon: Icon(Icons.calendar_today_rounded),
                            isDense: true,
                          ),
                          child: Text(AppFormatters.date(_selectedDate)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () => _exportPdf(reportData),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: const Text('PDF'),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      onPressed: () => _exportCsv(reportData),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('CSV'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Summary Highlight
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryNavy,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selected.title,
                  style: const TextStyle(
                    color: AppColors.constructionOrange,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reportData.summary,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          // Chart Visualization
          if (reportData.chartBars.isNotEmpty) ...[
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Visual Breakdown',
                    subtitle: reportData.chartSubtitle,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 195,
                    child: _ReportBarChart(items: reportData.chartBars),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Report Table Card
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SectionHeader(
                    title: 'Detailed Records (${reportData.rows.length})',
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      AppColors.primaryNavy.withValues(alpha: 0.08),
                    ),
                    columnSpacing: 18,
                    columns: reportData.headers
                        .map(
                          (h) => DataColumn(
                            label: Text(
                              h,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: AppColors.primaryNavy,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    rows: reportData.rows
                        .map(
                          (r) => DataRow(
                            cells: r
                                .map(
                                  (cell) => DataCell(
                                    Text(
                                      cell,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _ReportData _buildReportData({
    required WorkerProvider workerProv,
    required SiteProvider siteProv,
    required AttendanceProvider attProv,
    required AdvanceProvider advProv,
    required PayrollProvider payrollProv,
  }) {
    switch (_selected) {
      case ReportCategory.dailyAttendance:
        final records = attProv.getRecordsForDate(_selectedDate);
        final map = {for (final r in records) r.workerId: r};
        int present = 0, half = 0, leave = 0, absent = 0;
        final rows = workerProv.activeWorkers.map((w) {
          final r = map[w.id];
          final st = r?.status ?? AttendanceStatus.absent;
          if (st == AttendanceStatus.present) present++;
          if (st == AttendanceStatus.halfDay) half++;
          if (st == AttendanceStatus.leave) leave++;
          if (st == AttendanceStatus.absent) absent++;
          return [
            w.id,
            w.fullName,
            w.profession,
            st.label,
            r != null ? '${r.totalWorkingHours.toStringAsFixed(1)}h' : '0h',
          ];
        }).toList();
        return _ReportData(
          headers: const ['ID', 'Worker', 'Trade', 'Status', 'Hours'],
          rows: rows,
          summary:
              '${AppFormatters.date(_selectedDate)}: $present Present • $half Half • $leave Leave • $absent Absent',
          chartSubtitle: 'Worker count by attendance status',
          chartBars: [
            ('Present', present.toDouble(), AppColors.successGreen),
            ('Half Day', half.toDouble(), AppColors.warningAmber),
            ('Leave', leave.toDouble(), AppColors.purpleAccent),
            ('Absent', absent.toDouble(), AppColors.errorRed),
          ],
        );

      case ReportCategory.monthlyAttendance:
        final rows = workerProv.activeWorkers.map((w) {
          final s = attProv.getMonthlySummaryForWorker(
            w.id,
            _selectedDate.year,
            _selectedDate.month,
          );
          return [
            w.id,
            w.fullName,
            '${s['fullDays']}',
            '${s['halfDays']}',
            '${s['absentDays']}',
            '${(s['overtimeHours'] as double).toStringAsFixed(1)}h',
          ];
        }).toList();
        return _ReportData(
          headers: const ['ID', 'Worker', 'Full', 'Half', 'Absent', 'OT'],
          rows: rows,
          summary:
              'Monthly Attendance Muster for ${AppFormatters.monthYear(_selectedDate.year, _selectedDate.month)}',
          chartSubtitle: 'Top 6 workers full days present',
          chartBars: workerProv.activeWorkers.take(6).map((w) {
            final s = attProv.getMonthlySummaryForWorker(
              w.id,
              _selectedDate.year,
              _selectedDate.month,
            );
            return (
              w.fullName.split(' ').first,
              (s['fullDays'] as int).toDouble(),
              AppColors.primaryNavy,
            );
          }).toList(),
        );

      case ReportCategory.workerWiseWage:
        final rows = workerProv.workers.map((w) {
          return [
            w.id,
            w.fullName,
            w.profession,
            AppFormatters.currency(w.dailyWage),
            AppFormatters.currency(w.halfDayRate),
            '${AppFormatters.currency(w.overtimeRate)}/h',
          ];
        }).toList();
        final avgWage = workerProv.workers.isEmpty
            ? 0.0
            : workerProv.workers.fold<double>(0, (s, w) => s + w.dailyWage) /
                workerProv.workers.length;
        return _ReportData(
          headers: const ['ID', 'Worker', 'Trade', 'Daily', 'Half Day', 'OT'],
          rows: rows,
          summary:
              'Average Daily Wage: ${AppFormatters.currency(avgWage)} across ${workerProv.workers.length} workers',
          chartSubtitle: 'Daily wage comparison (first 6 workers)',
          chartBars: workerProv.workers.take(6).map((w) {
            return (
              w.fullName.split(' ').first,
              w.dailyWage,
              AppColors.constructionOrange,
            );
          }).toList(),
        );

      case ReportCategory.advanceReport:
        final reqs = advProv.allRequests;
        final rows = reqs.map((a) {
          return [
            a.id,
            a.workerName,
            AppFormatters.currency(a.requestedAmount),
            a.approvedAmount != null
                ? AppFormatters.currency(a.approvedAmount!)
                : '-',
            AppFormatters.currency(a.paidAmount),
            a.status.label,
          ];
        }).toList();
        return _ReportData(
          headers: const ['Req ID', 'Worker', 'Requested', 'Approved', 'Paid', 'Status'],
          rows: rows,
          summary:
              '${reqs.length} Total Requests • Paid: ${AppFormatters.currency(advProv.totalPaidAdvances)} • Pending: ${advProv.pendingRequestsCount}',
          chartSubtitle: 'Requests by status count',
          chartBars: [
            (
              'Pending',
              reqs.where((r) => r.status == AdvanceStatus.pending).length.toDouble(),
              AppColors.warningAmber,
            ),
            (
              'Approved',
              reqs.where((r) => r.canBePaid).length.toDouble(),
              AppColors.infoBlue,
            ),
            (
              'Paid',
              reqs.where((r) => r.status == AdvanceStatus.paid).length.toDouble(),
              AppColors.successGreen,
            ),
            (
              'Rejected',
              reqs.where((r) => r.status == AdvanceStatus.rejected).length.toDouble(),
              AppColors.errorRed,
            ),
          ],
        );

      case ReportCategory.outstandingAdvance:
        final list = workerProv.workers
            .map((w) => (w, advProv.getOutstandingBalance(w.id)))
            .where((e) => e.$2 > 0)
            .toList()
          ..sort((a, b) => b.$2.compareTo(a.$2));
        return _ReportData(
          headers: const ['ID', 'Worker', 'Trade', 'Outstanding Bal.'],
          rows: list
              .map(
                (e) => [
                  e.$1.id,
                  e.$1.fullName,
                  e.$1.profession,
                  AppFormatters.currency(e.$2),
                ],
              )
              .toList(),
          summary:
              'Total Recoverable Outstanding: ${AppFormatters.currency(advProv.totalOutstandingAdvances)} (${list.length} workers)',
          chartSubtitle: 'Workers with highest outstanding advances',
          chartBars: list
              .take(6)
              .map(
                (e) => (
                  e.$1.fullName.split(' ').first,
                  e.$2,
                  AppColors.errorRed,
                ),
              )
              .toList(),
        );

      case ReportCategory.salaryPayment:
        final list = payrollProv.allPayrolls;
        return _ReportData(
          headers: const ['Worker', 'Period', 'Net Pay', 'Paid', 'Balance', 'Status'],
          rows: list
              .map(
                (p) => [
                  p.workerName,
                  AppFormatters.monthYear(p.year, p.month),
                  AppFormatters.currency(p.netPayable),
                  AppFormatters.currency(p.amountPaid),
                  AppFormatters.currency(p.remainingPayable),
                  p.status.label,
                ],
              )
              .toList(),
          summary:
              'Total Paid: ${AppFormatters.currency(payrollProv.totalSalaryPaid)} • Remaining Due: ${AppFormatters.currency(payrollProv.totalRemainingPayable)}',
          chartSubtitle: 'Paid vs Remaining salary totals',
          chartBars: [
            ('Paid', payrollProv.totalSalaryPaid / 1000, AppColors.successGreen),
            (
              'Pending',
              payrollProv.totalRemainingPayable / 1000,
              AppColors.errorRed,
            ),
          ],
        );

      case ReportCategory.siteWiseExpense:
        final rows = <List<String>>[];
        final bars = <(String, double, Color)>[];
        double grandTotal = 0;
        for (var i = 0; i < siteProv.sites.length; i++) {
          final site = siteProv.sites[i];
          final siteWorkers = siteProv.getWorkersForSite(site.id);
          final workerIds = siteWorkers.map((w) => w.id).toSet();
          final salarySpend = payrollProv.allPayrolls
              .where((p) => workerIds.contains(p.workerId))
              .fold<double>(0, (s, p) => s + p.earnedWages);
          final advOut = siteWorkers.fold<double>(
            0,
            (s, w) => s + advProv.getOutstandingBalance(w.id),
          );
          grandTotal += salarySpend;
          rows.add([
            site.id,
            site.name,
            '${siteWorkers.length}',
            AppFormatters.currency(salarySpend),
            AppFormatters.currency(advOut),
          ]);
          bars.add((
            site.id,
            salarySpend / 1000,
            AppColors.chartColors[i % AppColors.chartColors.length],
          ));
        }
        return _ReportData(
          headers: const ['Site ID', 'Site Name', 'Workers', 'Wage Expense', 'Adv. Bal.'],
          rows: rows,
          summary:
              'Total Site Wage Expenditure: ${AppFormatters.currency(grandTotal)} across ${siteProv.sites.length} sites',
          chartSubtitle: 'Wage expense by site (₹ in thousands)',
          chartBars: bars,
        );

      case ReportCategory.workerWiseExpense:
        final list = workerProv.workers.map((w) {
          final wages = payrollProv
              .getPayrollsForWorker(w.id)
              .fold<double>(0, (s, p) => s + p.earnedWages);
          final paid = payrollProv
              .getPayrollsForWorker(w.id)
              .fold<double>(0, (s, p) => s + p.amountPaid);
          final adv = advProv.getOutstandingBalance(w.id);
          return (w, wages, paid, adv);
        }).toList()
          ..sort((a, b) => b.$2.compareTo(a.$2));

        return _ReportData(
          headers: const ['ID', 'Worker', 'Earned', 'Paid', 'Adv. Bal.'],
          rows: list
              .map(
                (e) => [
                  e.$1.id,
                  e.$1.fullName,
                  AppFormatters.currency(e.$2),
                  AppFormatters.currency(e.$3),
                  AppFormatters.currency(e.$4),
                ],
              )
              .toList(),
          summary:
              'Top Worker Expense: ${list.isNotEmpty ? '${list.first.$1.fullName} (${AppFormatters.currency(list.first.$2)})' : '-'}',
          chartSubtitle: 'Top 6 workers total earned wages (₹ in thousands)',
          chartBars: list
              .take(6)
              .map(
                (e) => (
                  e.$1.fullName.split(' ').first,
                  e.$2 / 1000,
                  AppColors.primaryNavy,
                ),
              )
              .toList(),
        );
    }
  }

  Future<void> _exportPdf(_ReportData data) async {
    final bytes = await PdfGenerator.buildReportPdf(
      title: _selected.title,
      subtitle: AppFormatters.date(_selectedDate),
      headers: data.headers,
      rows: data.rows,
      footerSummary: data.summary,
    );
    if (!mounted) return;
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'BuildTrack_${_selected.name}_${AppFormatters.isoDate(_selectedDate)}.pdf',
    );
  }

  Future<void> _exportCsv(_ReportData data) async {
    try {
      final path = await PdfGenerator.exportCsvLocally(
        fileName:
            'BuildTrack_${_selected.name}_${AppFormatters.isoDate(_selectedDate)}.csv',
        headers: data.headers,
        rows: data.rows,
      );
      if (!mounted) return;
      NotificationService.showSuccess(
        context,
        'Excel-compatible CSV exported to:\n$path',
      );
    } catch (e) {
      if (!mounted) return;
      NotificationService.showError(context, 'CSV export failed: $e');
    }
  }
}

class _ReportData {
  final List<String> headers;
  final List<List<String>> rows;
  final String summary;
  final String chartSubtitle;
  final List<(String, double, Color)> chartBars;

  const _ReportData({
    required this.headers,
    required this.rows,
    required this.summary,
    required this.chartSubtitle,
    required this.chartBars,
  });
}

class _ReportBarChart extends StatelessWidget {
  final List<(String, double, Color)> items;

  const _ReportBarChart({required this.items});

  @override
  Widget build(BuildContext context) {
    final maxVal = items
        .map((e) => e.$2)
        .fold<double>(0, (m, v) => v > m ? v : m);
    final maxY = maxVal <= 0 ? 10.0 : maxVal * 1.25;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(0),
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= items.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    items[idx].$1,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(items.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: items[i].$2,
                color: items[i].$3,
                width: 24,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }),
      ),
    );
  }
}
