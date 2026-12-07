import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/action_item.dart';
import '../../domain/entities/voice_note.dart';
import '../../domain/repositories/notes_repository.dart';
import '../datasources/ai_remote_datasource.dart';
import '../datasources/notes_local_datasource.dart';

class NotesRepositoryImpl implements NotesRepository {
  const NotesRepositoryImpl({
    required this._localDataSource,
    required this._aiRemoteDataSource,
    required this._uuid,
  });

  final NotesLocalDataSource _localDataSource;
  final AiRemoteDataSource _aiRemoteDataSource;
  final Uuid _uuid;

  @override
  Future<Result<List<VoiceNote>>> getNotes() async {
    try {
      final notes = await _localDataSource.getNotes();
      return Success(notes);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<VoiceNote>> saveRecordedNote({
    required String audioLocalPath,
    required int durationSeconds,
  }) async {
    try {
      final now = DateTime.now();
      final note = VoiceNote(
        id: _uuid.v4(),
        title:
            'Voice Note ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
        category: NoteCategory.other,
        audioLocalPath: audioLocalPath,
        durationSeconds: durationSeconds,
        aiStatus: AiProcessingStatus.pending,
        createdAt: now,
        updatedAt: now,
      );
      await _localDataSource.upsertNote(note);
      return Success(note);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<VoiceNote>> processNoteWithAi(String noteId) async {
    final existing = await _localDataSource.getNoteById(noteId);
    if (existing == null) {
      return const Err(CacheFailure('Catatan tidak ditemukan.'));
    }

    await _localDataSource.upsertNote(
      _copyWithStatus(existing, AiProcessingStatus.processing),
    );

    try {
      final result = await _aiRemoteDataSource.analyzeAudio(
        existing.audioLocalPath,
      );
      final now = DateTime.now();
      final updated = VoiceNote(
        id: existing.id,
        title: result.title,
        category: result.category,
        audioLocalPath: existing.audioLocalPath,
        durationSeconds: existing.durationSeconds,
        transcript: result.transcript,
        summary: result.summary,
        keyPoints: result.keyPoints,
        actionItems: result.actionItems
            .map(
              (item) => ActionItem(
                id: _uuid.v4(),
                noteId: existing.id,
                task: item.task,
                priority: item.priority,
                dueDateHint: item.dueDateHint,
                isCompleted: false,
                updatedAt: now,
              ),
            )
            .toList(),
        aiStatus: AiProcessingStatus.completed,
        createdAt: existing.createdAt,
        updatedAt: now,
        isSynced: false,
      );

      await _localDataSource.upsertNote(updated);
      return Success(updated);
    } on DioException catch (e) {
      await _localDataSource.upsertNote(
        _copyWithStatus(existing, AiProcessingStatus.failed),
      );
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        return const Err(
          AiProcessingFailure('API Key tidak valid. Periksa di Settings.'),
        );
      }
      if (statusCode == 429) {
        return const Err(
          AiProcessingFailure('Rate limit API tercapai. Coba lagi sebentar.'),
        );
      }
      return Err(
        NetworkFailure(e.message ?? 'Gagal terhubung ke server AI.'),
      );
    } catch (e) {
      await _localDataSource.upsertNote(
        _copyWithStatus(existing, AiProcessingStatus.failed),
      );
      return Err(AiProcessingFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> toggleActionItem({
    required String noteId,
    required String actionItemId,
  }) async {
    try {
      final existing = await _localDataSource.getNoteById(noteId);
      if (existing == null) {
        return const Err(CacheFailure('Note not found.'));
      }

      final now = DateTime.now();
      final updatedItems = existing.actionItems.map((item) {
        if (item.id == actionItemId) {
          return item.copyWith(isCompleted: !item.isCompleted, updatedAt: now);
        }
        return item;
      }).toList();

      final updated = VoiceNote(
        id: existing.id,
        title: existing.title,
        category: existing.category,
        audioLocalPath: existing.audioLocalPath,
        durationSeconds: existing.durationSeconds,
        transcript: existing.transcript,
        summary: existing.summary,
        keyPoints: existing.keyPoints,
        actionItems: updatedItems,
        aiStatus: existing.aiStatus,
        createdAt: existing.createdAt,
        updatedAt: now,
        isSynced: false,
      );

      await _localDataSource.upsertNote(updated);
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> addActionItem({
    String? noteId,
    required String task,
    required ActionPriority priority,
    String? dueDateHint,
  }) async {
    try {
      final trimmedTask = task.trim();
      if (trimmedTask.isEmpty) {
        return const Err(CacheFailure('Deskripsi tugas tidak boleh kosong.'));
      }

      final now = DateTime.now();
      VoiceNote? targetNote =
          noteId != null ? await _localDataSource.getNoteById(noteId) : null;

      if (targetNote == null) {
        // Find or create a standalone manual tasks note
        final allNotes = await _localDataSource.getNotes();
        targetNote = allNotes.cast<VoiceNote?>().firstWhere(
              (n) => n?.id == 'manual-tasks-note',
              orElse: () => null,
            );
        targetNote ??= VoiceNote(
          id: 'manual-tasks-note',
          title: 'Tugas Manual',
          category: NoteCategory.other,
          audioLocalPath: '',
          durationSeconds: 0,
          summary: 'Daftar tugas yang ditambahkan secara manual.',
          aiStatus: AiProcessingStatus.completed,
          createdAt: now,
          updatedAt: now,
        );
      }

      final newItem = ActionItem(
        id: _uuid.v4(),
        noteId: targetNote.id,
        task: trimmedTask,
        priority: priority,
        dueDateHint: (dueDateHint != null && dueDateHint.trim().isNotEmpty)
            ? dueDateHint.trim()
            : null,
        isCompleted: false,
        updatedAt: now,
      );

      final updated = VoiceNote(
        id: targetNote.id,
        title: targetNote.title,
        category: targetNote.category,
        audioLocalPath: targetNote.audioLocalPath,
        durationSeconds: targetNote.durationSeconds,
        transcript: targetNote.transcript,
        summary: targetNote.summary,
        keyPoints: targetNote.keyPoints,
        actionItems: [...targetNote.actionItems, newItem],
        aiStatus: targetNote.aiStatus,
        createdAt: targetNote.createdAt,
        updatedAt: now,
        isSynced: false,
      );

      await _localDataSource.upsertNote(updated);
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateActionItem({
    required String noteId,
    required ActionItem item,
  }) async {
    try {
      final existing = await _localDataSource.getNoteById(noteId);
      if (existing == null) {
        return const Err(CacheFailure('Catatan tidak ditemukan.'));
      }

      final now = DateTime.now();
      final updatedItems = existing.actionItems
          .map((e) => e.id == item.id ? item.copyWith(updatedAt: now) : e)
          .toList();

      final updated = VoiceNote(
        id: existing.id,
        title: existing.title,
        category: existing.category,
        audioLocalPath: existing.audioLocalPath,
        durationSeconds: existing.durationSeconds,
        transcript: existing.transcript,
        summary: existing.summary,
        keyPoints: existing.keyPoints,
        actionItems: updatedItems,
        aiStatus: existing.aiStatus,
        createdAt: existing.createdAt,
        updatedAt: now,
        isSynced: false,
      );

      await _localDataSource.upsertNote(updated);
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteActionItem({
    required String noteId,
    required String actionItemId,
  }) async {
    try {
      final existing = await _localDataSource.getNoteById(noteId);
      if (existing == null) {
        return const Err(CacheFailure('Catatan tidak ditemukan.'));
      }

      final now = DateTime.now();
      final updatedItems = existing.actionItems
          .where((e) => e.id != actionItemId)
          .toList();

      final updated = VoiceNote(
        id: existing.id,
        title: existing.title,
        category: existing.category,
        audioLocalPath: existing.audioLocalPath,
        durationSeconds: existing.durationSeconds,
        transcript: existing.transcript,
        summary: existing.summary,
        keyPoints: existing.keyPoints,
        actionItems: updatedItems,
        aiStatus: existing.aiStatus,
        createdAt: existing.createdAt,
        updatedAt: now,
        isSynced: false,
      );

      await _localDataSource.upsertNote(updated);
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteNote(String noteId) async {
    try {
      await _localDataSource.deleteNote(noteId);
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  VoiceNote _copyWithStatus(VoiceNote note, AiProcessingStatus status) {
    return VoiceNote(
      id: note.id,
      title: note.title,
      category: note.category,
      audioLocalPath: note.audioLocalPath,
      durationSeconds: note.durationSeconds,
      transcript: note.transcript,
      summary: note.summary,
      keyPoints: note.keyPoints,
      actionItems: note.actionItems,
      aiStatus: status,
      createdAt: note.createdAt,
      updatedAt: DateTime.now(),
      isSynced: note.isSynced,
    );
  }
}
