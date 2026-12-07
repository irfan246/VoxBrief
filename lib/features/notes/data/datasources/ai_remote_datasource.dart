import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/action_item.dart';
import '../../domain/entities/voice_note.dart';

class AiNoteAnalysisResult {
  const AiNoteAnalysisResult({
    required this.title,
    required this.category,
    required this.transcript,
    required this.summary,
    required this.keyPoints,
    required this.actionItems,
  });

  final String title;
  final NoteCategory category;
  final String transcript;
  final String summary;
  final List<String> keyPoints;
  final List<({String task, ActionPriority priority, String? dueDateHint})>
      actionItems;
}

abstract interface class AiRemoteDataSource {
  Future<AiNoteAnalysisResult> analyzeAudio(String audioLocalPath);
}

class AiRemoteDataSourceImpl implements AiRemoteDataSource {
  const AiRemoteDataSourceImpl({
    required this._dio,
    required this._settingsRepository,
  });

  final Dio _dio;
  final SettingsRepository _settingsRepository;

  static const String _jsonPrompt = '''
Analyze this voice note and return ONLY a valid JSON object with no extra text.
Automatically detect the spoken language in the audio (e.g., Indonesian, English, or mixed) and write title, summary, key_points, and action_items.task in that same spoken language.

Required JSON schema:
{
  "title": "short descriptive title (max 8 words)",
  "category": "idea | meeting | braindump | other",
  "transcript": "verbatim transcription of the audio",
  "summary": "concise 2-3 sentence executive summary",
  "key_points": ["point 1", "point 2"],
  "action_items": [
    {
      "task": "actionable task starting with a verb",
      "priority": "high | medium | low",
      "due_date_hint": "mentioned deadline or null"
    }
  ]
}
''';

  @override
  Future<AiNoteAnalysisResult> analyzeAudio(String audioLocalPath) async {
    final file = File(audioLocalPath);
    if (!await file.exists()) {
      throw const FormatException('File audio lokal tidak ditemukan.');
    }

    final providerRes = await _settingsRepository.getActiveProvider();
    final provider = providerRes.fold(
      onFailure: (_) => AiProvider.gemini,
      onSuccess: (p) => p,
    );

    final keyRes = await _settingsRepository.getApiKey(provider);
    final apiKey = keyRes.fold(onFailure: (_) => null, onSuccess: (k) => k);

    if (apiKey == null || apiKey.trim().isEmpty) {
      final name = provider == AiProvider.gemini ? 'Gemini Flash' : 'Groq';
      throw FormatException(
        'API Key $name belum diatur. Buka tab Settings untuk memasukkannya.',
      );
    }

    final selectedModelRes = await _settingsRepository.getSelectedModel(provider);
    final selectedModel = selectedModelRes.fold(
      onFailure: (_) => null,
      onSuccess: (m) => m,
    );

    return switch (provider) {
      AiProvider.gemini => _analyzeWithGemini(
          file,
          apiKey.trim(),
          model: (selectedModel != null && selectedModel.isNotEmpty)
              ? selectedModel
              : 'gemini-2.5-flash',
        ),
      AiProvider.groq => _analyzeWithGroq(
          file,
          apiKey.trim(),
          model: (selectedModel != null && selectedModel.isNotEmpty)
              ? selectedModel
              : 'llama-3.3-70b-versatile',
        ),
    };
  }

  Future<AiNoteAnalysisResult> _analyzeWithGemini(
    File audioFile,
    String apiKey, {
    required String model,
  }) async {
    final bytes = await audioFile.readAsBytes();
    final base64Audio = base64Encode(bytes);

    final response = await _dio.post<Map<String, dynamic>>(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      queryParameters: {'key': apiKey},
      options: Options(
        receiveTimeout: const Duration(seconds: 90),
        sendTimeout: const Duration(seconds: 60),
      ),
      data: {
        'contents': [
          {
            'parts': [
              {'text': _jsonPrompt},
              {
                'inline_data': {
                  'mime_type': 'audio/mp4',
                  'data': base64Audio,
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.2,
        },
      },
    );

    final candidates = response.data?['candidates'] as List<dynamic>?;
    final first = candidates?.firstOrNull as Map<String, dynamic>?;
    final content = first?['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final text =
        (parts?.firstOrNull as Map<String, dynamic>?)?['text'] as String?;

    if (text == null || text.trim().isEmpty) {
      throw const FormatException('Gemini tidak mengembalikan hasil.');
    }

    return parseAiResponseJson(text);
  }

  Future<AiNoteAnalysisResult> _analyzeWithGroq(
    File audioFile,
    String apiKey, {
    required String model,
  }) async {
    final headers = {'Authorization': 'Bearer $apiKey'};

    // Step 1: Speech-to-Text via Whisper
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        audioFile.path,
        filename: 'voice_note.m4a',
      ),
      'model': 'whisper-large-v3-turbo',
      'response_format': 'json',
    });

    final sttResponse = await _dio.post<Map<String, dynamic>>(
      'https://api.groq.com/openai/v1/audio/transcriptions',
      data: formData,
      options: Options(
        headers: headers,
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
      ),
    );

    final transcript = (sttResponse.data?['text'] as String?)?.trim() ?? '';
    if (transcript.isEmpty) {
      throw const FormatException('Groq Whisper gagal mentranskrip audio.');
    }

    // Step 2: Summarize & extract action items via Llama
    final llmResponse = await _dio.post<Map<String, dynamic>>(
      'https://api.groq.com/openai/v1/chat/completions',
      options: Options(
        headers: headers,
        receiveTimeout: const Duration(seconds: 60),
      ),
      data: {
        'model': model,
        'temperature': 0.2,
        'response_format': {'type': 'json_object'},
        'messages': [
          {
            'role': 'system',
            'content': _jsonPrompt,
          },
          {
            'role': 'user',
            'content': 'Transcript:\n$transcript',
          },
        ],
      },
    );

    final choices = llmResponse.data?['choices'] as List<dynamic>?;
    final message = (choices?.firstOrNull as Map<String, dynamic>?)?['message']
        as Map<String, dynamic>?;
    final content = message?['content'] as String?;

    if (content == null || content.trim().isEmpty) {
      throw const FormatException('Groq Llama tidak mengembalikan ringkasan.');
    }

    return parseAiResponseJson(content, fallbackTranscript: transcript);
  }

  static AiNoteAnalysisResult parseAiResponseJson(
    String rawText, {
    String? fallbackTranscript,
  }) {
    var cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final map = jsonDecode(cleaned) as Map<String, dynamic>;

    final rawCategory = (map['category'] as String? ?? 'other').toLowerCase();
    final category = NoteCategory.values.firstWhere(
      (c) => c.name == rawCategory,
      orElse: () => NoteCategory.other,
    );

    final keyPoints = (map['key_points'] as List<dynamic>? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final rawItems = map['action_items'] as List<dynamic>? ?? const [];
    final actionItems = rawItems.whereType<Map<String, dynamic>>().map((item) {
      final rawPriority =
          (item['priority'] as String? ?? 'medium').toLowerCase();
      final priority = ActionPriority.values.firstWhere(
        (p) => p.name == rawPriority,
        orElse: () => ActionPriority.medium,
      );
      final dueRaw = item['due_date_hint']?.toString().trim();
      return (
        task: (item['task'] as String? ?? '').trim(),
        priority: priority,
        dueDateHint: (dueRaw == null || dueRaw.isEmpty || dueRaw == 'null')
            ? null
            : dueRaw,
      );
    }).where((e) => e.task.isNotEmpty).toList();

    final transcript =
        (map['transcript'] as String?)?.trim() ?? fallbackTranscript ?? '';

    return AiNoteAnalysisResult(
      title: (map['title'] as String?)?.trim().isNotEmpty == true
          ? (map['title'] as String).trim()
          : 'Catatan Suara',
      category: category,
      transcript: transcript,
      summary: (map['summary'] as String?)?.trim() ?? '',
      keyPoints: keyPoints,
      actionItems: actionItems,
    );
  }
}
