import 'package:equatable/equatable.dart';

import 'action_item.dart';

enum NoteCategory { idea, meeting, braindump, other }

enum AiProcessingStatus { pending, processing, completed, failed }

class VoiceNote extends Equatable {
  const VoiceNote({
    required this.id,
    required this.title,
    required this.category,
    required this.audioLocalPath,
    required this.durationSeconds,
    this.transcript = '',
    this.summary = '',
    this.keyPoints = const [],
    this.actionItems = const [],
    required this.aiStatus,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
  });

  final String id;
  final String title;
  final NoteCategory category;
  final String audioLocalPath;
  final int durationSeconds;
  final String transcript;
  final String summary;
  final List<String> keyPoints;
  final List<ActionItem> actionItems;
  final AiProcessingStatus aiStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;

  @override
  List<Object?> get props => [
        id,
        title,
        category,
        audioLocalPath,
        durationSeconds,
        transcript,
        summary,
        keyPoints,
        actionItems,
        aiStatus,
        createdAt,
        updatedAt,
        isSynced,
      ];
}
