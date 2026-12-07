import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._secureStorage, this._dio);

  final FlutterSecureStorage _secureStorage;
  final Dio _dio;

  static const _activeProviderKey = 'active_ai_provider';

  String _keyName(AiProvider provider) => 'api_key_${provider.name}';
  String _modelKeyName(AiProvider provider) => 'selected_model_${provider.name}';

  @override
  Future<Result<String?>> getApiKey(AiProvider provider) async {
    try {
      final value = await _secureStorage.read(key: _keyName(provider));
      return Success(value);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> saveApiKey(AiProvider provider, String apiKey) async {
    try {
      await _secureStorage.write(key: _keyName(provider), value: apiKey.trim());
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<AiProvider>> getActiveProvider() async {
    try {
      final raw = await _secureStorage.read(key: _activeProviderKey);
      final provider = AiProvider.values.firstWhere(
        (p) => p.name == raw,
        orElse: () => AiProvider.gemini,
      );
      return Success(provider);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> setActiveProvider(AiProvider provider) async {
    try {
      await _secureStorage.write(key: _activeProviderKey, value: provider.name);
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<String?>> getSelectedModel(AiProvider provider) async {
    try {
      final value = await _secureStorage.read(key: _modelKeyName(provider));
      return Success(value);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> saveSelectedModel(
    AiProvider provider,
    String modelId,
  ) async {
    try {
      await _secureStorage.write(
        key: _modelKeyName(provider),
        value: modelId.trim(),
      );
      return const Success(null);
    } catch (e) {
      return Err(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<String>>> testConnectionAndFetchModels(
    AiProvider provider,
    String apiKey,
  ) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      return const Err(AiProcessingFailure('API Key tidak boleh kosong.'));
    }

    try {
      final models = switch (provider) {
        AiProvider.gemini => await _fetchGeminiModels(trimmedKey),
        AiProvider.groq => await _fetchGroqModels(trimmedKey),
      };

      if (models.isEmpty) {
        return const Err(
          AiProcessingFailure('Tidak ada model yang tersedia untuk key ini.'),
        );
      }

      return Success(models);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 400 || code == 401 || code == 403) {
        return const Err(
          AiProcessingFailure('API Key tidak valid atau ditolak server.'),
        );
      }
      return Err(
        NetworkFailure(e.message ?? 'Gagal menghubungi server AI.'),
      );
    } catch (e) {
      return Err(AiProcessingFailure(e.toString()));
    }
  }

  Future<List<String>> _fetchGeminiModels(String apiKey) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'https://generativelanguage.googleapis.com/v1beta/models',
      queryParameters: {'key': apiKey},
      options: Options(receiveTimeout: const Duration(seconds: 20)),
    );

    final rawList = response.data?['models'] as List<dynamic>? ?? const [];
    final models = <String>[];
    for (final item in rawList.whereType<Map<String, dynamic>>()) {
      final methods = (item['supportedGenerationMethods'] as List<dynamic>? ??
              const [])
          .map((m) => m.toString())
          .toList();
      if (!methods.contains('generateContent')) continue;

      final name = (item['name'] as String? ?? '').replaceFirst('models/', '');
      if (name.contains('gemini')) {
        models.add(name);
      }
    }
    return models;
  }

  Future<List<String>> _fetchGroqModels(String apiKey) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'https://api.groq.com/openai/v1/models',
      options: Options(
        headers: {'Authorization': 'Bearer $apiKey'},
        receiveTimeout: const Duration(seconds: 20),
      ),
    );

    final rawList = response.data?['data'] as List<dynamic>? ?? const [];
    final models = <String>[];
    for (final item in rawList.whereType<Map<String, dynamic>>()) {
      final id = (item['id'] as String? ?? '').trim();
      if (id.isEmpty) continue;
      // Exclude STT/TTS-only models from the summarization LLM dropdown
      if (id.contains('whisper') || id.contains('playai')) continue;
      models.add(id);
    }
    models.sort();
    return models;
  }
}
