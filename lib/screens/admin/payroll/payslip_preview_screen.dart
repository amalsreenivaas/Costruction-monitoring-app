import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../providers/payroll_provider.dart';
import '../../../providers/worker_provider.dart';

class PayslipPreviewScreen extends StatelessWidget {
  final String payrollId;

  const PayslipPreviewScreen({super.key, required this.payrollId});

  @override
  Widget build(BuildContext context) {
    final payroll = context.watch<PayrollProvider>().getById(payrollId);
    if (payroll == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payslip Preview')),
        body: const Center(child: Text('Payslip not found.')),
      );
    }

    final worker = context.read<WorkerProvider>().getById(payroll.workerId);
    final fileName = 'BuildTrack_Payslip_${payroll.workerId}_${payroll.month}_${payroll.year}.pdf';

    return Scaffold(
      appBar: AppBar(
        title: Text('Payslip • ${payroll.workerName}'),
      ),
      body: PdfPreview(
        build: (_) => PdfGenerator.buildPayslipPdf(
          payroll: payroll,
          worker: worker,
        ),
        pdfFileName: fileName,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        loadingWidget: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primaryNavy),
              SizedBox(height: 12),
              Text('Generating BuildTrack PDF Payslip...'),
            ],
          ),
        ),
      ),
    );
  }
}
