import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../models/payroll_model.dart';
import '../../models/worker_model.dart';
import '../constants/app_constants.dart';
import 'formatters.dart';

class PdfGenerator {
  PdfGenerator._();

  static final PdfColor _navy = PdfColor.fromHex('#172554');
  static final PdfColor _orange = PdfColor.fromHex('#F59E0B');
  static final PdfColor _lightBg = PdfColor.fromHex('#F4F6FA');
  static final PdfColor _border = PdfColor.fromHex('#CBD5E1');
  static final PdfColor _textMuted = PdfColor.fromHex('#475569');
  static final PdfColor _green = PdfColor.fromHex('#16A34A');
  static final PdfColor _red = PdfColor.fromHex('#DC2626');

  static String _rs(double amount) {
    final formatted = AppFormatters.currency(amount).replaceAll('₹', 'Rs. ');
    return formatted;
  }

  /// Builds a clean, contractor-ready PDF payslip document.
  static Future<Uint8List> buildPayslipPdf({
    required PayrollModel payroll,
    WorkerModel? worker,
  }) async {
    final doc = pw.Document(
      title: 'BuildTrack Payslip - ${payroll.workerName}',
      author: AppConstants.companyName,
    );

    final periodLabel = payroll.periodType == PayrollPeriodType.monthly
        ? AppFormatters.monthYear(payroll.year, payroll.month)
        : '${AppFormatters.date(payroll.periodStart)} - ${AppFormatters.date(payroll.periodEnd)}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Banner
              pw.Container(
                padding: const pw.EdgeInsets.all(18),
                decoration: pw.BoxDecoration(
                  color: _navy,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          AppConstants.companyName,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          AppConstants.companyAddress,
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 9,
                          ),
                        ),
                        pw.Text(
                          'Phone: ${AppConstants.companyPhone}  |  GSTIN: ${AppConstants.companyGstin}',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: pw.BoxDecoration(
                            color: _orange,
                            borderRadius: pw.BorderRadius.circular(6),
                          ),
                          child: pw.Text(
                            'SALARY PAYSLIP',
                            style: pw.TextStyle(
                              color: _navy,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          periodLabel,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Ref: ${payroll.id}',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 8.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Worker & Period Details
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: _lightBg,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: _border),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _infoRow('Worker Name', payroll.workerName),
                          _infoRow('Worker ID', payroll.workerId),
                          _infoRow('Profession', payroll.profession),
                          if (worker != null)
                            _infoRow('Mobile', worker.mobileNumber),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 16),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _infoRow('Assigned Site', payroll.siteName),
                          _infoRow('Payroll Period', periodLabel),
                          _infoRow('Payroll Status', payroll.status.label),
                          _infoRow(
                            'Payment Date',
                            payroll.latestPaymentDate != null
                                ? AppFormatters.date(payroll.latestPaymentDate!)
                                : 'Pending',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // Attendance Summary Grid
              pw.Text(
                'ATTENDANCE SUMMARY',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _navy,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: _border),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: _lightBg),
                    children: [
                      _cell('Full Days', bold: true),
                      _cell('Half Days', bold: true),
                      _cell('Absent', bold: true),
                      _cell('Leave', bold: true),
                      _cell('Overtime', bold: true),
                      _cell('Daily Wage', bold: true),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _cell('${payroll.fullDays}'),
                      _cell('${payroll.halfDays}'),
                      _cell('${payroll.absentDays}'),
                      _cell('${payroll.leaveDays}'),
                      _cell('${payroll.overtimeHours.toStringAsFixed(1)} hrs'),
                      _cell(_rs(payroll.dailyWage)),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // Earnings & Deductions Table
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          width: double.infinity,
                          padding: const pw.EdgeInsets.all(8),
                          color: _navy,
                          child: pw.Text(
                            'EARNINGS',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Table(
                          border: pw.TableBorder.all(color: _border),
                          children: [
                            _amountRow(
                              'Full Days (${payroll.fullDays} x ${_rs(payroll.dailyWage)})',
                              _rs(payroll.fullDays * payroll.dailyWage),
                            ),
                            _amountRow(
                              'Half Days (${payroll.halfDays} x ${_rs(payroll.halfDayRate)})',
                              _rs(payroll.halfDays * payroll.halfDayRate),
                            ),
                            _amountRow(
                              'Approved Overtime (${payroll.overtimeHours.toStringAsFixed(1)}h)',
                              _rs(payroll.approvedOvertimeAmount),
                            ),
                            _amountRow(
                              'Other Earnings',
                              _rs(payroll.otherEarnings),
                            ),
                            if (payroll.adjustmentNet > 0)
                              _amountRow(
                                'Authorized Adjustments (+)',
                                _rs(payroll.adjustmentNet),
                              ),
                            _amountRow(
                              'Total Earnings',
                              _rs(payroll.totalEarnings),
                              bold: true,
                              bg: _lightBg,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          width: double.infinity,
                          padding: const pw.EdgeInsets.all(8),
                          color: _red,
                          child: pw.Text(
                            'DEDUCTIONS',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Table(
                          border: pw.TableBorder.all(color: _border),
                          children: [
                            _amountRow(
                              'Advances Deducted',
                              _rs(payroll.advancesDeducted),
                            ),
                            _amountRow(
                              'Other Deductions',
                              _rs(payroll.otherDeductions),
                            ),
                            _amountRow(
                              'Previous Outstanding',
                              _rs(payroll.previousOutstandingApplied),
                            ),
                            if (payroll.adjustmentNet < 0)
                              _amountRow(
                                'Authorized Adjustments (-)',
                                _rs(payroll.adjustmentNet.abs()),
                              ),
                            _amountRow(
                              'Total Deductions',
                              _rs(payroll.totalDeductions),
                              bold: true,
                              bg: _lightBg,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),

              // Net Payable Summary Box
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: _lightBg,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: _navy, width: 1.4),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _summaryBlock('NET SALARY PAYABLE', _rs(payroll.netPayable), _navy),
                    _summaryBlock('AMOUNT PAID', _rs(payroll.amountPaid), _green),
                    _summaryBlock(
                      'REMAINING PAYABLE',
                      _rs(payroll.remainingPayable),
                      payroll.remainingPayable > 0 ? _red : _green,
                    ),
                  ],
                ),
              ),

              if (payroll.payments.isNotEmpty) ...[
                pw.SizedBox(height: 16),
                pw.Text(
                  'PAYMENT HISTORY',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: _navy,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: _border),
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: _lightBg),
                      children: [
                        _cell('Date', bold: true),
                        _cell('Method', bold: true),
                        _cell('Reference', bold: true),
                        _cell('Amount', bold: true),
                      ],
                    ),
                    ...payroll.payments.map(
                      (p) => pw.TableRow(
                        children: [
                          _cell(AppFormatters.date(p.paymentDate)),
                          _cell(p.paymentMethod),
                          _cell(p.referenceNote),
                          _cell(_rs(p.amount), bold: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ],

              pw.Spacer(),
              pw.Divider(color: _border),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Generated by BuildTrack Workforce Management System (${AppConstants.timezoneName})',
                    style: pw.TextStyle(fontSize: 8, color: _textMuted),
                  ),
                  pw.Text(
                    'Authorized Contractor Signature',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: _navy,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  /// Builds a tabular summary PDF for Reports & Attendance Export.
  static Future<Uint8List> buildReportPdf({
    required String title,
    required String subtitle,
    required List<String> headers,
    required List<List<String>> rows,
    String? footerSummary,
  }) async {
    final doc = pw.Document(title: title, author: AppConstants.companyName);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _navy,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      AppConstants.companyName,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      title,
                      style: pw.TextStyle(
                        color: _orange,
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(
                    color: PdfColors.grey200,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows.map((r) => r.map((c) => c.replaceAll('₹', 'Rs.')).toList()).toList(),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: pw.BoxDecoration(color: _navy),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            border: pw.TableBorder.all(color: _border, width: 0.6),
            oddRowDecoration: pw.BoxDecoration(color: _lightBg),
          ),
          if (footerSummary != null) ...[
            pw.SizedBox(height: 12),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: _lightBg,
                border: pw.Border.all(color: _border),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                footerSummary.replaceAll('₹', 'Rs.'),
                style: pw.TextStyle(
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _navy,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  /// Writes an Excel-compatible CSV file locally and returns the saved file path.
  static Future<String> exportCsvLocally({
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    String escape(String value) {
      final clean = value.replaceAll('"', '""');
      return '"$clean"';
    }

    final buffer = StringBuffer();
    buffer.writeln(headers.map(escape).join(','));
    for (final row in rows) {
      buffer.writeln(row.map(escape).join(','));
    }

    final dir = await getApplicationDocumentsDirectory();
    final safeName = fileName.endsWith('.csv') ? fileName : '$fileName.csv';
    final file = File('${dir.path}${Platform.pathSeparator}$safeName');
    await file.writeAsString(buffer.toString());
    return file.path;
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 85,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                fontSize: 9,
                color: _textMuted,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 9.5),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.TableRow _amountRow(
    String label,
    String amount, {
    bool bold = false,
    PdfColor? bg,
  }) {
    return pw.TableRow(
      decoration: bg != null ? pw.BoxDecoration(color: bg) : null,
      children: [
        _cell(label, bold: bold),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: pw.Text(
            amount,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _summaryBlock(String label, String value, PdfColor color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 8,
            color: _textMuted,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 13,
            color: color,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
