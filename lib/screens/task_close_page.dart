import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/widgets/task_widgets.dart';

/// Close a task with a note on what was done, like `/tasks/<id>/close/`.
/// Pops with `true` once closed.
class TaskClosePage extends StatefulWidget {
  const TaskClosePage({super.key, required this.task});

  final CollectionTask task;

  @override
  State<TaskClosePage> createState() => _TaskClosePageState();
}

class _TaskClosePageState extends State<TaskClosePage> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  bool _saving = false;
  String? _serverError;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ApiService.closeTask(widget.task.id, _note.text.trim());
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverError = error is ApiValidationException
            ? error.fieldErrors['closing_note'] ??
                  error.fieldErrors.values.firstOrNull ??
                  error.message
            : error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Close task')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: 'Close task',
                      subtitle:
                          'Closing marks “${widget.task.report.title}” as '
                          "resolved on the map. This can't be undone.",
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _note,
                      minLines: 4,
                      maxLines: 8,
                      decoration: InputDecoration(
                        labelText: 'What was done?',
                        hintText: 'e.g. Collected 3 bags, area cleaned',
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                        errorText: _serverError,
                      ),
                      validator: (value) => (value ?? '').trim().length < 5
                          ? 'Please describe what was done '
                                '(at least 5 characters).'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _saving ? null : _submit,
                          child: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Close and resolve'),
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
          ),
        ],
      ),
    );
  }
}
