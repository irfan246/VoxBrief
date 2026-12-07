import 'package:equatable/equatable.dart';

/// Base failure type for Clean Architecture domain error handling.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Failed to access local storage.']);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection or timeout.']);
}

final class AiProcessingFailure extends Failure {
  const AiProcessingFailure([super.message = 'AI failed to process audio.']);
}

final class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Microphone permission denied.']);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'An unexpected error occurred.']);
}
