import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/report_card.dart';

/// Full view of one report. Opened from the Waste Reports list.
/// Task Dispatch can open it too: ReportDetailPage(report: task.report)
class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({super.key, required this.report});

  final WasteReport report;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  late WasteReport _report;

  @override
  void initState() {
    super.initState();
    // Show what we already have straight away; pull down to fetch the latest.
    _report = widget.report;
  }

  Future<void> _refresh() async {
    try {
      final fresh = await ApiService.fetchReport(_report.id);
      if (!mounted) return;
      setState(() => _report = fresh);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException ? error.message : 'Could not refresh: $error',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;

    return Scaffold(
      appBar: AppBar(title: const Text('Report details')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          // Always scrollable so pull-to-refresh works on short reports too.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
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
                    value: report.place.isEmpty ? 'No place name' : report.place,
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