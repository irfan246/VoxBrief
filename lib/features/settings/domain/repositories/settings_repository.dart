import '../../../../core/utils/result.dart';

enum AiProvider { gemini, groq }

abstract interface class SettingsRepository {
  Future<Result<String?>> getApiKey(AiProvider provider);
  Future<Result<void>> saveApiKey(AiProvider provider, String apiKey);
  Future<Result<AiProvider>> getActiveProvider();
  Future<Result<void>> setActiveProvider(AiProvider provider);
  Future<Result<String?>> getSelectedModel(AiProvider provider);
  Future<Result<void>> saveSelectedModel(AiProvider provider, String modelId);
  Future<Result<List<String>>> testConnectionAndFetchModels(
    AiProvider provider,
    String apiKey,
  );
}
