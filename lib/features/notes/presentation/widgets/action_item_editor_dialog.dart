import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/action_item.dart';

class ActionItemEditorResult {
  const ActionItemEditorResult({
    this.deleted = false,
    this.task = '',
    this.priority = ActionPriority.medium,
    this.dueDateHint,
  });

  final bool deleted;
  final String task;
  final ActionPriority priority;
  final String? dueDateHint;
}

class ActionItemEditorDialog extends StatefulWidget {
  const ActionItemEditorDialog({super.key, this.initialItem});

  final ActionItem? initialItem;

  static Future<ActionItemEditorResult?> show(
    BuildContext context, {
    ActionItem? initialItem,
  }) {
    return showDialog<ActionItemEditorResult>(
      context: context,
      builder: (_) => ActionItemEditorDialog(initialItem: initialItem),
    );
  }

  @override
  State<ActionItemEditorDialog> createState() => _ActionItemEditorDialogState();
}

class _ActionItemEditorDialogState extends State<ActionItemEditorDialog> {
  late final TextEditingController _taskController;
  late final TextEditingController _dueController;
  late ActionPriority _priority;

  @override
  void initState() {
    super.initState();
    _taskController = TextEditingController(text: widget.initialItem?.task ?? '');
    _dueController = TextEditingController(
      text: widget.initialItem?.dueDateHint ?? '',
    );
    _priority = widget.initialItem?.priority ?? ActionPriority.medium;
  }

  @override
  void dispose() {
    _taskController.dispose();
    _dueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialItem != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Tugas' : 'Tambah Tugas Manual'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _taskController,
              autofocus: true,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Tugas',
                hintText: 'Contoh: Kirim ringkasan rapat ke tim...',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Prioritas',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            SegmentedButton<ActionPriority>(
              segments: const [
                ButtonSegment(
                  value: ActionPriority.low,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Rendah'),
                  ),
                ),
                ButtonSegment(
                  value: ActionPriority.medium,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Sedang'),
                  ),
                ),
                ButtonSegment(
                  value: ActionPriority.high,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Tinggi'),
                  ),
                ),
              ],
              selected: {_priority},
              onSelectionChanged: (s) => setState(() => _priority = s.first),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _dueController,
              decoration: const InputDecoration(
                labelText: 'Tenggat (Opsional)',
                hintText: 'Contoh: Besok sore / Jumat',
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (isEdit)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.terracotta),
            onPressed: () => Navigator.of(context).pop(
              const ActionItemEditorResult(deleted: true),
            ),
            child: const Text('Hapus'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final task = _taskController.text.trim();
            if (task.isEmpty) return;
            final due = _dueController.text.trim();
            Navigator.of(context).pop(
              ActionItemEditorResult(
                task: task,
                priority: _priority,
                dueDateHint: due.isEmpty ? null : due,
              ),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
