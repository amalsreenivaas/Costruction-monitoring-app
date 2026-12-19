import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/worker_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/worker_avatar.dart';

class WorkerProfileScreen extends StatelessWidget {
  const WorkerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final workerId = context.watch<AuthProvider>().currentUser?.workerId ?? '';
    final workerProv = context.watch<WorkerProvider>();
    final worker = workerProv.getById(workerId);

    if (worker == null) {
      return const Scaffold(body: Center(child: Text('Profile unavailable.')));
    }

    final site = context.watch<SiteProvider>().getById(worker.assignedSiteId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Contact Details',
            onPressed: () => _showEditContactSheet(context, worker),
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Profile Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    WorkerAvatar(
                      name: worker.fullName,
                      photoPath: worker.profilePhotoPath,
                      radius: 42,
                      backgroundColor: AppColors.constructionOrange,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: InkWell(
                        onTap: () => _pickProfilePhoto(context, worker),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 16,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  worker.fullName,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${worker.id} • ${worker.profession}',
                  style: const TextStyle(
                    color: AppColors.constructionOrange,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Quick Links
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/worker/transactions'),
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text('Transactions'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/worker/leaves'),
                  icon: const Icon(Icons.beach_access_rounded, size: 18),
                  label: const Text('My Leaves'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Personal & Site Details',
                  actionLabel: 'Edit Contact',
                  onAction: () => _showEditContactSheet(context, worker),
                ),
                const SizedBox(height: 10),
                _Row('Worker ID', worker.id),
                _Row('Mobile Number', worker.mobileNumber),
                _Row(
                  'Alt. Mobile',
                  worker.alternativeMobileNumber ?? 'Not provided',
                ),
                _Row('Emergency Contact', worker.emergencyContact),
                _Row('Profession', worker.profession),
                _Row('Joining Date', AppFormatters.date(worker.joiningDate)),
                _Row('Assigned Site', site?.name ?? 'Unassigned'),
                _Row('Daily Wage', '${AppFormatters.currency(worker.dailyWage)}/day'),
                _Row('Address', worker.address),
              ],
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorRed,
                side: const BorderSide(color: AppColors.errorRed),
              ),
              onPressed: () async {
                final ok = await ConfirmDialog.show(
                  context,
                  title: 'Sign Out',
                  message:
                      'Log out of your Worker account? You can sign in as Admin to see your updates live.',
                  confirmLabel: 'Logout',
                  confirmColor: AppColors.errorRed,
                  icon: Icons.logout_rounded,
                );
                if (ok && context.mounted) {
                  await context.read<AuthProvider>().logout();
                  if (context.mounted) context.go('/login');
                }
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign Out / Switch Role'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickProfilePhoto(BuildContext context, WorkerModel worker) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 80,
      );
      if (picked != null && context.mounted) {
        context.read<WorkerProvider>().updateWorker(
              worker.copyWith(profilePhotoPath: picked.path),
            );
        NotificationService.showSuccess(context, 'Profile photo updated.');
      }
    } catch (_) {
      if (context.mounted) {
        NotificationService.showInfo(
          context,
          'Image picker unavailable on this device.',
        );
      }
    }
  }

  void _showEditContactSheet(BuildContext context, WorkerModel worker) {
    final altCtrl =
        TextEditingController(text: worker.alternativeMobileNumber ?? '');
    final emergencyCtrl = TextEditingController(text: worker.emergencyContact);
    final addressCtrl = TextEditingController(text: worker.address);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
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
                'Update Contact Details',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Wage, site, and profession can only be changed by your contractor.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: altCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: 'Alternative Mobile Number',
                  counterText: '',
                ),
                validator: AppValidators.optionalMobile,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: emergencyCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact *',
                  counterText: '',
                ),
                validator: AppValidators.mobileNumber,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Address *'),
                validator: (v) => AppValidators.requiredField(v, 'Address'),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  context.read<WorkerProvider>().updateWorker(
                        worker.copyWith(
                          alternativeMobileNumber: altCtrl.text.trim().isEmpty
                              ? null
                              : altCtrl.text.trim(),
                          emergencyContact: emergencyCtrl.text.trim(),
                          address: addressCtrl.text.trim(),
                        ),
                      );
                  Navigator.of(ctx).pop();
                  NotificationService.showSuccess(
                    context,
                    'Contact details saved.',
                  );
                },
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
