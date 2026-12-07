import 'package:equatable/equatable.dart';

import '../../domain/repositories/settings_repository.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.activeProvider = AiProvider.gemini,
    this.hasGeminiKey = false,
    this.hasGroqKey = false,
    this.isLoading = false,
    this.isTestingConnection = false,
    this.geminiConnected = false,
    this.groqConnected = false,
    this.availableGeminiModels = const [],
    this.availableGroqModels = const [],
    this.selectedGeminiModel,
    this.selectedGroqModel,
    this.connectionError,
    this.errorMessage,
  });

  final AiProvider activeProvider;
  final bool hasGeminiKey;
  final bool hasGroqKey;
  final bool isLoading;
  final bool isTestingConnection;
  final bool geminiConnected;
  final bool groqConnected;
  final List<String> availableGeminiModels;
  final List<String> availableGroqModels;
  final String? selectedGeminiModel;
  final String? selectedGroqModel;
  final String? connectionError;
  final String? errorMessage;

  List<String> modelsFor(AiProvider provider) => switch (provider) {
        AiProvider.gemini => availableGeminiModels,
        AiProvider.groq => availableGroqModels,
      };

  String? selectedModelFor(AiProvider provider) => switch (provider) {
        AiProvider.gemini => selectedGeminiModel,
        AiProvider.groq => selectedGroqModel,
      };

  bool isConnectedFor(AiProvider provider) => switch (provider) {
        AiProvider.gemini => geminiConnected,
        AiProvider.groq => groqConnected,
      };

  SettingsState copyWith({
    AiProvider? activeProvider,
    bool? hasGeminiKey,
    bool? hasGroqKey,
    bool? isLoading,
    bool? isTestingConnection,
    bool? geminiConnected,
    bool? groqConnected,
    List<String>? availableGeminiModels,
    List<String>? availableGroqModels,
    String? selectedGeminiModel,
    String? selectedGroqModel,
    String? connectionError,
    bool clearConnectionError = false,
    String? errorMessage,
  }) {
    return SettingsState(
      activeProvider: activeProvider ?? this.activeProvider,
      hasGeminiKey: hasGeminiKey ?? this.hasGeminiKey,
      hasGroqKey: hasGroqKey ?? this.hasGroqKey,
      isLoading: isLoading ?? this.isLoading,
      isTestingConnection: isTestingConnection ?? this.isTestingConnection,
      geminiConnected: geminiConnected ?? this.geminiConnected,
      groqConnected: groqConnected ?? this.groqConnected,
      availableGeminiModels:
          availableGeminiModels ?? this.availableGeminiModels,
      availableGroqModels: availableGroqModels ?? this.availableGroqModels,
      selectedGeminiModel: selectedGeminiModel ?? this.selectedGeminiModel,
      selectedGroqModel: selectedGroqModel ?? this.selectedGroqModel,
      connectionError: clearConnectionError
          ? null
          : (connectionError ?? this.connectionError),
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        activeProvider,
        hasGeminiKey,
        hasGroqKey,
        isLoading,
        isTestingConnection,
        geminiConnected,
        groqConnected,
        availableGeminiModels,
        availableGroqModels,
        selectedGeminiModel,
        selectedGroqModel,
        connectionError,
        errorMessage,
      ];
}
