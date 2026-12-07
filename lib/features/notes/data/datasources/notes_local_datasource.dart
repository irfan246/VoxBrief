import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/action_item.dart';
import '../../domain/entities/voice_note.dart';

abstract interface class NotesLocalDataSource {
  Future<List<VoiceNote>> getNotes();
  Future<VoiceNote?> getNoteById(String id);
  Future<void> upsertNote(VoiceNote note);
  Future<void> deleteNote(String id);
}

class DriftNotesLocalDataSource implements NotesLocalDataSource {
  const DriftNotesLocalDataSource(this._db);

  final AppDatabase _db;

  @override
  Future<List<VoiceNote>> getNotes() async {
    final noteRows = await (_db.select(_db.noteEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();

    if (noteRows.isEmpty) return const [];

    final allItems = await _db.select(_db.actionItemEntries).get();
    final itemsByNote = <String, List<ActionItem>>{};
    for (final row in allItems) {
      itemsByNote.putIfAbsent(row.noteId, () => []).add(_mapActionItem(row));
    }

    return noteRows
        .map((row) => _mapNote(row, itemsByNote[row.id] ?? const []))
        .toList();
  }

  @override
  Future<VoiceNote?> getNoteById(String id) async {
    final row = await (_db.select(_db.noteEntries)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;

    final itemRows = await (_db.select(_db.actionItemEntries)
          ..where((t) => t.noteId.equals(id)))
        .get();

    return _mapNote(row, itemRows.map(_mapActionItem).toList());
  }

  @override
  Future<void> upsertNote(VoiceNote note) async {
    await _db.transaction(() async {
      await _db.into(_db.noteEntries).insertOnConflictUpdate(
            NoteEntriesCompanion.insert(
              id: note.id,
              title: note.title,
              category: note.category.name,
              audioLocalPath: note.audioLocalPath,
              durationSeconds: note.durationSeconds,
              transcript: Value(note.transcript),
              summary: Value(note.summary),
              keyPointsJson: Value(jsonEncode(note.keyPoints)),
              aiStatus: note.aiStatus.name,
              createdAt: note.createdAt,
              updatedAt: note.updatedAt,
              isSynced: Value(note.isSynced),
            ),
          );

      await (_db.delete(_db.actionItemEntries)
            ..where((t) => t.noteId.equals(note.id)))
          .go();

      if (note.actionItems.isNotEmpty) {
        await _db.batch((batch) {
          batch.insertAll(
            _db.actionItemEntries,
            note.actionItems
                .map(
                  (item) => ActionItemEntriesCompanion.insert(
                    id: item.id,
                    noteId: note.id,
                    task: item.task,
                    priority: item.priority.name,
                    dueDateHint: Value(item.dueDateHint),
                    isCompleted: Value(item.isCompleted),
                    updatedAt: item.updatedAt,
                  ),
                )
                .toList(),
          );
        });
      }
    });
  }

  @override
  Future<void> deleteNote(String id) async {
    final existing = await getNoteById(id);
    await (_db.delete(_db.noteEntries)..where((t) => t.id.equals(id))).go();

    if (existing != null) {
      final audioFile = File(existing.audioLocalPath);
      if (await audioFile.exists()) {
        await audioFile.delete();
      }
    }
  }

  VoiceNote _mapNote(NoteEntry row, List<ActionItem> items) {
    final decodedKeyPoints = (jsonDecode(row.keyPointsJson) as List<dynamic>)
        .map((e) => e.toString())
        .toList();

    return VoiceNote(
      id: row.id,
      title: row.title,
      category: NoteCategory.values.firstWhere(
        (c) => c.name == row.category,
        orElse: () => NoteCategory.other,
      ),
      audioLocalPath: row.audioLocalPath,
      durationSeconds: row.durationSeconds,
      transcript: row.transcript,
      summary: row.summary,
      keyPoints: decodedKeyPoints,
      actionItems: items,
      aiStatus: AiProcessingStatus.values.firstWhere(
        (s) => s.name == row.aiStatus,
        orElse: () => AiProcessingStatus.pending,
      ),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      isSynced: row.isSynced,
    );
  }

  ActionItem _mapActionItem(ActionItemEntry row) {
    return ActionItem(
      id: row.id,
      noteId: row.noteId,
      task: row.task,
      priority: ActionPriority.values.firstWhere(
        (p) => p.name == row.priority,
        orElse: () => ActionPriority.medium,
      ),
      dueDateHint: row.dueDateHint,
      isCompleted: row.isCompleted,
      updatedAt: row.updatedAt,
    );
  }
}
