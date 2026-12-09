import 'package:material_ui/material_ui.dart';
import 'package:foodprint_mobile/models/dashboard_preset.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

/// Creates or edits a DashboardPreset, popping with the saved preset
class PresetFormPage extends StatefulWidget {
  const PresetFormPage({
    super.key,
    this.initialPreset,
    this.cities = const [],
    this.districts = const [],
  });

  final DashboardPreset? initialPreset;
  final List<String> cities;
  final List<String> districts;

  bool get isEditing => initialPreset != null;

  @override
  State<PresetFormPage> createState() => _PresetFormPageState();
}

class _PresetFormPageState extends State<PresetFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;

  late String _city;
  late String _district;
  late String _wasteType;
  late String _severity;

  bool _submitting = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    final preset = widget.initialPreset;
    _name = TextEditingController(text: preset?.name ?? '');
    _city = (preset?.city ?? '').trim();
    _district = (preset?.district ?? '').trim();
    _wasteType = (preset?.wasteType ?? '').trim();
    _severity = (preset?.severity ?? '').trim();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final draft = DashboardPreset(
      id: widget.initialPreset?.id ?? 0,
      name: _name.text.trim(),
      city: _city,
      district: _district,
      wasteType: _wasteType,
      severity: _severity,
    );

    setState(() => _submitting = true);
    try {
      final saved = widget.isEditing
          ? await ApiService.updatePreset(widget.initialPreset!.id, draft)
          : await ApiService.createPreset(draft);
      if (!mounted) return;
      Navigator.pop(context, saved);
    } on ApiValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fieldErrors;
        _error = e.message;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.needsLogin ? 'Please sign in to view saved presets.' : e.message;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cityOptions = {for (final c in widget.cities) c: c};
    final districtOptions = {for (final d in widget.districts) d: d};
    final wasteTypeOptions = {
      for (final c in ReportChoices.wasteTypes) c.value: c.label,
    };
    final severityOptions = {
      for (final c in ReportChoices.severities) c.value: c.label,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Preset' : 'New Preset'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _name,
              enabled: !_submitting,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Preset Name',
                hintText: 'e.g. Jakarta Selatan Analysis',
                errorText: _fieldErrors['name'],
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return 'Preset name is required.';
                if (text.length > 100) return 'Maximum 100 characters.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _ChoiceDropdown(
              label: 'City',
              allLabel: 'All cities',
              value: _city,
              options: cityOptions,
              errorText: _fieldErrors['city'],
              enabled: !_submitting,
              onChanged: (v) => setState(() => _city = v),
            ),
            const SizedBox(height: 16),
            _ChoiceDropdown(
              label: 'District',
              allLabel: 'All districts',
              value: _district,
              options: districtOptions,
              errorText: _fieldErrors['district'],
              enabled: !_submitting,
              onChanged: (v) => setState(() => _district = v),
            ),
            const SizedBox(height: 16),
            _ChoiceDropdown(
              label: 'Waste Type',
              allLabel: 'All waste types',
              value: _wasteType,
              options: wasteTypeOptions,
              errorText: _fieldErrors['waste_type'],
              enabled: !_submitting,
              onChanged: (v) => setState(() => _wasteType = v),
            ),
            const SizedBox(height: 16),
            _ChoiceDropdown(
              label: 'Severity',
              allLabel: 'All severities',
              value: _severity,
              options: severityOptions,
              errorText: _fieldErrors['severity'],
              enabled: !_submitting,
              onChanged: (v) => setState(() => _severity = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.severityHigh),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.isEditing ? 'Save Changes' : 'Create Preset'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceDropdown extends StatelessWidget {
  const _ChoiceDropdown({
    required this.label,
    required this.allLabel,
    required this.value,
    required this.options,
    required this.onChanged,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final String allLabel;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Keep any existing saved value selectable when editing an older preset
    final entries = Map<String, String>.from(options);
    if (value.isNotEmpty && !entries.containsKey(value)) {
      entries[value] = value;
    }

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          isExpanded: true,
          items: [
            DropdownMenuItem(value: '', child: Text(allLabel)),
            for (final entry in entries.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: enabled ? (v) => onChanged(v ?? '') : null,
        ),
      ),
    );
  }
}