import 'package:flutter/foundation.dart';

import '../../../../data/models/api_models.dart';
import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/image_service.dart';
import '../../../../data/services/ocr_service.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required AnalysisRepository analysisRepository,
    required ImageService imageService,
    required OcrService ocrService,
  }) : _analysisRepository = analysisRepository,
       _imageService = imageService,
       _ocrService = ocrService;

  final AnalysisRepository _analysisRepository;
  final ImageService _imageService;
  final OcrService _ocrService;

  List<AnalysisSummary> _recent = const [];
  List<AnalysisSummary> get recent => _recent;

  bool _isLoadingRecent = false;
  bool get isLoadingRecent => _isLoadingRecent;

  String? _recentError;
  String? get recentError => _recentError;

  PreparedImage? _selectedImage;
  PreparedImage? get selectedImage => _selectedImage;

  bool _isRunningOcr = false;
  bool get isRunningOcr => _isRunningOcr;

  String _ocrText = '';
  String get ocrText => _ocrText;

  bool _isAnalyzing = false;
  bool get isAnalyzing => _isAnalyzing;

  String? _analyzeError;
  String? get analyzeError => _analyzeError;

  Future<void> loadRecent() async {
    _isLoadingRecent = true;
    _recentError = null;
    notifyListeners();

    try {
      final result = await _analysisRepository.listAnalyses(limit: 5);
      _recent = result.items;
    } on ApiException catch (e) {
      _recentError = e.message;
    } catch (_) {
      _recentError = 'Failed to load recent analyses.';
    } finally {
      _isLoadingRecent = false;
      notifyListeners();
    }
  }

  Future<void> pickFromCamera() => _pickImage(fromCamera: true);

  Future<void> pickFromGallery() => _pickImage(fromCamera: false);

  Future<void> _pickImage({required bool fromCamera}) async {
    _analyzeError = null;
    notifyListeners();

    try {
      final picked = fromCamera
          ? await _imageService.pickFromCamera()
          : await _imageService.pickFromGallery();
      if (picked == null) return;

      _selectedImage = picked;
      _ocrText = '';
      _isRunningOcr = true;
      notifyListeners();

      final extracted = await _ocrService.extractTextFromPath(picked.filePath);
      _ocrText = extracted;
    } catch (_) {
      _analyzeError = 'Could not open image picker. Check camera permissions.';
    } finally {
      _isRunningOcr = false;
      notifyListeners();
    }
  }

  void updateOcrText(String value) {
    _ocrText = value;
  }

  void clearSelection() {
    _selectedImage = null;
    _ocrText = '';
    _analyzeError = null;
    notifyListeners();
  }

  Future<AnalysisDetail?> analyzeSelected() async {
    final image = _selectedImage;
    if (image == null) return null;

    _isAnalyzing = true;
    _analyzeError = null;
    notifyListeners();

    try {
      final detail = await _analysisRepository.createAnalysis(
        imageBytes: image.bytes,
        filename: image.filename,
        ocrText: _ocrText,
      );
      _selectedImage = null;
      _ocrText = '';
      await loadRecent();
      return detail;
    } on ApiException catch (e) {
      _analyzeError = e.message;
      return null;
    } catch (_) {
      _analyzeError = 'Analysis failed. Please try again.';
      return null;
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }
}
