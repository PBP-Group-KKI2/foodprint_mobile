import 'package:material_ui/material_ui.dart';
import 'package:foodprint_mobile/models/analytics_summary.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

class AnalyticsSummaryView extends StatelessWidget {
  const AnalyticsSummaryView({super.key, required this.summary});

  final AnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Total Reports',
                value: summary.totalReports
              )
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Total Resolved Reports',
                value: summary.resolvedReports,
              )
            )
          ]
        ),
        const SizedBox(height: 12),
        BreakdownCard(
          title: 'By Waste Type',
          items: summary.byWasteType,
          total: summary.totalReports,
        ),
        const SizedBox(height: 12),
        BreakdownCard(
          title: 'By Severity',
          items: summary.bySeverity,
          total: summary.totalReports,
        ),
        const SizedBox(height: 12),
        BreakdownCard(
          title: 'By City',
          items: summary.byCity,
          total: summary.totalReports,
        ),
        const SizedBox(height: 12),
        BreakdownCard(
          title: 'By District',
          items: summary.byDistrict,
          total: summary.totalReports,
        ),
      ],
    );
  }
}

/// Widget for a KPI (Key Performance Indicator) such as Total Reports and Total Resolved Reports
class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.inkSoft)),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.green800,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget for a waste report count by category such as city, district, waste type, and severity
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({super.key, required this.title, required this.items, required this.total});

  final String title;
  final List<CountItem> items;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Text(
                'No data.',
                style: TextStyle(color: AppColors.inkSoft),
              ),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(item.label)),
                        Text('${item.total}'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: total > 0
                          ? (item.total / total).clamp(0.0, 1.0)
                          : 0.0,
                      minHeight: 6,
                      color: AppColors.green600,
                      backgroundColor: AppColors.green100,
                      borderRadius: BorderRadius.circular(3),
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