import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../models/site_model.dart';
import '../../../providers/site_provider.dart';
import '../../../services/notification_service.dart';

class SiteFormScreen extends StatefulWidget {
  final String? siteId;

  const SiteFormScreen({super.key, this.siteId});

  @override
  State<SiteFormScreen> createState() => _SiteFormScreenState();
}

class _SiteFormScreenState extends State<SiteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _siteId;
  final _nameCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _gpsCtrl = TextEditingController(text: '18.5600° N, 73.7800° E');

  DateTime _startDate = AppFormatters.todayIst();
  DateTime _endDate = AppFormatters.todayIst().add(const Duration(days: 365));
  SiteStatus _status = SiteStatus.ongoing;

  bool get _isEditing => widget.siteId != null;

  @override
  void initState() {
    super.initState();
    final siteProv = context.read<SiteProvider>();
    if (_isEditing) {
      final existing = siteProv.getById(widget.siteId!);
      if (existing != null) {
        _siteId = existing.id;
        _nameCtrl.text = existing.name;
        _clientCtrl.text = existing.clientName;
        _addressCtrl.text = existing.address;
        _descCtrl.text = existing.description;
        _gpsCtrl.text = existing.gpsCoordinates;
        _startDate = existing.startDate;
        _endDate = existing.expectedCompletionDate;
        _status = existing.status;
        return;
      }
    }
    _siteId = siteProv.nextSiteId();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _clientCtrl.dispose();
    _addressCtrl.dispose();
    _descCtrl.dispose();
    _gpsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate.add(const Duration(days: 180));
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final siteProv = context.read<SiteProvider>();
    final site = SiteModel(
      id: _siteId,
      name: _nameCtrl.text.trim(),
      clientName: _clientCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      startDate: _startDate,
      expectedCompletionDate: _endDate,
      status: _status,
      description: _descCtrl.text.trim(),
      gpsCoordinates: _gpsCtrl.text.trim(),
    );

    if (_isEditing) {
      siteProv.updateSite(site);
      NotificationService.showSuccess(context, '${site.name} updated.');
    } else {
      siteProv.addSite(site);
      NotificationService.showSuccess(context, '${site.name} (${site.id}) created.');
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Site ($_siteId)' : 'New Construction Site'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryNavy.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Site ID: $_siteId',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryNavy,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Site Name *',
                prefixIcon: Icon(Icons.apartment_rounded),
              ),
              validator: (v) => AppValidators.requiredField(v, 'Site Name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clientCtrl,
              decoration: const InputDecoration(
                labelText: 'Client Name *',
                prefixIcon: Icon(Icons.business_rounded),
              ),
              validator: (v) => AppValidators.requiredField(v, 'Client Name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Site Address *',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (v) => AppValidators.requiredField(v, 'Site Address'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Project Start Date',
                        prefixIcon: Icon(Icons.calendar_today_rounded),
                      ),
                      child: Text(AppFormatters.date(_startDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Expected Completion',
                        prefixIcon: Icon(Icons.event_available_rounded),
                      ),
                      child: Text(AppFormatters.date(_endDate)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SiteStatus>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Site Status',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: SiteStatus.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _gpsCtrl,
              decoration: const InputDecoration(
                labelText: 'GPS Coordinates (Demo Placeholder)',
                prefixIcon: Icon(Icons.my_location_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Project Description *',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              validator: (v) => AppValidators.requiredField(v, 'Description'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_rounded),
                label: Text(_isEditing ? 'Update Site' : 'Create Site'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
