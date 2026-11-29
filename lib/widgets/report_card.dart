import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';

/// Pin and chip colour for a severity value (LOW / MEDIUM / HIGH).
Color severityColor(String severity) => switch (severity) {
  'HIGH' => AppColors.severityHigh,
  'MEDIUM' => AppColors.severityMedium,
  _ => AppColors.severityLow,
};

class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, this.footer, this.onTap});

  final WasteReport report;
  final Widget? footer;

  /// Optional: what happens when the card is tapped (e.g. open the detail page).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Chip(
                    label: Text(report.severityLabel),
                    labelStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                    backgroundColor: severityColor(report.severity),
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Text('${report.wasteTypeLabel} · ${report.statusLabel}'),
              if (report.place.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    report.place,
                    style: const TextStyle(color: AppColors.inkSoft),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Reported by ${report.reporter} on ${formatDate(report.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (footer != null) ...[const Divider(height: 24), footer!],
            ],
          ),
        ),
      ),
    );
  }
}