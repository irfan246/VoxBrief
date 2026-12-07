import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/voice_note.dart';
import '../repositories/notes_repository.dart';

class ProcessNoteWithAi implements UseCase<VoiceNote, String> {
  const ProcessNoteWithAi(this._repository);

  final NotesRepository _repository;

  @override
  Future<Result<VoiceNote>> call(String noteId) {
    return _repository.processNoteWithAi(noteId);
  }
}
