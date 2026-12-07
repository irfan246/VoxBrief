import 'package:equatable/equatable.dart';

enum ActionPriority { high, medium, low }

class ActionItem extends Equatable {
  const ActionItem({
    required this.id,
    required this.noteId,
    required this.task,
    required this.priority,
    this.dueDateHint,
    required this.isCompleted,
    required this.updatedAt,
  });

  final String id;
  final String noteId;
  final String task;
  final ActionPriority priority;
  final String? dueDateHint;
  final bool isCompleted;
  final DateTime updatedAt;

  ActionItem copyWith({
    String? task,
    ActionPriority? priority,
    String? dueDateHint,
    bool? isCompleted,
    DateTime? updatedAt,
  }) {
    return ActionItem(
      id: id,
      noteId: noteId,
      task: task ?? this.task,
      priority: priority ?? this.priority,
      dueDateHint: dueDateHint ?? this.dueDateHint,
      isCompleted: isCompleted ?? this.isCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        noteId,
        task,
        priority,
        dueDateHint,
        isCompleted,
        updatedAt,
      ];
}
