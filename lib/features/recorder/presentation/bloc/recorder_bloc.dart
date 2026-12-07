import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'recorder_event.dart';
import 'recorder_state.dart';

class RecorderBloc extends Bloc<RecorderEvent, RecorderState> {
  RecorderBloc({AudioRecorder? audioRecorder})
      : _audioRecorder = audioRecorder ?? AudioRecorder(),
        super(const RecorderState()) {
    on<StartRecording>(_onStartRecording);
    on<PauseRecording>(_onPauseRecording);
    on<ResumeRecording>(_onResumeRecording);
    on<StopRecording>(_onStopRecording);
    on<CancelRecording>(_onCancelRecording);
    on<TickRecording>(_onTickRecording);
    on<ResetRecorder>(_onResetRecorder);
  }

  final AudioRecorder _audioRecorder;
  Timer? _timer;

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => add(const TickRecording()),
    );
  }

  Future<String> _buildOutputPath() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(docsDir.path, 'voxbrief_audio'));
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }
    return p.join(
      audioDir.path,
      'vox_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
  }

  Future<void> _onStartRecording(
    StartRecording event,
    Emitter<RecorderState> emit,
  ) async {
    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        emit(
          state.copyWith(
            status: RecorderStatus.error,
            errorMessage: status.isPermanentlyDenied
                ? 'Izin mikrofon ditolak permanen. Aktifkan di pengaturan HP.'
                : 'Izin mikrofon diperlukan untuk merekam suara.',
          ),
        );
        return;
      }

      final outputPath = await _buildOutputPath();
      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          numChannels: 1,
          bitRate: 64000,
        ),
        path: outputPath,
      );

      _startTimer();
      emit(
        state.copyWith(
          status: RecorderStatus.recording,
          elapsedSeconds: 0,
          filePath: outputPath,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: RecorderStatus.error,
          errorMessage: 'Gagal memulai rekaman: $e',
        ),
      );
    }
  }

  Future<void> _onPauseRecording(
    PauseRecording event,
    Emitter<RecorderState> emit,
  ) async {
    try {
      await _audioRecorder.pause();
      _timer?.cancel();
      emit(state.copyWith(status: RecorderStatus.paused));
    } catch (e) {
      emit(
        state.copyWith(
          status: RecorderStatus.error,
          errorMessage: 'Gagal menjeda rekaman: $e',
        ),
      );
    }
  }

  Future<void> _onResumeRecording(
    ResumeRecording event,
    Emitter<RecorderState> emit,
  ) async {
    try {
      await _audioRecorder.resume();
      _startTimer();
      emit(state.copyWith(status: RecorderStatus.recording));
    } catch (e) {
      emit(
        state.copyWith(
          status: RecorderStatus.error,
          errorMessage: 'Gagal melanjutkan rekaman: $e',
        ),
      );
    }
  }

  Future<void> _onStopRecording(
    StopRecording event,
    Emitter<RecorderState> emit,
  ) async {
    try {
      _timer?.cancel();
      final recordedPath = await _audioRecorder.stop();
      final finalPath = recordedPath ?? state.filePath;
      if (finalPath == null || !await File(finalPath).exists()) {
        emit(
          state.copyWith(
            status: RecorderStatus.error,
            errorMessage: 'File rekaman tidak ditemukan.',
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: RecorderStatus.completed,
          filePath: finalPath,
          elapsedSeconds: state.elapsedSeconds == 0 ? 1 : state.elapsedSeconds,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: RecorderStatus.error,
          errorMessage: 'Gagal menyimpan rekaman: $e',
        ),
      );
    }
  }

  Future<void> _onCancelRecording(
    CancelRecording event,
    Emitter<RecorderState> emit,
  ) async {
    _timer?.cancel();
    try {
      if (await _audioRecorder.isRecording() ||
          await _audioRecorder.isPaused()) {
        await _audioRecorder.stop();
      }
      final path = state.filePath;
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (_) {
      // Best-effort cleanup on cancel.
    }
    emit(const RecorderState());
  }

  Future<void> _onTickRecording(
    TickRecording event,
    Emitter<RecorderState> emit,
  ) async {
    if (state.status == RecorderStatus.recording) {
      emit(state.copyWith(elapsedSeconds: state.elapsedSeconds + 1));
    }
  }

  Future<void> _onResetRecorder(
    ResetRecorder event,
    Emitter<RecorderState> emit,
  ) async {
    _timer?.cancel();
    emit(const RecorderState());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _audioRecorder.dispose();
    return super.close();
  }
}
