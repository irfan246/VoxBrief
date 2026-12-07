import 'package:equatable/equatable.dart';

import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/notes_repository.dart';

class ToggleActionItem implements UseCase<void, ToggleActionItemParams> {
  const ToggleActionItem(this._repository);

  final NotesRepository _repository;

  @override
  Future<Result<void>> call(ToggleActionItemParams params) {
    return _repository.toggleActionItem(
      noteId: params.noteId,
      actionItemId: params.actionItemId,
    );
  }
}

class ToggleActionItemParams extends Equatable {
  const ToggleActionItemParams({
    required this.noteId,
    required this.actionItemId,
  });

  final String noteId;
  final String actionItemId;

  @override
  List<Object?> get props => [noteId, actionItemId];
}
