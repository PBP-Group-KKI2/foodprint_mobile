import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/screens/task_detail_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';
import 'package:foodprint_mobile/widgets/report_card.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';
import 'package:foodprint_mobile/widgets/task_widgets.dart';

/// Task Dispatch, like /tasks/ on the website: "Pending" lists reports nobody
/// has claimed yet, "My tasks" lists the reports this official claimed.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final _refresh = _Refresh();

  @override
  void dispose() {
    _refresh.dispose();
    super.dispose();
  }

  /// Someone signed in or out: rebuild and reload both tabs.
  void _authChanged() {
    if (!mounted) return;
    setState(() {});
    _refresh.all();
  }

  Future<void> _signIn() async {
    if (await signInForTasks(context)) _authChanged();
  }

  Future<void> _signOut() async {
    await AuthService.logout();
    if (!mounted) return;
    showMessage(context, 'You are signed out.');
    _authChanged();
  }

  Future<void> _switchAccount() async {
    await AuthService.logout();
    if (!mounted) return;
    _authChanged();
    await _signIn();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = AuthService.isLoggedIn;
    final canDispatch = signedIn && AuthService.isDispatcher;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Task Dispatch'),
          actions: [
            if (signedIn)
              IconButton(
                tooltip: 'Sign out (${AuthService.username})',
                icon: const Icon(Icons.logout),
                onPressed: _signOut,
              ),
          ],
          bottom: canDispatch
              ? const TabBar(
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.green100,
                  indicatorColor: AppColors.amber,
                  tabs: [
                    Tab(text: 'Pending'),
                    Tab(text: 'My tasks'),
                  ],
                )
              : null,
        ),
        drawer: const LeftDrawer(),
        body: !signedIn
            ? MessageView(
                icon: Icons.lock_outline,
                title: 'Sign in required',
                message:
                    'Task Dispatch is for officials. Sign in with your '
                    'official account to claim and manage collection tasks.',
                action: FilledButton.icon(
                  onPressed: _signIn,
                  icon: const Icon(Icons.login),
                  label: const Text('Sign in'),
                ),
              )
            : !canDispatch
            ? MessageView(
                icon: Icons.block_outlined,
                title: 'Officials only',
                message:
                    'Only officials can manage collection tasks. '
                    'You are signed in as ${AuthService.username}.',
                action: OutlinedButton.icon(
                  onPressed: _switchAccount,
                  icon: const Icon(Icons.switch_account_outlined),
                  label: const Text('Sign in with another account'),
                ),
              )
            : TabBarView(
                children: [
                  _PendingTab(refresh: _refresh, onAuthChanged: _authChanged),
                  _MyTasksTab(refresh: _refresh, onAuthChanged: _authChanged),
                ],
              ),
      ),
    );
  }
}

/// Tells the tabs to reload after something changed elsewhere.
class _Refresh {
  final pending = ValueNotifier<int>(0);
  final mine = ValueNotifier<int>(0);

  void all() {
    pending.value++;
    mine.value++;
  }

  void dispose() {
    pending.dispose();
    mine.dispose();
  }
}

// ============================================================
// Pending reports
// ============================================================

class _PendingData {
  _PendingData(this.reports, this.openTaskCount);

  final List<WasteReport> reports;
  int openTaskCount;
}

class _PendingTab extends StatefulWidget {
  const _PendingTab({required this.refresh, required this.onAuthChanged});

  final _Refresh refresh;

  /// Called after signing in again from an error.
  final VoidCallback onAuthChanged;

  @override
  State<_PendingTab> createState() => _PendingTabState();
}

class _PendingTabState extends State<_PendingTab>
    with AutomaticKeepAliveClientMixin {
  static const _sorts = {
    'severity': 'Most severe first',
    'oldest': 'Oldest first',
    'newest': 'Newest first',
  };
  static const _severityRank = {'HIGH': 0, 'MEDIUM': 1};

  late Future<_PendingData> _data;
  final _search = TextEditingController();
  String? _type;
  String? _severity;
  String? _city;
  String _sort = 'severity';
  final Set<int> _claiming = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _data = _load();
    widget.refresh.pending.addListener(_reload);
  }

  @override
  void dispose() {
    widget.refresh.pending.removeListener(_reload);
    _search.dispose();
    super.dispose();
  }

  Future<_PendingData> _load() async {
    final results = await Future.wait([
      ApiService.fetchPendingReports(),
      ApiService.fetchMyTasks(),
    ]);
    return _PendingData(
      results[0] as List<WasteReport>,
      (results[1] as List<CollectionTask>).length,
    );
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _data = _load();
    });
  }

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty ||
      _type != null ||
      _severity != null ||
      _city != null;

  List<WasteReport> _visible(List<WasteReport> reports) {
    final query = _search.text.trim().toLowerCase();
    final visible = reports.where((report) {
      if (_type != null && report.wasteTypeLabel != _type) return false;
      if (_severity != null && report.severity != _severity) return false;
      if (_city != null && report.city != _city) return false;
      if (query.isEmpty) return true;
      return [
        report.title,
        report.description,
        report.locationName,
        report.city,
        report.district,
      ].any((text) => text.toLowerCase().contains(query));
    }).toList();

    int byDate(WasteReport a, WasteReport b) =>
        a.createdAt.compareTo(b.createdAt);
    visible.sort(switch (_sort) {
      'oldest' => byDate,
      'newest' => (a, b) => byDate(b, a),
      _ => (a, b) {
        final rank = (_severityRank[a.severity] ?? 2).compareTo(
          _severityRank[b.severity] ?? 2,
        );
        return rank != 0 ? rank : byDate(a, b);
      },
    });
    return visible;
  }

  Future<void> _claim(_PendingData data, WasteReport report) async {
    setState(() => _claiming.add(report.id));
    try {
      final task = await ApiService.claimReport(report.id);
      if (!mounted) return;
      setState(() {
        data.reports.remove(report);
        data.openTaskCount++;
      });
      widget.refresh.mine.value++;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'You claimed “${report.title}”. '
              'Add a pickup date when you know it.',
            ),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () => _openTask(task.id),
            ),
          ),
        );
    } on ApiException catch (error) {
      if (!mounted) return;
      showMessage(context, error.message);
      // 409: someone else was faster, so refresh the list.
      _reload();
    } finally {
      if (mounted) setState(() => _claiming.remove(report.id));
    }
  }

  Future<void> _openTask(int taskId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => TaskDetailPage(taskId: taskId)),
    );
    widget.refresh.all();
  }

  Future<void> _showFilters(List<WasteReport> reports) async {
    List<String> distinct(Iterable<String> values) =>
        values.where((v) => v.isNotEmpty).toSet().toList()..sort();
    final types = distinct(reports.map((r) => r.wasteTypeLabel));
    final cities = distinct(reports.map((r) => r.city));
    final severities = {for (final r in reports) r.severity: r.severityLabel};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          void update(VoidCallback change) {
            setSheetState(change);
            setState(() {});
          }

          Widget dropdown(
            String label,
            String? value,
            String anyLabel,
            Map<String, String> options,
            ValueChanged<String?> onChanged,
          ) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String?>(
                initialValue: value,
                decoration: InputDecoration(
                  labelText: label,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(anyLabel)),
                  for (final option in options.entries)
                    DropdownMenuItem(
                      value: option.key,
                      child: Text(option.value),
                    ),
                ],
                onChanged: (value) => update(() => onChanged(value)),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Filters', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                dropdown('Type', _type, 'All types', {
                  for (final t in types) t: t,
                }, (v) => _type = v),
                dropdown(
                  'Severity',
                  _severity,
                  'Any severity',
                  severities,
                  (v) => _severity = v,
                ),
                dropdown('City', _city, 'All cities', {
                  for (final c in cities) c: c,
                }, (v) => _city = v),
                DropdownButtonFormField<String>(
                  initialValue: _sort,
                  decoration: const InputDecoration(
                    labelText: 'Sort',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final sort in _sorts.entries)
                      DropdownMenuItem(
                        value: sort.key,
                        child: Text(sort.value),
                      ),
                  ],
                  onChanged: (value) => update(() => _sort = value!),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => update(() {
                        _type = _severity = _city = null;
                        _sort = 'severity';
                        _search.clear();
                      }),
                      child: const Text('Reset'),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<_PendingData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return TaskErrorView(
            error: snapshot.error!,
            onRetry: _reload,
            onSignedIn: widget.onAuthChanged,
          );
        }
        final data = snapshot.data!;
        final reports = _visible(data.reports);
        final openTasks = data.openTaskCount;

        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _data;
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionHeader(
                title: 'Pending reports',
                subtitle:
                    'Waste sightings nobody has claimed yet. '
                    'Claim one to put it on your task list.',
                trailing: Text(
                  '${data.reports.length} pending · $openTasks open '
                  'task${openTasks == 1 ? '' : 's'} for you',
                  style: const TextStyle(
                    color: AppColors.green700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      decoration: InputDecoration(
                        hintText: 'Search title or place',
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
                                onPressed: () =>
                                    setState(() => _search.clear()),
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Filters',
                    onPressed: () => _showFilters(data.reports),
                    icon: Badge(
                      isLabelVisible:
                          _type != null || _severity != null || _city != null,
                      child: const Icon(Icons.tune),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (reports.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: MessageView(
                    icon: Icons.check_circle_outline,
                    title: _hasFilters ? 'No matches' : 'All clear',
                    message: _hasFilters
                        ? 'No pending reports match these filters.'
                        : 'No pending reports right now. '
                              'Everything has been claimed.',
                  ),
                ),
              for (final report in reports)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ReportCard(
                    report: report,
                    footer: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Reported ${timeAgo(report.createdAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        FilledButton(
                          onPressed: _claiming.contains(report.id)
                              ? null
                              : () => _claim(data, report),
                          child: _claiming.contains(report.id)
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Claim'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// My tasks
// ============================================================

class _MyTasksTab extends StatefulWidget {
  const _MyTasksTab({required this.refresh, required this.onAuthChanged});

  final _Refresh refresh;

  /// Called after signing in again from an error.
  final VoidCallback onAuthChanged;

  @override
  State<_MyTasksTab> createState() => _MyTasksTabState();
}

class _MyTasksTabState extends State<_MyTasksTab>
    with AutomaticKeepAliveClientMixin {
  bool _showClosed = false;
  late Future<List<CollectionTask>> _tasks;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tasks = ApiService.fetchMyTasks(closed: _showClosed);
    widget.refresh.mine.addListener(_reload);
  }

  @override
  void dispose() {
    widget.refresh.mine.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _tasks = ApiService.fetchMyTasks(closed: _showClosed);
    });
  }

  Future<void> _open(CollectionTask task) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => TaskDetailPage(taskId: task.id)),
    );
    // Something may have changed (update, close, release), so refresh both tabs.
    widget.refresh.all();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        await _tasks;
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: _showClosed ? 'Closed tasks' : 'My tasks',
            subtitle: _showClosed
                ? 'Reports you collected and closed.'
                : 'Reports you claimed. Update them as the pickup goes on, '
                      'then close them when the area is clean.',
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Open')),
              ButtonSegment(value: true, label: Text('Closed')),
            ],
            selected: {_showClosed},
            onSelectionChanged: (selection) {
              _showClosed = selection.first;
              _reload();
            },
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<CollectionTask>>(
            future: _tasks,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: LoadingView(),
                );
              }
              if (snapshot.hasError) {
                return TaskErrorView(
                  error: snapshot.error!,
                  onRetry: _reload,
                  onSignedIn: widget.onAuthChanged,
                );
              }
              final tasks = snapshot.data!;
              if (tasks.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: _showClosed
                      ? const MessageView(
                          icon: Icons.inventory_2_outlined,
                          title: 'Nothing here yet',
                          message: "You haven't closed any tasks yet.",
                        )
                      : MessageView(
                          icon: Icons.local_shipping_outlined,
                          title: 'Nothing here yet',
                          message:
                              'You have no open tasks. '
                              'Claim a pending report to get started.',
                          action: FilledButton(
                            onPressed: () =>
                                DefaultTabController.of(context).animateTo(0),
                            child: const Text('See pending reports'),
                          ),
                        ),
                );
              }
              return Column(
                children: [
                  for (final task in tasks)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TaskTile(task: task, onTap: () => _open(task)),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task, required this.onTap});

  final CollectionTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final report = task.report;
    final scheduledFor = task.scheduledFor;
    final closedAt = task.closedAt;
    final when = closedAt != null
        ? 'Closed ${formatDate(closedAt)}'
        : scheduledFor != null
        ? 'Pickup ${formatDay(scheduledFor)}'
        : 'No pickup date yet';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 10),
                child: SeverityDot(severity: report.severity),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.isOpen
                          ? '$when · claimed ${timeAgo(task.claimedAt)}'
                          : when,
                    ),
                    if (report.place.isNotEmpty)
                      Text(
                        report.place,
                        style: const TextStyle(color: AppColors.inkSoft),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TaskStatusChip(status: task.status, label: task.statusLabel),
            ],
          ),
        ),
      ),
    );
  }
}
