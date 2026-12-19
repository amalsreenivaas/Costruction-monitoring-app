import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/worker_model.dart';
import '../../../providers/site_provider.dart';
import '../../../providers/worker_provider.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/worker_avatar.dart';

class WorkerFormScreen extends StatefulWidget {
  final String? workerId; // null => Add Worker, non-null => Edit Worker

  const WorkerFormScreen({super.key, this.workerId});

  @override
  State<WorkerFormScreen> createState() => _WorkerFormScreenState();
}

class _WorkerFormScreenState extends State<WorkerFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _workerId;
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _altMobileCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _dailyWageCtrl = TextEditingController();
  final _emergencyCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController(text: AppConstants.demoWorkerPassword);

  String _gender = AppConstants.genders.first;
  String _profession = AppConstants.professions.first;
  String _assignedSiteId = '';
  DateTime _joiningDate = AppFormatters.todayIst();
  WorkerStatus _status = WorkerStatus.active;
  String? _photoPath;

  bool get _isEditing => widget.workerId != null;

  @override
  void initState() {
    super.initState();
    final workerProv = context.read<WorkerProvider>();
    final siteProv = context.read<SiteProvider>();
    _assignedSiteId = siteProv.sites.isNotEmpty ? siteProv.sites.first.id : '';

    if (_isEditing) {
      final existing = workerProv.getById(widget.workerId!);
      if (existing != null) {
        _workerId = existing.id;
        _nameCtrl.text = existing.fullName;
        _mobileCtrl.text = existing.mobileNumber;
        _altMobileCtrl.text = existing.alternativeMobileNumber ?? '';
        _addressCtrl.text = existing.address;
        _dailyWageCtrl.text = existing.dailyWage.toStringAsFixed(0);
        _emergencyCtrl.text = existing.emergencyContact;
        _usernameCtrl.text = existing.username;
        _passwordCtrl.text = existing.password;
        _gender = existing.gender;
        _profession = existing.profession;
        _assignedSiteId = existing.assignedSiteId;
        _joiningDate = existing.joiningDate;
        _status = existing.status;
        _photoPath = existing.profilePhotoPath;
        return;
      }
    }

    _workerId = workerProv.nextWorkerId();
    _dailyWageCtrl.text =
        (AppConstants.defaultDailyWages[_profession] ?? 800).toStringAsFixed(0);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _altMobileCtrl.dispose();
    _addressCtrl.dispose();
    _dailyWageCtrl.dispose();
    _emergencyCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 600,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() => _photoPath = picked.path);
      }
    } catch (_) {
      if (mounted) {
        NotificationService.showInfo(
          context,
          'Image picker unavailable on this device/emulator.',
        );
      }
    }
  }

  Future<void> _pickJoiningDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _joiningDate,
      firstDate: DateTime(2015),
      lastDate: AppFormatters.todayIst().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _joiningDate = picked);
    }
  }

  void _saveWorker() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final workerProv = context.read<WorkerProvider>();
    final dailyWage = double.parse(_dailyWageCtrl.text.trim());
    final hourly = (dailyWage / 8).roundToDouble();
    final overtime = ((dailyWage / 8) * 1.5).roundToDouble();
    final halfDay = (dailyWage / 2).roundToDouble();

    final worker = WorkerModel(
      id: _workerId,
      fullName: _nameCtrl.text.trim(),
      mobileNumber: _mobileCtrl.text.trim(),
      alternativeMobileNumber: _altMobileCtrl.text.trim().isEmpty
          ? null
          : _altMobileCtrl.text.trim(),
      profilePhotoPath: _photoPath,
      gender: _gender,
      address: _addressCtrl.text.trim(),
      profession: _profession,
      joiningDate: _joiningDate,
      dailyWage: dailyWage,
      monthlySalary: dailyWage * 26,
      hourlyWage: hourly,
      overtimeRate: overtime,
      halfDayRate: halfDay,
      assignedSiteId: _assignedSiteId,
      emergencyContact: _emergencyCtrl.text.trim(),
      status: _status,
      username: _usernameCtrl.text.trim().toLowerCase(),
      password: _passwordCtrl.text.trim(),
    );

    if (_isEditing) {
      workerProv.updateWorker(worker);
      NotificationService.showSuccess(
        context,
        '${worker.fullName} updated successfully.',
      );
    } else {
      workerProv.addWorker(worker);
      NotificationService.showSuccess(
        context,
        '${worker.fullName} (${worker.id}) added to workforce.',
      );
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final sites = context.watch<SiteProvider>().sites;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Worker ($_workerId)' : 'Add New Worker'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Profile Photo & Auto Worker ID
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      WorkerAvatar(
                        name: _nameCtrl.text.isEmpty ? 'NW' : _nameCtrl.text,
                        photoPath: _photoPath,
                        radius: 44,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: InkWell(
                          onTap: () => _showPhotoOptions(),
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: const BoxDecoration(
                              color: AppColors.constructionOrange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 18,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Worker ID: $_workerId (Auto-Generated)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _SectionLabel('Personal Information'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full Name *',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) => AppValidators.requiredField(v, 'Full Name'),
              onChanged: (v) {
                if (!_isEditing && _usernameCtrl.text.isEmpty) {
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _mobileCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number *',
                      counterText: '',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: AppValidators.mobileNumber,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _altMobileCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Alt. Mobile',
                      counterText: '',
                      prefixIcon: Icon(Icons.phone_android_outlined),
                    ),
                    validator: AppValidators.optionalMobile,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: const InputDecoration(
                      labelText: 'Gender *',
                      prefixIcon: Icon(Icons.wc_rounded),
                    ),
                    items: AppConstants.genders
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v!),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _emergencyCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Emergency Contact *',
                      counterText: '',
                      prefixIcon: Icon(Icons.emergency_outlined),
                    ),
                    validator: AppValidators.mobileNumber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Residential Address *',
                prefixIcon: Icon(Icons.home_outlined),
              ),
              validator: (v) => AppValidators.requiredField(v, 'Address'),
            ),

            const SizedBox(height: 22),
            _SectionLabel('Work & Wage Details'),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _profession,
              decoration: const InputDecoration(
                labelText: 'Profession / Skill *',
                prefixIcon: Icon(Icons.construction_rounded),
              ),
              items: AppConstants.professions
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _profession = v;
                  if (!_isEditing) {
                    final suggested = AppConstants.defaultDailyWages[v] ?? 750;
                    _dailyWageCtrl.text = suggested.toStringAsFixed(0);
                  }
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dailyWageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily Wage (₹) *',
                      prefixText: '₹ ',
                      prefixIcon: Icon(Icons.currency_rupee_rounded),
                    ),
                    validator: (v) =>
                        AppValidators.positiveAmount(v, 'Daily Wage'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: _pickJoiningDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Joining Date *',
                        prefixIcon: Icon(Icons.calendar_today_rounded),
                      ),
                      child: Text(
                        AppFormatters.date(_joiningDate),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: sites.any((s) => s.id == _assignedSiteId)
                  ? _assignedSiteId
                  : (sites.isNotEmpty ? sites.first.id : null),
              decoration: const InputDecoration(
                labelText: 'Assigned Construction Site *',
                prefixIcon: Icon(Icons.apartment_rounded),
              ),
              items: sites
                  .map(
                    (s) => DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        s.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _assignedSiteId = v ?? ''),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<WorkerStatus>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Worker Status *',
                prefixIcon: Icon(Icons.verified_user_outlined),
              ),
              items: WorkerStatus.values
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(s.label),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),

            const SizedBox(height: 22),
            _SectionLabel('Worker Login Credentials (Demo)'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _usernameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Login Username *',
                      hintText: 'e.g. vikram01',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                    validator: AppValidators.username,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _passwordCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Login Password *',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                    validator: AppValidators.password,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saveWorker,
                icon: Icon(_isEditing ? Icons.save_rounded : Icons.check_rounded),
                label: Text(_isEditing ? 'Save Changes' : 'Add Worker'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
            if (_photoPath != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.errorRed,
                ),
                title: const Text(
                  'Remove Photo',
                  style: TextStyle(color: AppColors.errorRed),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  setState(() => _photoPath = null);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppColors.primaryNavy,
      ),
    );
  }
}
