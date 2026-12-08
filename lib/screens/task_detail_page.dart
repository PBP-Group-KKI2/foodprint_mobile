import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/screens/task_close_page.dart';
import 'package:foodprint_mobile/screens/task_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';
import 'package:foodprint_mobile/widgets/task_widgets.dart';

/// One task, like `/tasks/<id>/` on the website. The official who claimed it
/// (or staff) gets Update, Close task and Release.
class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({super.key, required this.taskId});

  final int taskId;

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late Future<CollectionTask> _task;
  bool _releasing = false;

  @override
  void initState() {
    super.initState();
    _task = ApiService.fetchTask(widget.taskId);
  }

  void _reload() {
    setState(() {
      _task = ApiService.fetchTask(widget.taskId);
    });
  }

  Future<void> _update(CollectionTask task) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => TaskFormPage(task: task)),
    );
    if (saved == true && mounted) {
      showMessage(context, 'Task updated.');
      _reload();
    }
  }

  Future<void> _close(CollectionTask task) async {
    final closed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => TaskClosePage(task: task)),
    );
    if (closed == true && mounted) {
      showMessage(
        context,
        'Task closed. “${task.report.title}” is marked as resolved.',
      );
      _reload();
    }
  }

  Future<void> _release(CollectionTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Release this report?'),
        content: const Text('It goes back to the pending list.'),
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
            child: const Text('Release'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _releasing = true);
    try {
      await ApiService.releaseTask(task.id);
      if (!mounted) return;
      showMessage(
        context,
        'You released “${task.report.title}”. It is back on the pending list.',
      );
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _releasing = false);
      showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Task')),
      body: FutureBuilder<CollectionTask>(
        future: _task,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return TaskErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final task = snapshot.data!;
          final report = task.report;
          final canManage =
              task.isOpen &&
              task.canBeManagedBy(
                AuthService.username,
                isStaff: AuthService.isStaff,
              );
          final area = [
            report.district,
            report.city,
          ].where((part) => part.isNotEmpty).join(', ');
          final scheduledFor = task.scheduledFor;
          final closedAt = task.closedAt;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              report.title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: AppColors.green800,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TaskStatusChip(
                            status: task.status,
                            label: task.statusLabel,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Claimed by ${task.official} · '
                        '${formatDateTime(task.claimedAt)}',
                        style: const TextStyle(color: AppColors.inkSoft),
                      ),
                      const Divider(height: 32),
                      _Fact(
                        'Pickup date',
                        Text(
                          scheduledFor == null
                              ? 'Not set'
                              : formatDay(scheduledFor),
                        ),
                      ),
                      _Fact(
                        'Severity',
                        Row(
                          children: [
                            SeverityDot(severity: report.severity),
                            const SizedBox(width: 6),
                            Text(report.severityLabel),
                          ],
                        ),
                      ),
                      _Fact('Type', Text(report.wasteTypeLabel)),
                      if (report.locationName.isNotEmpty)
                        _Fact('Place', Text(report.locationName)),
                      if (area.isNotEmpty) _Fact('Area', Text(area)),
                      _Fact('Reported by', Text(report.reporter)),
                      if (closedAt != null)
                        _Fact('Closed', Text(formatDateTime(closedAt))),
                      if (task.notes.isNotEmpty) ...[
                        const _SectionTitle('Notes'),
                        Text(task.notes),
                      ],
                      if (task.closingNote.isNotEmpty) ...[
                        const _SectionTitle('What was done'),
                        Text(task.closingNote),
                      ],
                    ],
                  ),
                ),
              ),
              if (canManage) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _releasing ? null : () => _update(task),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Update'),
                    ),
                    FilledButton.icon(
                      onPressed: _releasing ? null : () => _close(task),
                      icon: const Icon(Icons.check),
                      label: const Text('Close task'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.severityHigh,
                        side: const BorderSide(color: AppColors.severityHigh),
                      ),
                      onPressed: _releasing ? null : () => _release(task),
                      icon: const Icon(Icons.undo),
                      label: const Text('Release'),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: value),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: AppColors.green900, fontWeight: FontWeight.bold),
      ),
    );
  }
}
