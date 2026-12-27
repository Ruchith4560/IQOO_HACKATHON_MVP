import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'data/repositories/analysis_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/services/image_service.dart';
import 'data/services/ocr_service.dart';
import 'data/services/voice_service.dart';
import 'ui/core/app_constants.dart';
import 'ui/core/router.dart';
import 'ui/core/theme.dart';

class SnapSenseApp extends StatefulWidget {
  const SnapSenseApp({
    super.key,
    required this.authRepository,
    required this.analysisRepository,
    required this.imageService,
    required this.ocrService,
    required this.voiceService,
  });

  final AuthRepository authRepository;
  final AnalysisRepository analysisRepository;
  final ImageService imageService;
  final OcrService ocrService;
  final VoiceService voiceService;

  @override
  State<SnapSenseApp> createState() => _SnapSenseAppState();
}

class _SnapSenseAppState extends State<SnapSenseApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(
      authRepository: widget.authRepository,
      analysisRepository: widget.analysisRepository,
      imageService: widget.imageService,
      ocrService: widget.ocrService,
      voiceService: widget.voiceService,
    );
    widget.authRepository.initialize();
  }

  @override
  void dispose() {
    widget.ocrService.dispose();
    widget.voiceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authRepository,
      builder: (context, _) {
        return MaterialApp.router(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: SnapSenseTheme.light(),
          darkTheme: SnapSenseTheme.dark(),
          themeMode: widget.authRepository.themeMode,
          routerConfig: _router,
        );
      },
    );
  }
}
