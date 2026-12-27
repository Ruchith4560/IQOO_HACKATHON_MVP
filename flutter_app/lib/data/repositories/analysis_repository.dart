import 'dart:typed_data';

import '../models/api_models.dart';
import '../services/api_client.dart';

class AnalysisRepository {
  AnalysisRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;
  final Map<String, Uint8List> _imageCache = {};

  Future<AnalysisListResponse> listAnalyses({
    int limit = 20,
    int offset = 0,
    String? category,
  }) {
    return _apiClient.listAnalyses(
      limit: limit,
      offset: offset,
      category: category,
    );
  }

  Future<AnalysisDetail> getAnalysis(String id) {
    return _apiClient.getAnalysis(id);
  }

  Future<AnalysisDetail> createAnalysis({
    required Uint8List imageBytes,
    required String filename,
    String ocrText = '',
  }) {
    return _apiClient.createAnalysis(
      imageBytes: imageBytes,
      filename: filename,
      ocrText: ocrText,
    );
  }

  Future<AnalysisDetail> updateAnalysis(
    String id, {
    String? title,
    bool? isSaved,
  }) {
    return _apiClient.updateAnalysis(id, title: title, isSaved: isSaved);
  }

  Future<void> deleteAnalysis(String id) async {
    await _apiClient.deleteAnalysis(id);
    _imageCache.remove('${id}_thumb');
    _imageCache.remove('${id}_full');
  }

  Future<void> clearAllAnalyses() async {
    await _apiClient.clearAllAnalyses();
    _imageCache.clear();
  }

  Future<AskQuestionResponse> askQuestion({
    required String analysisId,
    required String question,
  }) {
    return _apiClient.askQuestion(analysisId: analysisId, question: question);
  }

  Future<Uint8List> getImageBytes(
    String analysisId, {
    String variant = 'thumb',
  }) async {
    final key = '${analysisId}_$variant';
    final cached = _imageCache[key];
    if (cached != null) return cached;

    final bytes = await _apiClient.fetchAnalysisImageBytes(
      analysisId,
      variant: variant,
    );
    // Bound in-memory cache size to avoid excessive RAM usage on low-end devices.
    if (_imageCache.length >= 60) {
      _imageCache.remove(_imageCache.keys.first);
    }
    _imageCache[key] = bytes;
    return bytes;
  }

  void clearCache() {
    _imageCache.clear();
  }
}
