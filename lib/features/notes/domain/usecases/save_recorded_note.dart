import 'package:equatable/equatable.dart';

import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/voice_note.dart';
import '../repositories/notes_repository.dart';

class SaveRecordedNote implements UseCase<VoiceNote, SaveRecordedNoteParams> {
  const SaveRecordedNote(this._repository);

  final NotesRepository _repository;

  @override
  Future<Result<VoiceNote>> call(SaveRecordedNoteParams params) {
    return _repository.saveRecordedNote(
      audioLocalPath: params.audioLocalPath,
      durationSeconds: params.durationSeconds,
    );
  }
}

class SaveRecordedNoteParams extends Equatable {
  const SaveRecordedNoteParams({
    required this.audioLocalPath,
    required this.durationSeconds,
  });

  final String audioLocalPath;
  final int durationSeconds;

  @override
  List<Object?> get props => [audioLocalPath, durationSeconds];
}
