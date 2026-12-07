import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/curved_yellow_header.dart';
import '../../domain/entities/voice_note.dart';
import '../bloc/notes_bloc.dart';
import '../bloc/notes_event.dart';
import '../bloc/notes_state.dart';
import '../widgets/action_item_editor_dialog.dart';

class NoteDetailPage extends StatefulWidget {
  const NoteDetailPage({super.key, required this.noteId});

  final String noteId;

  @override
  State<NoteDetailPage> createState() => _NoteDetailPageState();
}

class _NoteDetailPageState extends State<NoteDetailPage> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;

  String? _loadedPath;
  bool _isPlaying = false;
  bool _audioReady = false;
  Duration _position = Duration.zero;
  Duration _totalDuration = Duration.zero;
  bool _showTranscript = false;

  @override
  void initState() {
    super.initState();
    _playerStateSub = _audioPlayer.playerStateStream.listen((playerState) {
      if (!mounted) return;
      final completed =
          playerState.processingState == ProcessingState.completed;
      if (completed) {
        _audioPlayer.seek(Duration.zero);
        _audioPlayer.pause();
      }
      setState(() {
        _isPlaying = playerState.playing && !completed;
      });
    });

    _positionSub = _audioPlayer.positionStream.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });

    _durationSub = _audioPlayer.durationStream.listen((dur) {
      if (mounted && dur != null) setState(() => _totalDuration = dur);
    });
  }

  Future<void> _ensureAudioLoaded(VoiceNote note) async {
    if (_loadedPath == note.audioLocalPath) return;
    _loadedPath = note.audioLocalPath;
    _totalDuration = Duration(seconds: note.durationSeconds);

    final file = File(note.audioLocalPath);
    if (!await file.exists()) return;

    try {
      await _audioPlayer.setFilePath(note.audioLocalPath);
      if (mounted) setState(() => _audioReady = true);
    } catch (_) {
      if (mounted) setState(() => _audioReady = false);
    }
  }

  Future<void> _togglePlay(VoiceNote note) async {
    await _ensureAudioLoaded(note);
    if (!_audioReady) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File audio tidak tersedia.')),
        );
      }
      return;
    }

    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play();
    }
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _copyMarkdown(VoiceNote note) {
    Clipboard.setData(ClipboardData(text: AppFormatters.toMarkdown(note)));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Markdown berhasil disalin ke clipboard')),
    );
  }

  void _shareMarkdown(VoiceNote note) {
    SharePlus.instance.share(
      ShareParams(
        text: AppFormatters.toMarkdown(note),
        subject: note.title,
      ),
    );
  }

  Future<void> _confirmDelete(VoiceNote note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: const Text(
          'Rekaman audio, ringkasan, dan daftar tugas pada catatan ini akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.terracotta),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<NotesBloc>().add(DeleteVoiceNote(note.id));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotesBloc, NotesState>(
      builder: (context, state) {
        final note = state.notes.cast<VoiceNote?>().firstWhere(
              (n) => n?.id == widget.noteId,
              orElse: () => null,
            );

        if (note == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Catatan tidak ditemukan.')),
          );
        }

        _ensureAudioLoaded(note);
        final colors = Theme.of(context).colorScheme;
        final catColor = AppFormatters.categoryColor(note.category);
        final openCount =
            note.actionItems.where((i) => !i.isCompleted).length;

        final maxMs = (_totalDuration.inMilliseconds > 0
                ? _totalDuration.inMilliseconds.toDouble()
                : (note.durationSeconds * 1000).toDouble())
            .clamp(1.0, double.infinity)
            .toDouble();
        final posMs = _position.inMilliseconds.toDouble().clamp(0.0, maxMs);

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: CurvedYellowHeader(
                  height: 118,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: AppTheme.charcoal,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(
                            Icons.copy_outlined,
                            color: AppTheme.charcoal,
                          ),
                          tooltip: 'Copy Markdown',
                          onPressed: () => _copyMarkdown(note),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: AppTheme.charcoal,
                          ),
                          onSelected: (value) {
                            if (value == 'copy') _copyMarkdown(note);
                            if (value == 'share') _shareMarkdown(note);
                            if (value == 'delete') _confirmDelete(note);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'copy',
                              child: Text('Copy Markdown'),
                            ),
                            PopupMenuItem(
                              value: 'share',
                              child: Text('Share Markdown'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Hapus Catatan',
                                style: TextStyle(color: AppTheme.terracotta),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  Responsive.horizontalPadding(context),
                  4,
                  Responsive.horizontalPadding(context),
                  36,
                ),
                sliver: SliverToBoxAdapter(
                  child: Responsive.constrain(
                    context: context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.description_outlined,
                                color: catColor,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${note.actionItems.length} Tugas ($openCount aktif) • ${AppFormatters.categoryLabel(note.category)}',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: colors.onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    note.title,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: colors.onSurface,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Real just_audio Player
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: colors.primary,
                                  foregroundColor: colors.onPrimary,
                                ),
                                onPressed: () => _togglePlay(note),
                                icon: Icon(
                                  _isPlaying ? Icons.pause : Icons.play_arrow,
                                ),
                                tooltip: _isPlaying ? 'Jeda' : 'Putar rekaman',
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  children: [
                                    Slider(
                                      value: posMs,
                                      max: maxMs,
                                      onChanged: _audioReady
                                          ? (v) => _audioPlayer.seek(
                                                Duration(
                                                  milliseconds: v.round(),
                                                ),
                                              )
                                          : null,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            AppFormatters.duration(
                                              _position.inSeconds,
                                            ),
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                          Text(
                                            AppFormatters.duration(
                                              _totalDuration.inSeconds > 0
                                                  ? _totalDuration.inSeconds
                                                  : note.durationSeconds,
                                            ),
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (note.aiStatus == AiProcessingStatus.failed ||
                            note.aiStatus == AiProcessingStatus.pending) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.pastelYellowSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.amberAccent),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.refresh,
                                  color: AppTheme.amberAccent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    note.aiStatus == AiProcessingStatus.failed
                                        ? 'Pemrosesan AI gagal. Pastikan API Key & internet aktif.'
                                        : 'Catatan belum diproses oleh AI.',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppTheme.charcoal,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    context
                                        .read<NotesBloc>()
                                        .add(RetryAiProcessing(note.id));
                                  },
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        Text(
                          'Ringkasan AI',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.outline),
                          ),
                          child: Text(
                            note.summary.isNotEmpty
                                ? note.summary
                                : 'Ringkasan belum tersedia.',
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.55,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        if (note.keyPoints.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text(
                            'Poin Penting',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...note.keyPoints.map(
                            (point) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '•  ',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: colors.primary,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      point,
                                      style: TextStyle(
                                        fontSize: 15,
                                        height: 1.45,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Text(
                              'Daftar Tugas',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () async {
                                final res = await ActionItemEditorDialog.show(
                                  context,
                                );
                                if (res != null &&
                                    !res.deleted &&
                                    context.mounted) {
                                  context.read<NotesBloc>().add(
                                        AddNoteActionItem(
                                          noteId: note.id,
                                          task: res.task,
                                          priority: res.priority,
                                          dueDateHint: res.dueDateHint,
                                        ),
                                      );
                                }
                              },
                              icon: const Icon(Icons.add, size: 20),
                              label: const Text('Tambah'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (note.actionItems.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Belum ada tugas. Ketuk "+ Tambah" untuk mengisi manual.',
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                          )
                        else
                          ...note.actionItems.map((item) {
                            final pColor =
                                AppFormatters.priorityColor(item.priority);
                            return CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: item.isCompleted,
                              onChanged: (_) {
                                context.read<NotesBloc>().add(
                                      ToggleNoteActionItem(
                                        noteId: note.id,
                                        actionItemId: item.id,
                                      ),
                                    );
                              },
                              controlAffinity: ListTileControlAffinity.leading,
                              secondary: IconButton(
                                icon: Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                  color: colors.onSurfaceVariant,
                                ),
                                tooltip: 'Edit tugas',
                                onPressed: () async {
                                  final res = await ActionItemEditorDialog.show(
                                    context,
                                    initialItem: item,
                                  );
                                  if (res == null || !context.mounted) return;
                                  if (res.deleted) {
                                    context.read<NotesBloc>().add(
                                          DeleteNoteActionItem(
                                            noteId: note.id,
                                            actionItemId: item.id,
                                          ),
                                        );
                                  } else {
                                    context.read<NotesBloc>().add(
                                          UpdateNoteActionItem(
                                            noteId: note.id,
                                            item: item.copyWith(
                                              task: res.task,
                                              priority: res.priority,
                                              dueDateHint: res.dueDateHint,
                                            ),
                                          ),
                                        );
                                  }
                                },
                              ),
                              title: Text(
                                item.task,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  decoration: item.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: item.isCompleted
                                      ? colors.onSurfaceVariant
                                      : colors.onSurface,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      AppFormatters.priorityLabel(
                                        item.priority,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: pColor,
                                      ),
                                    ),
                                  ),
                                  if (item.dueDateHint != null) ...[
                                    const SizedBox(width: 8),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        item.dueDateHint!,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        const SizedBox(height: 16),
                        Card(
                          child: ExpansionTile(
                            initiallyExpanded: _showTranscript,
                            onExpansionChanged: (v) =>
                                setState(() => _showTranscript = v),
                            title: const Text(
                              'Transkrip Lengkap',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                child: Text(
                                  note.transcript.isNotEmpty
                                      ? note.transcript
                                      : 'Transkrip belum tersedia.',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    height: 1.55,
                                    color: colors.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
