import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/settings_repository.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({required this._repository}) : super(const SettingsState()) {
    on<LoadSettings>(_onLoadSettings);
    on<SaveProviderApiKey>(_onSaveProviderApiKey);
    on<ChangeActiveProvider>(_onChangeActiveProvider);
    on<TestProviderConnection>(_onTestProviderConnection);
    on<SelectProviderModel>(_onSelectProviderModel);
    on<ClearConnectionFeedback>(_onClearConnectionFeedback);
  }

  final SettingsRepository _repository;

  Future<void> _onLoadSettings(
    LoadSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final providerRes = await _repository.getActiveProvider();
    final geminiRes = await _repository.getApiKey(AiProvider.gemini);
    final groqRes = await _repository.getApiKey(AiProvider.groq);
    final geminiModelRes = await _repository.getSelectedModel(AiProvider.gemini);
    final groqModelRes = await _repository.getSelectedModel(AiProvider.groq);

    emit(
      state.copyWith(
        isLoading: false,
        activeProvider: providerRes.fold(
          onFailure: (_) => AiProvider.gemini,
          onSuccess: (p) => p,
        ),
        hasGeminiKey: geminiRes.fold(
          onFailure: (_) => false,
          onSuccess: (k) => k != null && k.isNotEmpty,
        ),
        hasGroqKey: groqRes.fold(
          onFailure: (_) => false,
          onSuccess: (k) => k != null && k.isNotEmpty,
        ),
        selectedGeminiModel: geminiModelRes.fold(
          onFailure: (_) => null,
          onSuccess: (m) => m,
        ),
        selectedGroqModel: groqModelRes.fold(
          onFailure: (_) => null,
          onSuccess: (m) => m,
        ),
      ),
    );
  }

  Future<void> _onSaveProviderApiKey(
    SaveProviderApiKey event,
    Emitter<SettingsState> emit,
  ) async {
    final res = await _repository.saveApiKey(event.provider, event.apiKey);
    res.fold(
      onFailure: (f) => emit(state.copyWith(errorMessage: f.message)),
      onSuccess: (_) => add(const LoadSettings()),
    );
  }

  Future<void> _onChangeActiveProvider(
    ChangeActiveProvider event,
    Emitter<SettingsState> emit,
  ) async {
    final res = await _repository.setActiveProvider(event.provider);
    res.fold(
      onFailure: (f) => emit(state.copyWith(errorMessage: f.message)),
      onSuccess: (_) => emit(state.copyWith(activeProvider: event.provider)),
    );
  }

  Future<void> _onTestProviderConnection(
    TestProviderConnection event,
    Emitter<SettingsState> emit,
  ) async {
    emit(
      state.copyWith(
        isTestingConnection: true,
        clearConnectionError: true,
      ),
    );

    final result = await _repository.testConnectionAndFetchModels(
      event.provider,
      event.apiKey,
    );

    await result.fold(
      onFailure: (failure) async {
        emit(
          state.copyWith(
            isTestingConnection: false,
            geminiConnected: event.provider == AiProvider.gemini
                ? false
                : state.geminiConnected,
            groqConnected: event.provider == AiProvider.groq
                ? false
                : state.groqConnected,
            connectionError: failure.message,
          ),
        );
      },
      onSuccess: (models) async {
        await _repository.saveApiKey(event.provider, event.apiKey);

        final currentSelected = state.selectedModelFor(event.provider);
        final preferredDefault = event.provider == AiProvider.gemini
            ? 'gemini-2.5-flash'
            : 'llama-3.3-70b-versatile';
        final chosenModel = (currentSelected != null &&
                models.contains(currentSelected))
            ? currentSelected
            : (models.contains(preferredDefault)
                ? preferredDefault
                : models.first);

        await _repository.saveSelectedModel(event.provider, chosenModel);

        if (event.provider == AiProvider.gemini) {
          emit(
            state.copyWith(
              isTestingConnection: false,
              hasGeminiKey: true,
              geminiConnected: true,
              availableGeminiModels: models,
              selectedGeminiModel: chosenModel,
              clearConnectionError: true,
            ),
          );
        } else {
          emit(
            state.copyWith(
              isTestingConnection: false,
              hasGroqKey: true,
              groqConnected: true,
              availableGroqModels: models,
              selectedGroqModel: chosenModel,
              clearConnectionError: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onSelectProviderModel(
    SelectProviderModel event,
    Emitter<SettingsState> emit,
  ) async {
    final res = await _repository.saveSelectedModel(
      event.provider,
      event.modelId,
    );
    res.fold(
      onFailure: (f) => emit(state.copyWith(errorMessage: f.message)),
      onSuccess: (_) {
        if (event.provider == AiProvider.gemini) {
          emit(state.copyWith(selectedGeminiModel: event.modelId));
        } else {
          emit(state.copyWith(selectedGroqModel: event.modelId));
        }
      },
    );
  }

  void _onClearConnectionFeedback(
    ClearConnectionFeedback event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(clearConnectionError: true));
  }
}
