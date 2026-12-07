import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/curved_yellow_header.dart';
import '../../domain/entities/action_item.dart';
import '../../domain/entities/voice_note.dart';
import '../bloc/notes_bloc.dart';
import '../bloc/notes_event.dart';
import '../bloc/notes_state.dart';
import '../widgets/action_item_editor_dialog.dart';

enum _TaskFilter { open, completed, all }

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  _TaskFilter _filter = _TaskFilter.open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<NotesBloc, NotesState>(
        builder: (context, state) {
          final openTotal = state.notes.fold<int>(
            0,
            (sum, n) => sum + n.actionItems.where((i) => !i.isCompleted).length,
          );

          final items = <({VoiceNote note, ActionItem item})>[];
          for (final note in state.notes) {
            for (final item in note.actionItems) {
              final include = switch (_filter) {
                _TaskFilter.open => !item.isCompleted,
                _TaskFilter.completed => item.isCompleted,
                _TaskFilter.all => true,
              };
              if (include) items.add((note: note, item: item));
            }
          }

          return Column(
            children: [
              CurvedYellowHeader(
                height: 148,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Semua Tugas',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.charcoal,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$openTotal tugas menunggu diselesaikan',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color:
                                    AppTheme.charcoal.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.charcoal,
                          foregroundColor: AppTheme.pureWhite,
                        ),
                        tooltip: 'Tambah tugas manual',
                        icon: const Icon(Icons.add),
                        onPressed: () async {
                          final res = await ActionItemEditorDialog.show(
                            context,
                          );
                          if (res != null && !res.deleted && context.mounted) {
                            context.read<NotesBloc>().add(
                                  AddNoteActionItem(
                                    task: res.task,
                                    priority: res.priority,
                                    dueDateHint: res.dueDateHint,
                                  ),
                                );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  Responsive.horizontalPadding(context),
                  4,
                  Responsive.horizontalPadding(context),
                  12,
                ),
                child: Responsive.constrain(
                  context: context,
                  child: SegmentedButton<_TaskFilter>(
                    segments: const [
                      ButtonSegment(
                        value: _TaskFilter.open,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Belum Selesai'),
                        ),
                      ),
                      ButtonSegment(
                        value: _TaskFilter.completed,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Selesai'),
                        ),
                      ),
                      ButtonSegment(
                        value: _TaskFilter.all,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Semua'),
                        ),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (s) =>
                        setState(() => _filter = s.first),
                  ),
                ),
              ),
              Expanded(
                child: Responsive.constrain(
                  context: context,
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            _filter == _TaskFilter.open
                                ? 'Semua tugas sudah selesai!'
                                : 'Belum ada tugas di kategori ini.',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            Responsive.horizontalPadding(context),
                            4,
                            Responsive.horizontalPadding(context),
                            96,
                          ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final entry = items[index];
                          final colors = Theme.of(context).colorScheme;
                          final pColor =
                              AppFormatters.priorityColor(entry.item.priority);
                          return Container(
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: colors.outline),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              clipBehavior: Clip.antiAlias,
                              child: CheckboxListTile(
                              value: entry.item.isCompleted,
                              onChanged: (_) {
                                context.read<NotesBloc>().add(
                                      ToggleNoteActionItem(
                                        noteId: entry.note.id,
                                        actionItemId: entry.item.id,
                                      ),
                                    );
                              },
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(
                                entry.item.task,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: entry.item.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: entry.item.isCompleted
                                      ? colors.onSurfaceVariant
                                      : colors.onSurface,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: pColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        AppFormatters.priorityLabel(
                                          entry.item.priority,
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: pColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Dari: ${entry.note.title}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              secondary: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                      color: colors.onSurfaceVariant,
                                    ),
                                    tooltip: 'Edit tugas',
                                    onPressed: () async {
                                      final res =
                                          await ActionItemEditorDialog.show(
                                        context,
                                        initialItem: entry.item,
                                      );
                                      if (res == null || !context.mounted) {
                                        return;
                                      }
                                      if (res.deleted) {
                                        context.read<NotesBloc>().add(
                                              DeleteNoteActionItem(
                                                noteId: entry.note.id,
                                                actionItemId: entry.item.id,
                                              ),
                                            );
                                      } else {
                                        context.read<NotesBloc>().add(
                                              UpdateNoteActionItem(
                                                noteId: entry.note.id,
                                                item: entry.item.copyWith(
                                                  task: res.task,
                                                  priority: res.priority,
                                                  dueDateHint: res.dueDateHint,
                                                ),
                                              ),
                                            );
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.chevron_right,
                                      size: 24,
                                    ),
                                    onPressed: () =>
                                        context.push('/note/${entry.note.id}'),
                                  ),
                                ],
                              ),
                            ),
                            ),
                          );
                        },
                      ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
