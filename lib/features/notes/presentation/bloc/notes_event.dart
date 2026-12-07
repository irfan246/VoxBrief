import 'package:equatable/equatable.dart';

import '../../domain/entities/action_item.dart';

sealed class NotesEvent extends Equatable {
  const NotesEvent();

  @override
  List<Object?> get props => [];
}

final class LoadNotes extends NotesEvent {
  const LoadNotes();
}

final class SaveAndProcessRecording extends NotesEvent {
  const SaveAndProcessRecording({
    required this.audioLocalPath,
    required this.durationSeconds,
  });

  final String audioLocalPath;
  final int durationSeconds;

  @override
  List<Object?> get props => [audioLocalPath, durationSeconds];
}

final class RetryAiProcessing extends NotesEvent {
  const RetryAiProcessing(this.noteId);

  final String noteId;

  @override
  List<Object?> get props => [noteId];
}

final class ToggleNoteActionItem extends NotesEvent {
  const ToggleNoteActionItem({
    required this.noteId,
    required this.actionItemId,
  });

  final String noteId;
  final String actionItemId;

  @override
  List<Object?> get props => [noteId, actionItemId];
}

final class DeleteVoiceNote extends NotesEvent {
  const DeleteVoiceNote(this.noteId);

  final String noteId;

  @override
  List<Object?> get props => [noteId];
}

final class AddNoteActionItem extends NotesEvent {
  const AddNoteActionItem({
    this.noteId,
    required this.task,
    required this.priority,
    this.dueDateHint,
  });

  final String? noteId;
  final String task;
  final ActionPriority priority;
  final String? dueDateHint;

  @override
  List<Object?> get props => [noteId, task, priority, dueDateHint];
}

final class UpdateNoteActionItem extends NotesEvent {
  const UpdateNoteActionItem({
    required this.noteId,
    required this.item,
  });

  final String noteId;
  final ActionItem item;

  @override
  List<Object?> get props => [noteId, item];
}

final class DeleteNoteActionItem extends NotesEvent {
  const DeleteNoteActionItem({
    required this.noteId,
    required this.actionItemId,
  });

  final String noteId;
  final String actionItemId;

  @override
  List<Object?> get props => [noteId, actionItemId];
}
