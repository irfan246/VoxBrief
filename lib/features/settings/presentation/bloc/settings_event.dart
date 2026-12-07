import 'package:equatable/equatable.dart';

import '../../domain/repositories/settings_repository.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

final class LoadSettings extends SettingsEvent {
  const LoadSettings();
}

final class SaveProviderApiKey extends SettingsEvent {
  const SaveProviderApiKey({required this.provider, required this.apiKey});

  final AiProvider provider;
  final String apiKey;

  @override
  List<Object?> get props => [provider, apiKey];
}

final class ChangeActiveProvider extends SettingsEvent {
  const ChangeActiveProvider(this.provider);

  final AiProvider provider;

  @override
  List<Object?> get props => [provider];
}

final class TestProviderConnection extends SettingsEvent {
  const TestProviderConnection({
    required this.provider,
    required this.apiKey,
  });

  final AiProvider provider;
  final String apiKey;

  @override
  List<Object?> get props => [provider, apiKey];
}

final class SelectProviderModel extends SettingsEvent {
  const SelectProviderModel({
    required this.provider,
    required this.modelId,
  });

  final AiProvider provider;
  final String modelId;

  @override
  List<Object?> get props => [provider, modelId];
}

final class ClearConnectionFeedback extends SettingsEvent {
  const ClearConnectionFeedback();
}
