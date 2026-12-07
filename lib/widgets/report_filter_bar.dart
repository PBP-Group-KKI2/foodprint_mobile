import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/report_filters.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

/// Search box plus type / severity / status filters for the Waste Reports
/// page. Same filters as the website's map sidebar.
class ReportFilterBar extends StatefulWidget {
  const ReportFilterBar({
    super.key,
    required this.filters,
    required this.onChanged,
    this.showMineOnly = false,
  });

  final ReportFilters filters;
  final ValueChanged<ReportFilters> onChanged;

  /// "Only mine" needs a signed-in user, so it's hidden for guests.
  final bool showMineOnly;

  @override
  State<ReportFilterBar> createState() => _ReportFilterBarState();
}

class _ReportFilterBarState extends State<ReportFilterBar> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.filters.query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _update(ReportFilters filters) => widget.onChanged(filters);

  void _clearAll() {
    _search.clear();
    _update(const ReportFilters());
  }

  @override
  Widget build(BuildContext context) {
    final filters = widget.filters;

    return Material(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search reports',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: const OutlineInputBorder(),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _update(filters.copyWith(query: ''));
                        },
                      ),
              ),
              // Rebuild so the clear (x) button appears while typing.
              onChanged: (_) => setState(() {}),
              onSubmitted: (value) => _update(filters.copyWith(query: value)),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ChoiceFilter(
                    allLabel: 'All types',
                    value: filters.wasteType,
                    choices: ReportChoices.wasteTypes,
                    onChanged: (value) =>
                        _update(filters.copyWith(wasteType: value)),
                  ),
                  const SizedBox(width: 8),
                  _ChoiceFilter(
                    allLabel: 'All severities',
                    value: filters.severity,
                    choices: ReportChoices.severities,
                    onChanged: (value) =>
                        _update(filters.copyWith(severity: value)),
                  ),
                  const SizedBox(width: 8),
                  _ChoiceFilter(
                    allLabel: 'All statuses',
                    value: filters.status,
                    choices: ReportChoices.statuses,
                    onChanged: (value) =>
                        _update(filters.copyWith(status: value)),
                  ),
                  if (widget.showMineOnly) ...[
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Only mine'),
                      selected: filters.mineOnly,
                      onSelected: (value) =>
                          _update(filters.copyWith(mineOnly: value)),
                    ),
                  ],
                  if (!filters.isEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _clearAll,
                      child: const Text('Clear filters'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A compact dropdown: "All ..." plus one entry per choice.
class _ChoiceFilter extends StatelessWidget {
  const _ChoiceFilter({
    required this.allLabel,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String allLabel;
  final String value;
  final List<ReportChoice> choices;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = value.isNotEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? AppColors.green100 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? AppColors.green600 : AppColors.line,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isDense: true,
            borderRadius: BorderRadius.circular(12),
            items: [
              DropdownMenuItem(value: '', child: Text(allLabel)),
              for (final choice in choices)
                DropdownMenuItem(
                  value: choice.value,
                  child: Text(choice.label),
                ),
            ],
            onChanged: (newValue) => onChanged(newValue ?? ''),
          ),
        ),
      ),
    );
  }
}
