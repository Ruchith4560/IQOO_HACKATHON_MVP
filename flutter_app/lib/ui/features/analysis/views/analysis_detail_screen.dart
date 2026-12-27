import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/models/api_models.dart';
import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/voice_service.dart';
import '../../../core/widgets/authorized_image.dart';
import '../../../core/widgets/category_badge.dart';
import '../../../core/widgets/status_banner.dart';
import '../view_models/analysis_detail_view_model.dart';

class AnalysisDetailScreen extends StatefulWidget {
  const AnalysisDetailScreen({
    super.key,
    required this.analysisId,
    required this.analysisRepository,
    required this.authRepository,
    required this.voiceService,
  });

  final String analysisId;
  final AnalysisRepository analysisRepository;
  final AuthRepository authRepository;
  final VoiceService voiceService;

  @override
  State<AnalysisDetailScreen> createState() => _AnalysisDetailScreenState();
}

class _AnalysisDetailScreenState extends State<AnalysisDetailScreen> {
  late final AnalysisDetailViewModel _viewModel;
  final _chatController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _viewModel = AnalysisDetailViewModel(
      analysisId: widget.analysisId,
      analysisRepository: widget.analysisRepository,
      authRepository: widget.authRepository,
      voiceService: widget.voiceService,
    );
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendQuestion([String? preset]) async {
    final text = (preset ?? _chatController.text).trim();
    if (text.length < 2) return;
    FocusScope.of(context).unfocus();
    final ok = await _viewModel.askQuestion(text);
    if (ok && mounted) {
      _chatController.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete analysis?'),
        content: const Text(
          'This removes the image, extracted text, and chat history permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _viewModel.delete();
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  Future<void> _showRenameDialog(String currentTitle) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initialTitle: currentTitle),
    );
    if (updated != null && updated.isNotEmpty) {
      await _viewModel.rename(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final analysis = _viewModel.analysis;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Analysis Result'),
            actions: [
              if (analysis != null) ...[
                IconButton(
                  tooltip: _viewModel.isSpeaking
                      ? 'Stop reading'
                      : 'Read aloud',
                  icon: Icon(
                    _viewModel.isSpeaking
                        ? Icons.stop_circle_outlined
                        : Icons.volume_up_outlined,
                  ),
                  onPressed: _viewModel.isSpeaking
                      ? _viewModel.stopSpeaking
                      : () => _viewModel.speakText(analysis.summary),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'rename') {
                      _showRenameDialog(analysis.title);
                    } else if (value == 'delete') {
                      _confirmDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ],
          ),
          body: _buildBody(context, scheme, analysis),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ColorScheme scheme,
    AnalysisDetail? analysis,
  ) {
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (analysis == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusBanner(
                tone: BannerTone.danger,
                message: _viewModel.errorMessage ?? 'Analysis not found.',
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _viewModel.load,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthorizedImage(
                analysisId: analysis.id,
                analysisRepository: widget.analysisRepository,
                variant: 'full',
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CategoryBadge(category: analysis.category),
                        const SizedBox(width: 8),
                        if (analysis.modelUsed.isNotEmpty)
                          Expanded(
                            child: Text(
                              analysis.modelUsed,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      analysis.title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (analysis.safetyDisclaimer != null &&
                        analysis.safetyDisclaimer!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      StatusBanner(
                        tone: BannerTone.danger,
                        icon: Icons.health_and_safety_outlined,
                        message: analysis.safetyDisclaimer!,
                      ),
                    ],
                    if (analysis.uncertaintyNote != null &&
                        analysis.uncertaintyNote!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      StatusBanner(
                        tone: BannerTone.info,
                        icon: Icons.visibility_outlined,
                        message: analysis.uncertaintyNote!,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      analysis.summary,
                      style: const TextStyle(fontSize: 15, height: 1.48),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (analysis.extractedFacts.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Key Facts',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...analysis.extractedFacts.map(
            (fact) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _FactCard(fact: fact),
            ),
          ),
        ],
        if (analysis.insights.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Smart Insights',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...analysis.insights.map(
            (insight) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _InsightCard(insight: insight),
            ),
          ),
        ],
        if (analysis.ocrText.trim().isNotEmpty) ...[
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Extracted Text (OCR)',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: analysis.ocrText),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('OCR text copied to clipboard.'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    analysis.ocrText,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ask AI About This Image',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (analysis.messages.isEmpty)
                  Text(
                    'Ask about deadlines, totals, ingredients, or simpler explanations.',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13.5,
                    ),
                  )
                else
                  ...analysis.messages.map(
                    (msg) => _ChatBubble(
                      message: msg,
                      onSpeak: msg.isUser
                          ? null
                          : () => _viewModel.speakText(msg.content),
                    ),
                  ),
                if (analysis.suggestedQuestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: analysis.suggestedQuestions
                        .map(
                          (q) => ActionChip(
                            label: Text(
                              q,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            onPressed: _viewModel.isSendingChat
                                ? null
                                : () => _sendQuestion(q),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
                if (_viewModel.chatError != null) ...[
                  const SizedBox(height: 10),
                  StatusBanner(
                    tone: BannerTone.danger,
                    message: _viewModel.chatError!,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: _viewModel.isListening
                          ? 'Stop listening'
                          : 'Speak question',
                      onPressed: () => _viewModel.toggleListening((text) {
                        _chatController.text = text;
                        _chatController.selection = TextSelection.collapsed(
                          offset: _chatController.text.length,
                        );
                      }),
                      icon: Icon(
                        _viewModel.isListening
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                        color: _viewModel.isListening ? scheme.error : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _chatController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendQuestion(),
                        decoration: InputDecoration(
                          hintText: _viewModel.isListening
                              ? 'Listening...'
                              : 'Ask a follow-up question...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _viewModel.isSendingChat
                          ? null
                          : () => _sendQuestion(),
                      icon: _viewModel.isSendingChat
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                      tooltip: 'Send question',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FactCard extends StatelessWidget {
  const _FactCard({required this.fact});

  final ExtractedFact fact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sourceLabel = fact.source == 'VISIBLE_TEXT'
        ? 'Printed text'
        : 'Visual cue';
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    fact.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
                Text(
                  '$sourceLabel · ${fact.confidence}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SelectableText(
              fact.value,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});

  final SmartInsight insight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    insight.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: insight.isInference
                        ? scheme.secondaryContainer
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    insight.isInference ? 'Insight' : 'Direct',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: insight.isInference
                          ? scheme.onSecondaryContainer
                          : scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              insight.detail,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.42,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, this.onSpeak});

  final ChatMessage message;
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final align = message.isUser ? Alignment.centerRight : Alignment.centerLeft;
    final bg = message.isUser
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest;
    final fg = message.isUser ? scheme.onPrimaryContainer : scheme.onSurface;

    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              message.content,
              style: TextStyle(color: fg, fontSize: 14, height: 1.4),
            ),
            if (!message.isUser &&
                message.uncertaintyFlag != null &&
                message.uncertaintyFlag != 'NONE') ...[
              const SizedBox(height: 6),
              Text(
                'Note: ${message.uncertaintyFlag!.replaceAll('_', ' ')}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (onSpeak != null) ...[
              const SizedBox(height: 4),
              InkWell(
                onTap: onSpeak,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.volume_up_outlined,
                      size: 14,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Read',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename analysis'),
      content: TextField(
        controller: _controller,
        maxLength: 120,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Title'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
