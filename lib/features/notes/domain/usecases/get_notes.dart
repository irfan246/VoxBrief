import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/voice_note.dart';
import '../repositories/notes_repository.dart';

class GetNotes implements UseCase<List<VoiceNote>, NoParams> {
  const GetNotes(this._repository);

  final NotesRepository _repository;

  @override
  Future<Result<List<VoiceNote>>> call(NoParams params) {
    return _repository.getNotes();
  }
}
