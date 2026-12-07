import 'package:equatable/equatable.dart';

sealed class RecorderEvent extends Equatable {
  const RecorderEvent();

  @override
  List<Object?> get props => [];
}

final class StartRecording extends RecorderEvent {
  const StartRecording();
}

final class PauseRecording extends RecorderEvent {
  const PauseRecording();
}

final class ResumeRecording extends RecorderEvent {
  const ResumeRecording();
}

final class StopRecording extends RecorderEvent {
  const StopRecording();
}

final class CancelRecording extends RecorderEvent {
  const CancelRecording();
}

final class TickRecording extends RecorderEvent {
  const TickRecording();
}

final class ResetRecorder extends RecorderEvent {
  const ResetRecorder();
}
