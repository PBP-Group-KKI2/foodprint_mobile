import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/report_filters.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/screens/report_detail_page.dart';
import 'package:foodprint_mobile/screens/report_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';
import 'package:foodprint_mobile/widgets/report_card.dart';
import 'package:foodprint_mobile/widgets/report_filter_bar.dart';
import 'package:foodprint_mobile/widgets/report_map.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

/// Reporting & Mapping: every report as a list or as pins on a map, with
/// filters, sign-in, and "Report waste".
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportFilters _filters = const ReportFilters();
  bool _showMap = false;
  late Future<List<WasteReport>> _reports;

  @override
  void initState() {
    super.initState();
    _reports = ApiService.fetchReports(_filters);
  }

  void _reload() {
    setState(() {
      _reports = ApiService.fetchReports(_filters);
    });
  }

  void _applyFilters(ReportFilters filters) {
    _filters = filters;
    _reload();
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await _reports;
    } catch (_) {
      // The FutureBuilder already shows the error; nothing else to do here.
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openReport(WasteReport report) async {
    var changed = false;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ReportDetailPage(report: report, onChanged: () => changed = true),
      ),
    );
    if (changed && mounted) _reload();
  }

  /// Opens the sign-in page. Returns true if the user is signed in afterwards.
  Future<bool> _signIn() async {
    final signedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
    if (signedIn != true || !mounted) return false;
    _showMessage('Signed in as ${AuthService.username}.');
    // Reload so "is_owner" / "can_manage" are filled in for this user.
    _reload();
    return true;
  }

  Future<void> _signOut() async {
    await AuthService.logout();
    if (!mounted) return;
    _showMessage('Signed out.');
    // "Only mine" means nothing without a user.
    _applyFilters(_filters.copyWith(mineOnly: false));
  }

  Future<void> _createReport([LatLng? at]) async {
    if (!AuthService.isLoggedIn && !await _signIn()) return;
    if (!mounted) return;

    final created = await Navigator.push<WasteReport>(
      context,
      MaterialPageRoute(
        builder: (context) => ReportFormPage(initialLocation: at),
      ),
    );
    if (created == null || !mounted) return;
    _showMessage('Report "${created.title}" posted. Thank you!');
    _reload();
  }

  Widget _buildReports(List<WasteReport> reports) {
    if (_showMap) {
      return Stack(
        children: [
          ReportMap(
            reports: reports,
            onReportTap: _openReport,
            onLongPress: _createReport,
          ),
          const Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  'Tap a pin to open the report. '
                  'Press and hold the map to report waste there.',
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (reports.isEmpty) {
      return EmptyView(
        icon: Icons.place_outlined,
        message: _filters.isEmpty
            ? 'No food waste has been reported yet.'
            : 'No reports match these filters.',
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        // Extra bottom space so the last card isn't hidden by the button.
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: reports.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final report = reports[index];
          return ReportCard(report: report, onTap: () => _openReport(report));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Waste Reports'),
        actions: [
          IconButton(
            tooltip: _showMap ? 'Show list' : 'Show map',
            icon: Icon(_showMap ? Icons.view_list : Icons.map_outlined),
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
          if (AuthService.isLoggedIn)
            IconButton(
              tooltip: 'Sign out (${AuthService.username})',
              icon: const Icon(Icons.logout),
              onPressed: _signOut,
            )
          else
            IconButton(
              tooltip: 'Sign in',
              icon: const Icon(Icons.login),
              onPressed: _signIn,
            ),
        ],
      ),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createReport,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Report waste'),
      ),
      body: Column(
        children: [
          ReportFilterBar(
            filters: _filters,
            onChanged: _applyFilters,
            showMineOnly: AuthService.isLoggedIn,
          ),
          Expanded(
            child: FutureBuilder<List<WasteReport>>(
              future: _reports,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }
                return _buildReports(snapshot.data!);
              },
            ),
          ),
        ],
      ),
    );
  }
}
