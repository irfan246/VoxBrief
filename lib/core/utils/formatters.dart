import 'package:material_ui/material_ui.dart';

import '../../features/notes/domain/entities/action_item.dart';
import '../../features/notes/domain/entities/voice_note.dart';
import '../theme/app_theme.dart';

abstract final class AppFormatters {
  static String duration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static String relativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    return '${diff.inDays} hari lalu';
  }

  static String categoryLabel(NoteCategory category) {
    return switch (category) {
      NoteCategory.idea => 'Ide',
      NoteCategory.meeting => 'Rapat',
      NoteCategory.braindump => 'Braindump',
      NoteCategory.other => 'Lainnya',
    };
  }

  static Color categoryColor(NoteCategory category) {
    return switch (category) {
      NoteCategory.idea => AppTheme.amberAccent,
      NoteCategory.meeting => const Color(0xFF2563EB),
      NoteCategory.braindump => AppTheme.sageGreen,
      NoteCategory.other => AppTheme.warmGray,
    };
  }

  static String priorityLabel(ActionPriority priority) {
    return switch (priority) {
      ActionPriority.high => 'Tinggi',
      ActionPriority.medium => 'Sedang',
      ActionPriority.low => 'Rendah',
    };
  }

  static Color priorityColor(ActionPriority priority) {
    return switch (priority) {
      ActionPriority.high => AppTheme.terracotta,
      ActionPriority.medium => AppTheme.amberAccent,
      ActionPriority.low => AppTheme.sageGreen,
    };
  }

  static String toMarkdown(VoiceNote note) {
    final buffer = StringBuffer()
      ..writeln('# ${note.title}')
      ..writeln()
      ..writeln(
        '**Kategori:** ${categoryLabel(note.category)} | **Durasi:** ${duration(note.durationSeconds)}',
      )
      ..writeln()
      ..writeln('## Ringkasan')
      ..writeln(note.summary.isNotEmpty ? note.summary : '-')
      ..writeln();

    if (note.keyPoints.isNotEmpty) {
      buffer.writeln('## Poin Penting');
      for (final point in note.keyPoints) {
        buffer.writeln('- $point');
      }
      buffer.writeln();
    }

    if (note.actionItems.isNotEmpty) {
      buffer.writeln('## Action Items');
      for (final item in note.actionItems) {
        final mark = item.isCompleted ? 'x' : ' ';
        final due = item.dueDateHint != null ? ' _(${item.dueDateHint})_' : '';
        buffer.writeln('- [$mark] ${item.task}$due');
      }
      buffer.writeln();
    }

    if (note.transcript.isNotEmpty) {
      buffer
        ..writeln('## Transkrip')
        ..writeln(note.transcript);
    }

    return buffer.toString().trim();
  }
}
