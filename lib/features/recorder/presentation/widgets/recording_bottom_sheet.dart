import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../notes/presentation/bloc/notes_bloc.dart';
import '../../../notes/presentation/bloc/notes_event.dart';
import '../bloc/recorder_bloc.dart';
import '../bloc/recorder_event.dart';
import '../bloc/recorder_state.dart';

class RecordingBottomSheet extends StatefulWidget {
  const RecordingBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    context.read<RecorderBloc>().add(const StartRecording());
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const RecordingBottomSheet(),
    );
  }

  @override
  State<RecordingBottomSheet> createState() => _RecordingBottomSheetState();
}

class _RecordingBottomSheetState extends State<RecordingBottomSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSmall = Responsive.isSmallPhone(context);

    return BlocConsumer<RecorderBloc, RecorderState>(
      listener: (context, state) {
        if (state.status == RecorderStatus.paused &&
            _waveController.isAnimating) {
          _waveController.stop();
        } else if (state.status == RecorderStatus.recording &&
            !_waveController.isAnimating) {
          _waveController.repeat(reverse: true);
        }

        if (state.status == RecorderStatus.error) {
          final msg = state.errorMessage ?? 'Gagal merekam suara.';
          context.read<RecorderBloc>().add(const ResetRecorder());
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
          return;
        }

        if (state.status == RecorderStatus.completed &&
            state.filePath != null) {
          context.read<NotesBloc>().add(
                SaveAndProcessRecording(
                  audioLocalPath: state.filePath!,
                  durationSeconds: state.elapsedSeconds,
                ),
              );
          context.read<RecorderBloc>().add(const ResetRecorder());
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Rekaman disimpan & sedang dirangkum AI...'),
            ),
          );
        }
      },
      builder: (context, state) {
        final isRecording = state.status == RecorderStatus.recording;
        final isPaused = state.status == RecorderStatus.paused;

        return SafeArea(
          child: Responsive.constrain(
            context: context,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isSmall ? 16 : 24,
                16,
                isSmall ? 16 : 24,
                24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.pastelYellow,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    liveRegion: true,
                    label: isPaused ? 'Rekaman dijeda' : 'Sedang merekam',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isRecording
                                ? AppTheme.terracotta
                                : AppTheme.warmGray,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isPaused ? 'Rekaman Dijeda' : 'Sedang Merekam...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppFormatters.duration(state.elapsedSeconds),
                    style: TextStyle(
                      fontSize: isSmall ? 36 : 44,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 20),
                  RepaintBoundary(
                    child: _WaveformBars(
                      controller: _waveController,
                      isRecording: isRecording,
                      barCount: isSmall ? 18 : 24,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: isSmall ? 12 : 20,
                    runSpacing: 12,
                    children: [
                      IconButton.outlined(
                        iconSize: 26,
                        padding: const EdgeInsets.all(14),
                        onPressed: () {
                          context
                              .read<RecorderBloc>()
                              .add(const CancelRecording());
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.close),
                        tooltip: 'Batalkan rekaman',
                      ),
                      IconButton.filledTonal(
                        iconSize: 28,
                        padding: const EdgeInsets.all(16),
                        onPressed: () {
                          final bloc = context.read<RecorderBloc>();
                          if (isRecording) {
                            bloc.add(const PauseRecording());
                          } else {
                            bloc.add(const ResumeRecording());
                          }
                        },
                        icon: Icon(
                          isRecording ? Icons.pause : Icons.play_arrow,
                        ),
                        tooltip:
                            isRecording ? 'Jeda rekaman' : 'Lanjutkan rekaman',
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.charcoal,
                          foregroundColor: AppTheme.pureWhite,
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? 18 : 24,
                            vertical: 16,
                          ),
                        ),
                        onPressed: () {
                          context
                              .read<RecorderBloc>()
                              .add(const StopRecording());
                        },
                        icon: const Icon(Icons.stop),
                        label: const Text(
                          'Selesai',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformBars extends StatelessWidget {
  const _WaveformBars({
    required this.controller,
    required this.isRecording,
    required this.barCount,
  });

  final AnimationController controller;
  final bool isRecording;
  final int barCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(barCount, (index) {
              final phase = (index * 0.45) + (controller.value * pi * 2);
              final height =
                  isRecording ? 10.0 + (sin(phase).abs() * 34.0) : 8.0;
              return Container(
                width: 4,
                height: height,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  color:
                      isRecording ? AppTheme.amberAccent : AppTheme.softBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
