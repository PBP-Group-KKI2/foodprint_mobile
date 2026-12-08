import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/screens/report_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/report_card.dart';
import 'package:foodprint_mobile/widgets/report_map.dart';

/// Full view of one report, with Edit and Delete for its owner (or staff).
/// Task Dispatch can open it too: ReportDetailPage(report: task.report)
class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({super.key, required this.report, this.onChanged});

  final WasteReport report;

  /// Called after the report is edited or deleted, so the list can reload.
  final VoidCallback? onChanged;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  late WasteReport _report;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    // Show what we already have straight away; pull down to fetch the latest.
    _report = widget.report;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refresh() async {
    try {
      final fresh = await ApiService.fetchReport(_report.id);
      if (!mounted) return;
      setState(() => _report = fresh);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is ApiException ? error.message : 'Could not refresh: $error',
      );
    }
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<WasteReport>(
      context,
      MaterialPageRoute(builder: (context) => ReportFormPage(report: _report)),
    );
    if (updated == null || !mounted) return;
    setState(() => _report = updated);
    widget.onChanged?.call();
    _showMessage('Report updated.');
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this report?'),
        content: Text(
          '"${_report.title}" will be removed for everyone. '
          "This can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.severityHigh,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ApiService.deleteReport(_report.id);
      if (!mounted) return;
      widget.onChanged?.call();
      _showMessage('Report deleted.');
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report details'),
        actions: [
          if (report.canManage) ...[
            IconButton(
              tooltip: 'Edit report',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _deleting ? null : _edit,
            ),
            IconButton(
              tooltip: 'Delete report',
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleting ? null : _delete,
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          // Always scrollable so pull-to-refresh works on short reports too.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_deleting) const LinearProgressIndicator(),
            Text(
              report.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.green800,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Tag(
                  label: report.severityLabel,
                  color: severityColor(report.severity),
                ),
                _Tag(label: report.statusLabel, color: AppColors.green700),
                _Tag(label: report.wasteTypeLabel, color: AppColors.green500),
              ],
            ),
            const SizedBox(height: 16),
            if (report.hasLocation) ...[
              _LocationPreview(report: report),
              const SizedBox(height: 12),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  report.description.isEmpty
                      ? 'No description was given.'
                      : report.description,
                  style: report.description.isEmpty
                      ? const TextStyle(
                          color: AppColors.inkSoft,
                          fontStyle: FontStyle.italic,
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Location',
                    value: report.place.isEmpty
                        ? 'No place name'
                        : report.place,
                  ),
                  if (report.hasLocation)
                    _InfoRow(
                      icon: Icons.my_location,
                      label: 'Coordinates',
                      value:
                          '${report.latitude!.toStringAsFixed(5)}, '
                          '${report.longitude!.toStringAsFixed(5)}',
                    ),
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Reported by',
                    value: report.isOwner
                        ? '${report.reporter} (you)'
                        : report.reporter,
                  ),
                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Reported on',
                    value: formatDate(report.createdAt),
                  ),
                  if (report.updatedAt != null)
                    _InfoRow(
                      icon: Icons.update,
                      label: 'Last updated',
                      value: formatDate(report.updatedAt!),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small, non-interactive map with the report's pin.
class _LocationPreview extends StatelessWidget {
  const _LocationPreview({required this.report});

  final WasteReport report;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(report.latitude!, report.longitude!);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 180,
        // IgnorePointer: scrolling the page shouldn't drag the map.
        child: IgnorePointer(
          child: FlutterMap(
            // New key when the pin moves, so the map re-centres after an edit.
            key: ValueKey('${point.latitude},${point.longitude}'),
            options: MapOptions(initialCenter: point, initialZoom: 16),
            children: [
              osmTileLayer(),
              MarkerLayer(markers: [reportPin(point, report.severity)]),
              const OsmAttribution(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
      backgroundColor: color,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.green600),
      title: Text(
        label,
        style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(color: AppColors.ink, fontSize: 15),
      ),
    );
  }
}
