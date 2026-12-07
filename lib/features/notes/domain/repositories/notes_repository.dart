import '../../../../core/utils/result.dart';
import '../entities/action_item.dart';
import '../entities/voice_note.dart';

abstract interface class NotesRepository {
  Future<Result<List<VoiceNote>>> getNotes();
  Future<Result<VoiceNote>> saveRecordedNote({
    required String audioLocalPath,
    required int durationSeconds,
  });
  Future<Result<VoiceNote>> processNoteWithAi(String noteId);
  Future<Result<void>> toggleActionItem({
    required String noteId,
    required String actionItemId,
  });
  Future<Result<void>> addActionItem({
    String? noteId,
    required String task,
    required ActionPriority priority,
    String? dueDateHint,
  });
  Future<Result<void>> updateActionItem({
    required String noteId,
    required ActionItem item,
  });
  Future<Result<void>> deleteActionItem({
    required String noteId,
    required String actionItemId,
  });
  Future<Result<void>> deleteNote(String noteId);
}
