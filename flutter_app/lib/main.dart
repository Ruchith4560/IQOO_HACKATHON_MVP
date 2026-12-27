import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/repositories/analysis_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/image_service.dart';
import 'data/services/ocr_service.dart';
import 'data/services/token_storage.dart';
import 'data/services/voice_service.dart';
import 'ui/core/app_constants.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient(baseUrl: AppConstants.defaultApiBaseUrl);
  final tokenStorage = TokenStorage();
  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
    defaultBaseUrl: AppConstants.defaultApiBaseUrl,
  );
  final analysisRepository = AnalysisRepository(apiClient: apiClient);
  authRepository.onClearUserData = analysisRepository.clearCache;

  runApp(
    SnapSenseApp(
      authRepository: authRepository,
      analysisRepository: analysisRepository,
      imageService: ImageService(),
      ocrService: OcrService(),
      voiceService: VoiceService(),
    ),
  );
}
