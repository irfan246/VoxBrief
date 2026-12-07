import 'package:equatable/equatable.dart';

import '../../domain/entities/voice_note.dart';

enum NotesStatus { initial, loading, loaded, error }

class NotesState extends Equatable {
  const NotesState({
    this.status = NotesStatus.initial,
    this.notes = const [],
    this.errorMessage,
  });

  final NotesStatus status;
  final List<VoiceNote> notes;
  final String? errorMessage;

  NotesState copyWith({
    NotesStatus? status,
    List<VoiceNote>? notes,
    String? errorMessage,
  }) {
    return NotesState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, notes, errorMessage];
}
