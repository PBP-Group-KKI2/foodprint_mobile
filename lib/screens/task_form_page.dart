import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/utils/date_format.dart';
import 'package:foodprint_mobile/widgets/task_widgets.dart';

const pastDateError = "The pickup date can't be in the past.";

/// Update a task's status, pickup date and notes, like `/tasks/<id>/edit/`.
/// The pickup date can only be today or later. Pops with `true` once saved.
class TaskFormPage extends StatefulWidget {
  const TaskFormPage({super.key, required this.task, this.today});

  final CollectionTask task;

  /// Only set by tests; otherwise the current date.
  final DateTime? today;

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  // Closing has its own page, so it isn't offered here (same as the website).
  static const _statuses = {
    CollectionTask.claimed: 'Claimed',
    CollectionTask.inProgress: 'Crew on the way',
  };

  // The fields that show their own server error.
  static const _fields = {'status', 'scheduled_for', 'notes'};

  late String _status;
  late DateTime? _scheduledFor;
  late final TextEditingController _notes;
  bool _saving = false;
  Map<String, String> _errors = {};

  DateTime get _today => dateOnly(widget.today ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _status = _statuses.containsKey(task.status)
        ? task.status
        : CollectionTask.claimed;
    _scheduledFor = task.scheduledFor;
    _notes = TextEditingController(text: task.notes);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  // An old date saved before the rule existed still shows, with this error.
  String? get _dateError {
    final date = _scheduledFor;
    if (date != null && dateOnly(date).isBefore(_today)) {
      return pastDateError;
    }
    return _errors['scheduled_for'];
  }

  Future<void> _pickDate() async {
    final current = _scheduledFor;
    final lastDate = DateTime(_today.year + 2, 12, 31);
    final picked = await showDatePicker(
      context: context,
      helpText: 'Pickup date',
      // Days before today can't be chosen.
      firstDate: _today,
      // A date saved on the website may lie further ahead; keep it pickable.
      lastDate: current != null && current.isAfter(lastDate)
          ? dateOnly(current)
          : lastDate,
      initialDate: current == null || current.isBefore(_today)
          ? _today
          : current,
      currentDate: _today,
    );
    if (picked != null) {
      setState(() {
        _scheduledFor = picked;
        _errors.remove('scheduled_for');
      });
    }
  }

  Future<void> _save() async {
    if (_dateError != null) {
      setState(() {});
      return;
    }
    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      await ApiService.updateTask(
        widget.task.id,
        status: _status,
        scheduledFor: _scheduledFor,
        notes: _notes.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        // A copy, because _errors is changed later.
        _errors = error is ApiValidationException ? {...error.fieldErrors} : {};
      });
      // Errors for fields this form doesn't show go in a snack bar instead.
      if (!_errors.keys.any(_fields.contains)) {
        showMessage(context, _errors.values.firstOrNull ?? error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduledFor = _scheduledFor;
    return Scaffold(
      appBar: AppBar(title: const Text('Update task')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: 'Update task',
                    subtitle: widget.task.report.title,
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      border: const OutlineInputBorder(),
                      errorText: _errors['status'],
                    ),
                    items: [
                      for (final status in _statuses.entries)
                        DropdownMenuItem(
                          value: status.key,
                          child: Text(status.value),
                        ),
                    ],
                    onChanged: (value) => setState(() => _status = value!),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    key: const Key('pickup-date'),
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(4),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Pickup date (optional)',
                        border: const OutlineInputBorder(),
                        errorText: _dateError,
                        helperText: 'Today or later.',
                        suffixIcon: scheduledFor == null
                            ? const Icon(Icons.calendar_today_outlined)
                            : IconButton(
                                tooltip: 'Remove pickup date',
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() {
                                  _scheduledFor = null;
                                  _errors.remove('scheduled_for');
                                }),
                              ),
                      ),
                      child: Text(
                        scheduledFor == null
                            ? 'Not set'
                            : formatDay(scheduledFor),
                        style: scheduledFor == null
                            ? const TextStyle(color: AppColors.inkSoft)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _notes,
                    minLines: 4,
                    maxLines: 8,
                    decoration: InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'e.g. Truck B, two crew members, bring gloves',
                      helperText:
                          'Crew, equipment, or anything the next person '
                          'should know.',
                      helperMaxLines: 2,
                      alignLabelWithHint: true,
                      border: const OutlineInputBorder(),
                      errorText: _errors['notes'],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Save changes'),
                      ),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
