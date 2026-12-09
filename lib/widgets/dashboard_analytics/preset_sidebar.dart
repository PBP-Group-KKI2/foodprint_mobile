import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/dashboard_preset.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

/// Right-side drawer that lists saved presets
/// Allows create, edit, and delete presets
class PresetSidebar extends StatelessWidget {
  const PresetSidebar({
    super.key,
    required this.isLoggedIn,
    required this.isLoading,
    required this.presets,
    required this.onCreate,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
    required this.onRetry,
    required this.onLogin,
    this.activePresetId,
    this.error,
    this.needsLogin = false,
    this.onClear,
  });

  final bool isLoggedIn;
  final bool isLoading;
  final List<DashboardPreset> presets;
  final int? activePresetId;
  final Object? error;
  final bool needsLogin;
  final VoidCallback onCreate;
  final ValueChanged<DashboardPreset> onSelect;
  final ValueChanged<DashboardPreset> onEdit;
  final ValueChanged<DashboardPreset> onDelete;
  final VoidCallback onRetry;
  final VoidCallback onLogin;
  final VoidCallback? onClear;

  bool get _requiresAuth => !isLoggedIn || needsLogin;

  String _choiceLabel(List<ReportChoice> choices, String? value) {
    final raw = (value ?? '').trim();
    for (final choice in choices) {
      if (choice.value == raw) return choice.label;
    }
    return raw;
  }

  String _describe(DashboardPreset preset) {
    final parts = [
      (preset.city ?? '').trim(),
      (preset.district ?? '').trim(),
      _choiceLabel(ReportChoices.wasteTypes, preset.wasteType),
      _choiceLabel(ReportChoices.severities, preset.severity),
    ].where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? 'All reports' : parts.join(' · ');
  }

  Widget _buildBody() {
    if (_requiresAuth) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 40, color: AppColors.inkSoft),
              const SizedBox(height: 12),
              const Text(
                'Sign in to save and manage presets.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: onLogin, child: const Text('Sign in')),
            ],
          ),
        ),
      );
    }
    if (isLoading && presets.isEmpty) return const LoadingView();
    if (error != null && presets.isEmpty) {
      return ErrorView(error: error!, onRetry: onRetry);
    }
    if (presets.isEmpty) {
      return const EmptyView(
        icon: Icons.bookmark_border,
        message: 'No presets yet. Tap "New Preset" to create one.',
      );
    }

    return Column(
      children: [
        if (isLoading) const LinearProgressIndicator(minHeight: 3),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: presets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final preset = presets[index];
              final selected = preset.id == activePresetId;
              return ListTile(
                selected: selected,
                selectedTileColor: AppColors.green100,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: selected ? AppColors.green600 : AppColors.line,
                  ),
                ),
                title: Text(
                  preset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _describe(preset),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onSelect(preset),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) =>
                      action == 'edit' ? onEdit(preset) : onDelete(preset),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: AppColors.severityHigh),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: AppColors.green800,
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Saved Presets',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            if (!_requiresAuth)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: onCreate,
                      icon: const Icon(Icons.add),
                      label: const Text('New Preset'),
                    ),
                    if (activePresetId != null && onClear != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: onClear,
                        child: const Text('Clear Active Preset'),
                      ),
                    ],
                  ],
                ),
              ),
            const Divider(height: 1, color: AppColors.line),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }
}