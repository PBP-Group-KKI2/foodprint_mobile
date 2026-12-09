import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'package:foodprint_mobile/models/reward_status.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/screens/location_picker_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/geocoding_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

/// Create a report, or edit one when [report] is given. Needs a signed-in
/// user. Pops with the saved [WasteReport].
ValueNotifier<int> userPointsNotifier = ValueNotifier<int>(0);

class ReportFormPage extends StatefulWidget {
  const ReportFormPage({super.key, this.report, this.initialLocation});

  /// The report to edit; null means "new report".
  final WasteReport? report;

  /// Start a new report at this point (e.g. after a long-press on the map).
  final LatLng? initialLocation;

  @override
  State<ReportFormPage> createState() => _ReportFormPageState();
}

class _ReportFormPageState extends State<ReportFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _locationName;
  late final TextEditingController _city;
  late final TextEditingController _district;

  // Same defaults as the website form.
  String _wasteType = 'FOOD';
  String _severity = 'MEDIUM';

  LatLng? _location;
  String? _locationError;
  bool _lookingUpArea = false;
  bool _submitting = false;
  Map<String, String> _serverErrors = const {};

  RewardStatus? _rewardStatus;

  bool get _isEdit => widget.report != null;

  @override
  void initState() {
    super.initState();
    final report = widget.report;
    _title = TextEditingController(text: report?.title ?? '');
    _description = TextEditingController(text: report?.description ?? '');
    _locationName = TextEditingController(text: report?.locationName ?? '');
    _city = TextEditingController(text: report?.city ?? '');
    _district = TextEditingController(text: report?.district ?? '');

    if (report != null) {
      if (report.wasteType.isNotEmpty) _wasteType = report.wasteType;
      if (report.severity.isNotEmpty) _severity = report.severity;
      if (report.hasLocation) {
        _location = LatLng(report.latitude!, report.longitude!);
      }
    } else if (widget.initialLocation != null) {
      _location = widget.initialLocation;
      _lookingUpArea = true;
      _lookUpArea(widget.initialLocation!);
    }

    _loadRewardStatus();
  }

  Future<void> _loadRewardStatus() async {
    try {
      final status = await ApiService.fetchRewards();
      if (!mounted) return;
      setState(() => _rewardStatus = status);
      userPointsNotifier.value = status.userPoints;
    } catch (_) {
      // Leave _rewardStatus null in tests or offline states; fallback handles points.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _locationName.dispose();
    _city.dispose();
    _district.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Fill in city and district from the pin, like the website does.
  Future<void> _lookUpArea(LatLng point) async {
    final area = await GeocodingService.reverse(point.latitude, point.longitude);
    if (!mounted || _location != point) return;
    setState(() {
      _lookingUpArea = false;
      if (area.city.isNotEmpty) _city.text = area.city;
      if (area.district.isNotEmpty) _district.text = area.district;
    });
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerPage(initial: _location),
      ),
    );
    if (picked == null || !mounted || picked == _location) return;

    setState(() {
      _location = picked;
      _locationError = null;
      _lookingUpArea = true;
    });
    await _lookUpArea(picked);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final location = _location;
    setState(() {
      _serverErrors = const {};
      _locationError = location == null
          ? 'Pick the location on the map.'
          : null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || location == null) return;

    final data = <String, dynamic>{
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'waste_type': _wasteType,
      'severity': _severity,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'location_name': _locationName.text.trim(),
      'city': _city.text.trim(),
      'district': _district.text.trim(),
    };

    setState(() => _submitting = true);
    try {
      final saved = _isEdit
          ? await ApiService.updateReport(widget.report!.id, data)
          : await ApiService.createReport(data);
      if (!mounted) return;

      if (!_isEdit) {
        final earned = _rewardStatus?.pointsPerReport ?? 10;
        final basePoints = _rewardStatus?.userPoints ?? userPointsNotifier.value;
        userPointsNotifier.value = basePoints + earned;
      }

      Navigator.pop(context, saved);
    } on ApiValidationException catch (error) {
      if (!mounted) return;
      setState(() => _serverErrors = error.fieldErrors);
      _showMessage(error.message);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(
        error.needsLogin
            ? 'You need to sign in again before saving.'
            : error.message,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _decoration(String label, String field, {String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
        // Errors sent back by the server (shown when local checks pass).
        errorText: _serverErrors[field],
      );

  @override
  Widget build(BuildContext context) {
    final location = _location;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit report' : 'Report food waste'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: Icon(
                  location == null
                      ? Icons.add_location_alt_outlined
                      : Icons.place,
                  color: location == null
                      ? AppColors.green600
                      : AppColors.severityHigh,
                ),
                title: Text(
                  location == null ? 'Pick the location' : 'Location',
                ),
                subtitle: Text(
                  location == null
                      ? 'Tap to open the map'
                      : '${location.latitude.toStringAsFixed(5)}, '
                            '${location.longitude.toStringAsFixed(5)}'
                            '${_lookingUpArea ? ' · finding the area…' : ''}',
                ),
                trailing: Text(
                  location == null ? '' : 'Change',
                  style: const TextStyle(color: AppColors.green700),
                ),
                onTap: _submitting ? null : _pickLocation,
              ),
            ),
            if (_locationError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Text(
                  _locationError!,
                  style: const TextStyle(
                    color: AppColors.severityHigh,
                    fontSize: 12,
                  ),
                ),
              )
            else
              // Keep this slot so the fields below keep their state (and
              // their validation errors) when the location error appears.
              const SizedBox.shrink(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: _decoration(
                'Title',
                'title',
                hint: 'e.g. Leftover rice behind the canteen',
              ),
              textInputAction: TextInputAction.next,
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return 'Enter a title.';
                if (text.length < 3) {
                  return 'Title must be at least 3 characters.';
                }
                if (text.length > 120) {
                  return 'Keep the title under 120 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              decoration: _decoration('Description (optional)', 'description'),
              minLines: 2,
              maxLines: 5,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _wasteType,
              decoration: _decoration('Type of waste', 'waste_type'),
              items: [
                for (final choice in ReportChoices.wasteTypes)
                  DropdownMenuItem(
                    value: choice.value,
                    child: Text(choice.label),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _wasteType = value ?? 'FOOD'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _severity,
              decoration: _decoration('Severity', 'severity'),
              items: [
                for (final choice in ReportChoices.severities)
                  DropdownMenuItem(
                    value: choice.value,
                    child: Text(choice.label),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _severity = value ?? 'MEDIUM'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationName,
              decoration: _decoration(
                'Place name (optional)',
                'location_name',
                hint: 'e.g. Kantin FASILKOM',
              ),
              textInputAction: TextInputAction.next,
              validator: (value) => (value ?? '').trim().length > 200
                  ? 'Keep the place name under 200 characters.'
                  : null,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _city,
                    decoration: _decoration('City', 'city'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _district,
                    decoration: _decoration('District', 'district'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'City and district fill in from the pin. You can change them.',
              style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_isEdit ? Icons.save_outlined : Icons.send),
            label: Text(_isEdit ? 'Save changes' : 'Post report'),
          ),
        ),
      ),
    );
  }
}