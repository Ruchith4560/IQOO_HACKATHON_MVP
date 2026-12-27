import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/image_service.dart';
import '../../../../data/services/ocr_service.dart';
import '../../../core/widgets/analysis_card.dart';
import '../../../core/widgets/status_banner.dart';
import '../view_models/home_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.authRepository,
    required this.analysisRepository,
    required this.imageService,
    required this.ocrService,
  });

  final AuthRepository authRepository;
  final AnalysisRepository analysisRepository;
  final ImageService imageService;
  final OcrService ocrService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _viewModel;
  final _ocrController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = HomeViewModel(
      analysisRepository: widget.analysisRepository,
      imageService: widget.imageService,
      ocrService: widget.ocrService,
    );
    _viewModel.addListener(_syncOcrController);
    _viewModel.loadRecent();
  }

  void _syncOcrController() {
    if (_ocrController.text != _viewModel.ocrText &&
        !_ocrController.selection.isValid) {
      _ocrController.text = _viewModel.ocrText;
    } else if (_viewModel.selectedImage == null &&
        _ocrController.text.isNotEmpty) {
      _ocrController.clear();
    } else if (_viewModel.isRunningOcr == false &&
        _ocrController.text.isEmpty &&
        _viewModel.ocrText.isNotEmpty) {
      _ocrController.text = _viewModel.ocrText;
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_syncOcrController);
    _viewModel.dispose();
    _ocrController.dispose();
    super.dispose();
  }

  Future<void> _onAnalyze() async {
    FocusScope.of(context).unfocus();
    _viewModel.updateOcrText(_ocrController.text);
    final detail = await _viewModel.analyzeSelected();
    if (detail != null && mounted) {
      context.push('/analyses/${detail.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 17,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'SnapSense AI',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await widget.authRepository.refreshHealth();
          await _viewModel.loadRecent();
        },
        child: ListenableBuilder(
          listenable: Listenable.merge([_viewModel, widget.authRepository]),
          builder: (context, _) {
            final userName =
                widget.authRepository.user?.fullName.split(' ').first ??
                'there';
            final health = widget.authRepository.healthStatus;
            final selected = _viewModel.selectedImage;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                Text(
                  'WELCOME, ${userName.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Scan & understand',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Snap a photo or pick from gallery. Text is extracted on-device '
                  'before uploading a compressed copy.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                if (health != null && !health.aiConfigured)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: StatusBanner(
                      tone: BannerTone.warning,
                      message:
                          'Server GEMINI_API_KEY is not configured yet. '
                          'Add it in backend environment settings to enable AI analysis.',
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _viewModel.isAnalyzing
                                    ? null
                                    : () async {
                                        _ocrController.clear();
                                        await _viewModel.pickFromCamera();
                                        if (mounted &&
                                            _viewModel.ocrText.isNotEmpty) {
                                          _ocrController.text =
                                              _viewModel.ocrText;
                                        }
                                      },
                                icon: const Icon(Icons.camera_alt_rounded),
                                label: const Text('Camera'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _viewModel.isAnalyzing
                                    ? null
                                    : () async {
                                        _ocrController.clear();
                                        await _viewModel.pickFromGallery();
                                        if (mounted &&
                                            _viewModel.ocrText.isNotEmpty) {
                                          _ocrController.text =
                                              _viewModel.ocrText;
                                        }
                                      },
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Gallery'),
                              ),
                            ),
                          ],
                        ),
                        if (selected != null) ...[
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 280),
                              child: Image.memory(
                                selected.bytes,
                                fit: BoxFit.cover,
                                width: double.infinity,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 15,
                                color: scheme.secondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${selected.filename} · ${selected.sizeKb} KB compressed',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              if (_viewModel.isRunningOcr)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _ocrController,
                            minLines: 2,
                            maxLines: 5,
                            onChanged: _viewModel.updateOcrText,
                            decoration: InputDecoration(
                              labelText: 'On-device OCR text (editable)',
                              hintText: _viewModel.isRunningOcr
                                  ? 'Reading text on-device...'
                                  : 'Optional — Gemini also reads the image directly.',
                            ),
                          ),
                          if (_viewModel.analyzeError != null) ...[
                            const SizedBox(height: 10),
                            StatusBanner(
                              tone: BannerTone.danger,
                              message: _viewModel.analyzeError!,
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              OutlinedButton(
                                onPressed: _viewModel.isAnalyzing
                                    ? null
                                    : () {
                                        _ocrController.clear();
                                        _viewModel.clearSelection();
                                      },
                                child: const Text('Clear'),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _viewModel.isAnalyzing
                                      ? null
                                      : _onAnalyze,
                                  icon: _viewModel.isAnalyzing
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.auto_awesome_rounded),
                                  label: Text(
                                    _viewModel.isAnalyzing
                                        ? 'Analyzing...'
                                        : 'Analyze Image',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Expanded(
                      child: _UseCaseChip(
                        icon: Icons.campaign_outlined,
                        title: 'Notices',
                        subtitle: 'Deadlines & actions',
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: _UseCaseChip(
                        icon: Icons.receipt_long_outlined,
                        title: 'Bills',
                        subtitle: 'Totals & dates',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Expanded(
                      child: _UseCaseChip(
                        icon: Icons.menu_book_outlined,
                        title: 'Textbooks',
                        subtitle: 'Simple summaries',
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: _UseCaseChip(
                        icon: Icons.medication_outlined,
                        title: 'Labels',
                        subtitle: 'Plain-English info',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Analyses',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: () => context.go('/history'),
                      child: const Text('View all'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_viewModel.isLoadingRecent && _viewModel.recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_viewModel.recentError != null)
                  StatusBanner(
                    tone: BannerTone.warning,
                    message: _viewModel.recentError!,
                    action: TextButton(
                      onPressed: _viewModel.loadRecent,
                      child: const Text('Retry'),
                    ),
                  )
                else if (_viewModel.recent.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Icon(
                            Icons.document_scanner_outlined,
                            size: 36,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'No scans yet',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap Camera or Gallery above to analyze your first image.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._viewModel.recent.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AnalysisCard(
                        item: item,
                        analysisRepository: widget.analysisRepository,
                        onTap: () => context.push('/analyses/${item.id}'),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _UseCaseChip extends StatelessWidget {
  const _UseCaseChip({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
