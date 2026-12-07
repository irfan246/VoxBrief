import 'package:equatable/equatable.dart';

enum RecorderStatus { idle, recording, paused, completed, error }

class RecorderState extends Equatable {
  const RecorderState({
    this.status = RecorderStatus.idle,
    this.elapsedSeconds = 0,
    this.filePath,
    this.errorMessage,
  });

  final RecorderStatus status;
  final int elapsedSeconds;
  final String? filePath;
  final String? errorMessage;

  RecorderState copyWith({
    RecorderStatus? status,
    int? elapsedSeconds,
    String? filePath,
    String? errorMessage,
  }) {
    return RecorderState(
      status: status ?? this.status,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      filePath: filePath ?? this.filePath,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, elapsedSeconds, filePath, errorMessage];
}
