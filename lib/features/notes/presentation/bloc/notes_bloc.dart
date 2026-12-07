import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/repositories/notes_repository.dart';
import '../../domain/usecases/get_notes.dart';
import '../../domain/usecases/process_note_with_ai.dart';
import '../../domain/usecases/save_recorded_note.dart';
import '../../domain/usecases/toggle_action_item.dart';
import 'notes_event.dart';
import 'notes_state.dart';

class NotesBloc extends Bloc<NotesEvent, NotesState> {
  NotesBloc({
    required this._getNotes,
    required this._saveRecordedNote,
    required this._processNoteWithAi,
    required this._toggleActionItem,
    required this._notesRepository,
  }) : super(const NotesState()) {
    on<LoadNotes>(_onLoadNotes);
    on<SaveAndProcessRecording>(_onSaveAndProcessRecording);
    on<RetryAiProcessing>(_onRetryAiProcessing);
    on<ToggleNoteActionItem>(_onToggleNoteActionItem);
    on<AddNoteActionItem>(_onAddNoteActionItem);
    on<UpdateNoteActionItem>(_onUpdateNoteActionItem);
    on<DeleteNoteActionItem>(_onDeleteNoteActionItem);
    on<DeleteVoiceNote>(_onDeleteVoiceNote);
  }

  final GetNotes _getNotes;
  final SaveRecordedNote _saveRecordedNote;
  final ProcessNoteWithAi _processNoteWithAi;
  final ToggleActionItem _toggleActionItem;
  final NotesRepository _notesRepository;

  Future<void> _onLoadNotes(
    LoadNotes event,
    Emitter<NotesState> emit,
  ) async {
    if (state.status == NotesStatus.initial) {
      emit(state.copyWith(status: NotesStatus.loading));
    }
    final result = await _getNotes(const NoParams());
    result.fold(
      onFailure: (failure) => emit(
        state.copyWith(status: NotesStatus.error, errorMessage: failure.message),
      ),
      onSuccess: (notes) => emit(
        state.copyWith(status: NotesStatus.loaded, notes: notes),
      ),
    );
  }

  Future<void> _onSaveAndProcessRecording(
    SaveAndProcessRecording event,
    Emitter<NotesState> emit,
  ) async {
    final saveResult = await _saveRecordedNote(
      SaveRecordedNoteParams(
        audioLocalPath: event.audioLocalPath,
        durationSeconds: event.durationSeconds,
      ),
    );

    await saveResult.fold(
      onFailure: (failure) async {
        emit(state.copyWith(errorMessage: failure.message));
      },
      onSuccess: (note) async {
        add(const LoadNotes());
        final aiResult = await _processNoteWithAi(note.id);
        aiResult.fold(
          onFailure: (failure) {
            emit(state.copyWith(errorMessage: failure.message));
            add(const LoadNotes());
          },
          onSuccess: (_) => add(const LoadNotes()),
        );
      },
    );
  }

  Future<void> _onRetryAiProcessing(
    RetryAiProcessing event,
    Emitter<NotesState> emit,
  ) async {
    add(const LoadNotes());
    final result = await _processNoteWithAi(event.noteId);
    result.fold(
      onFailure: (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        add(const LoadNotes());
      },
      onSuccess: (_) => add(const LoadNotes()),
    );
  }

  Future<void> _onToggleNoteActionItem(
    ToggleNoteActionItem event,
    Emitter<NotesState> emit,
  ) async {
    final result = await _toggleActionItem(
      ToggleActionItemParams(
        noteId: event.noteId,
        actionItemId: event.actionItemId,
      ),
    );
    result.fold(
      onFailure: (failure) => emit(state.copyWith(errorMessage: failure.message)),
      onSuccess: (_) => add(const LoadNotes()),
    );
  }

  Future<void> _onAddNoteActionItem(
    AddNoteActionItem event,
    Emitter<NotesState> emit,
  ) async {
    final result = await _notesRepository.addActionItem(
      noteId: event.noteId,
      task: event.task,
      priority: event.priority,
      dueDateHint: event.dueDateHint,
    );
    result.fold(
      onFailure: (failure) => emit(state.copyWith(errorMessage: failure.message)),
      onSuccess: (_) => add(const LoadNotes()),
    );
  }

  Future<void> _onUpdateNoteActionItem(
    UpdateNoteActionItem event,
    Emitter<NotesState> emit,
  ) async {
    final result = await _notesRepository.updateActionItem(
      noteId: event.noteId,
      item: event.item,
    );
    result.fold(
      onFailure: (failure) => emit(state.copyWith(errorMessage: failure.message)),
      onSuccess: (_) => add(const LoadNotes()),
    );
  }

  Future<void> _onDeleteNoteActionItem(
    DeleteNoteActionItem event,
    Emitter<NotesState> emit,
  ) async {
    final result = await _notesRepository.deleteActionItem(
      noteId: event.noteId,
      actionItemId: event.actionItemId,
    );
    result.fold(
      onFailure: (failure) => emit(state.copyWith(errorMessage: failure.message)),
      onSuccess: (_) => add(const LoadNotes()),
    );
  }

  Future<void> _onDeleteVoiceNote(
    DeleteVoiceNote event,
    Emitter<NotesState> emit,
  ) async {
    final result = await _notesRepository.deleteNote(event.noteId);
    result.fold(
      onFailure: (failure) => emit(state.copyWith(errorMessage: failure.message)),
      onSuccess: (_) => add(const LoadNotes()),
    );
  }
}
