import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/analytics_summary.dart';
import 'package:foodprint_mobile/models/dashboard_preset.dart';

import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/screens/preset_form_page.dart';

import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

import 'package:foodprint_mobile/theme/app_theme.dart';

import 'package:foodprint_mobile/widgets/dashboard_analytics/preset_sidebar.dart';
import 'package:foodprint_mobile/widgets/dashboard_analytics/summary_cards.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  late Future<AnalyticsSummary> _summary;
  DashboardPreset? _activePreset;

  static const _ignoredLocations = {'unknown', 'unspecified', 'none', '-'};

  List<String> _cities = const [];
  List<String> _districts = const [];

  List<DashboardPreset> _presets = const [];
  bool _loadingPresets = false;
  Object? _presetsError;
  bool _presetsNeedLogin = false;

  @override
  void initState() {
    super.initState();
    _summary = _fetchSummary();
    if (AuthService.isLoggedIn) _loadPresets();
  }

  List<String> _extractLocations(List<CountItem> items) {
    return items
        .map((item) => item.label.trim())
        .where(
          (label) =>
              label.isNotEmpty &&
              !_ignoredLocations.contains(label.toLowerCase()),
        )
        .toSet()
        .toList()
      ..sort();
  }

  Future<AnalyticsSummary> _fetchSummary() async {
    final summary = await ApiService.fetchAnalyticsSummary(
      presetId: _activePreset?.id,
    );
    if (_activePreset == null && mounted) {
      _cities = _extractLocations(summary.byCity);
      _districts = _extractLocations(summary.byDistrict);
    }
    return summary;
  }

  void _reloadSummary() {
    setState(() {
      _summary = _fetchSummary();
    });
  }

  Future<void> _loadPresets() async {
    if (!AuthService.isLoggedIn) {
      setState(() {
        _presets = const [];
        _presetsError = null;
        _presetsNeedLogin = false;
      });
      return;
    }

    setState(() {
      _loadingPresets = true;
      _presetsError = null;
      _presetsNeedLogin = false;
    });
    try {
      final fetched = await ApiService.fetchPresets();
      if (!mounted) return;
      setState(() => _presets = fetched);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _presetsError = e;
        _presetsNeedLogin = e.needsLogin;
      });
    } finally {
      if (mounted) setState(() => _loadingPresets = false);
    }
  }

  void _selectPreset(DashboardPreset preset) {
    _scaffoldKey.currentState?.closeEndDrawer();
    setState(() {
      _activePreset = preset;
      _summary = _fetchSummary();
    });
  }

  void _clearPreset() {
    setState(() {
      _activePreset = null;
      _summary = _fetchSummary();
    });
  }

  /// Opens PresetFormPage on top of the sidebar
  /// Returning will lead back to the open drawer with the updated preset list
  Future<void> _openPresetForm([DashboardPreset? preset]) async {
    final saved = await Navigator.push<DashboardPreset>(
      context,
      MaterialPageRoute(
        builder: (_) => PresetFormPage(
          initialPreset: preset,
          cities: _cities,
          districts: _districts)
      ),
    );
    if (!mounted || saved == null) return;

    await _loadPresets();
    if (!mounted) return;
    if (_activePreset?.id == saved.id) {
      setState(() {
        _activePreset = saved;
        _summary = _fetchSummary();
      });
    }
  }

  Future<void> _deletePreset(DashboardPreset preset) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete preset?'),
        content: Text('Are you sure on deleting "${preset.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.severityHigh,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ApiService.deletePreset(preset.id);
      if (!mounted) return;
      if (_activePreset?.id == preset.id) _clearPreset();
      await _loadPresets();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _openLogin() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (mounted && (ok == true || AuthService.isLoggedIn)) {
      await _loadPresets();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 10),
            child: Tooltip(
                message: 'View Presets',
                child: TextButton.icon(
                  onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  icon: Icon(
                    _activePreset != null
                        ? Icons.bookmarks
                        : Icons.bookmarks_outlined,
                  ),
                  label: const Text('Presets'),
                ),
            ),
          ),
        ],
      ),
      drawer: const LeftDrawer(),
      endDrawer: PresetSidebar(
        isLoggedIn: AuthService.isLoggedIn,
        isLoading: _loadingPresets,
        presets: _presets,
        activePresetId: _activePreset?.id,
        error: _presetsError,
        needsLogin: _presetsNeedLogin,
        onCreate: () => _openPresetForm(),
        onSelect: _selectPreset,
        onEdit: _openPresetForm,
        onDelete: _deletePreset,
        onRetry: _loadPresets,
        onLogin: _openLogin,
        onClear: _activePreset == null
            ? null
            : () {
                _scaffoldKey.currentState?.closeEndDrawer();
                _clearPreset();
              },
      ),
      onEndDrawerChanged: (opened) {
        if (opened) _loadPresets();
      },
      body: Column(
        children: [
          if (_activePreset != null)
            Material(
              color: AppColors.green100,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.bookmark,
                      size: 18,
                      color: AppColors.green700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Preset: ${_activePreset!.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.green800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _clearPreset,
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: FutureBuilder<AnalyticsSummary>(
              future: _summary,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    error: snapshot.error!,
                    onRetry: _reloadSummary,
                  );
                }
                final summary = snapshot.data!;
                if (summary.totalReports == 0) {
                  return EmptyView(
                    icon: Icons.bar_chart_outlined,
                    message: _activePreset != null
                        ? 'No reports match this preset.'
                        : 'There are no reports yet.',
                  );
                }
                return AnalyticsSummaryView(summary: summary);
              },
            ),
          ),
        ],
      ),
    );
  }
}