import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/curved_yellow_header.dart';
import '../../domain/repositories/settings_repository.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _showApiKeyDialog(
    BuildContext context,
    AiProvider provider,
  ) async {
    context.read<SettingsBloc>().add(const ClearConnectionFeedback());
    await showDialog<void>(
      context: context,
      builder: (_) => _ApiKeyDialog(provider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          final activeModels = state.modelsFor(state.activeProvider);
          final selectedModel = state.selectedModelFor(state.activeProvider);
          final isConnected = state.isConnectedFor(state.activeProvider);

          return Column(
            children: [
              CurvedYellowHeader(
                height: 148,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Settings',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.charcoal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Atur API Key AI (BYOK)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.charcoal.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Responsive.constrain(
                  context: context,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      Responsive.horizontalPadding(context),
                      4,
                      Responsive.horizontalPadding(context),
                      24,
                    ),
                    children: [
                      Text(
                        'AI Provider (Free Tier BYOK)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<AiProvider>(
                        segments: const [
                          ButtonSegment(
                            value: AiProvider.gemini,
                            label: Text('Gemini Flash'),
                          ),
                          ButtonSegment(
                            value: AiProvider.groq,
                            label: Text('Groq'),
                          ),
                        ],
                        selected: {state.activeProvider},
                        onSelectionChanged: (selected) {
                          context
                              .read<SettingsBloc>()
                              .add(ChangeActiveProvider(selected.first));
                        },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(
                                  Icons.auto_awesome_outlined,
                                  color: AppTheme.amberAccent,
                                ),
                                title: const Text('Google Gemini API Key'),
                                subtitle: Text(
                                  state.hasGeminiKey
                                      ? (state.selectedGeminiModel != null
                                          ? 'Tersimpan • Model: ${state.selectedGeminiModel}'
                                          : 'Tersimpan aman (Secure Storage)')
                                      : 'Belum diatur — gratis di Google AI Studio',
                                ),
                                trailing: const Icon(Icons.edit_outlined),
                                onTap: () => _showApiKeyDialog(
                                  context,
                                  AiProvider.gemini,
                                ),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(
                                  Icons.bolt_outlined,
                                  color: AppTheme.amberAccent,
                                ),
                                title: const Text('Groq API Key'),
                                subtitle: Text(
                                  state.hasGroqKey
                                      ? (state.selectedGroqModel != null
                                          ? 'Tersimpan • Model: ${state.selectedGroqModel}'
                                          : 'Tersimpan aman (Secure Storage)')
                                      : 'Belum diatur — Whisper + Llama gratis',
                                ),
                                trailing: const Icon(Icons.edit_outlined),
                                onTap: () =>
                                    _showApiKeyDialog(context, AiProvider.groq),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isConnected && activeModels.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Model AI Tersedia',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: activeModels.contains(selectedModel)
                              ? selectedModel
                              : activeModels.first,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Pilih Model AI',
                            prefixIcon: Icon(Icons.memory_outlined),
                          ),
                          items: activeModels
                              .map(
                                (model) => DropdownMenuItem(
                                  value: model,
                                  child: Text(
                                    model,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              context.read<SettingsBloc>().add(
                                    SelectProviderModel(
                                      provider: state.activeProvider,
                                      modelId: value,
                                    ),
                                  );
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ApiKeyDialog extends StatefulWidget {
  const _ApiKeyDialog({required this.provider});

  final AiProvider provider;

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.provider == AiProvider.gemini ? 'Gemini Flash' : 'Groq';

    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        final isConnected = state.isConnectedFor(widget.provider);
        final models = state.modelsFor(widget.provider);
        final selectedModel = state.selectedModelFor(widget.provider);

        return AlertDialog(
          title: Text('Atur API Key $label'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _controller,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: 'Tempel API Key $label di sini...',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: state.isTestingConnection
                      ? null
                      : () {
                          context.read<SettingsBloc>().add(
                                TestProviderConnection(
                                  provider: widget.provider,
                                  apiKey: _controller.text.trim(),
                                ),
                              );
                        },
                  icon: state.isTestingConnection
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_tethering),
                  label: Text(
                    state.isTestingConnection
                        ? 'Menguji Koneksi...'
                        : 'Test Connect',
                  ),
                ),
                if (state.connectionError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    state.connectionError!,
                    style: const TextStyle(
                      color: AppTheme.terracotta,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (isConnected && models.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: AppTheme.sageGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Terhubung! ${models.length} model tersedia',
                          style: const TextStyle(
                            color: AppTheme.sageGreen,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: models.contains(selectedModel)
                        ? selectedModel
                        : models.first,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Model AI',
                      isDense: true,
                    ),
                    items: models
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        context.read<SettingsBloc>().add(
                              SelectProviderModel(
                                provider: widget.provider,
                                modelId: value,
                              ),
                            );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
            if (!isConnected)
              FilledButton(
                onPressed: () {
                  final key = _controller.text.trim();
                  if (key.isNotEmpty) {
                    context.read<SettingsBloc>().add(
                          SaveProviderApiKey(
                            provider: widget.provider,
                            apiKey: key,
                          ),
                        );
                  }
                  Navigator.of(context).pop();
                },
                child: const Text('Simpan'),
              ),
          ],
        );
      },
    );
  }
}
