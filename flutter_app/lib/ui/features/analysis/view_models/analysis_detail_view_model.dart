import 'package:flutter/foundation.dart';

import '../../../../data/models/api_models.dart';
import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/voice_service.dart';

class AnalysisDetailViewModel extends ChangeNotifier {
  AnalysisDetailViewModel({
    required String analysisId,
    required AnalysisRepository analysisRepository,
    required AuthRepository authRepository,
    required VoiceService voiceService,
  }) : _analysisId = analysisId,
       _analysisRepository = analysisRepository,
       _authRepository = authRepository,
       _voiceService = voiceService;

  final String _analysisId;
  final AnalysisRepository _analysisRepository;
  final AuthRepository _authRepository;
  final VoiceService _voiceService;

  AnalysisDetail? _analysis;
  AnalysisDetail? get analysis => _analysis;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isSendingChat = false;
  bool get isSendingChat => _isSendingChat;

  String? _chatError;
  String? get chatError => _chatError;

  bool _isListening = false;
  bool get isListening => _isListening;

  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _analysis = await _analysisRepository.getAnalysis(_analysisId);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not load this analysis.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> askQuestion(String rawQuestion) async {
    final question = rawQuestion.trim();
    final current = _analysis;
    if (question.length < 2 || current == null) return false;

    _isSendingChat = true;
    _chatError = null;
    notifyListeners();

    try {
      final res = await _analysisRepository.askQuestion(
        analysisId: current.id,
        question: question,
      );
      _analysis = current.copyWith(
        messages: [...current.messages, res.userMessage, res.assistantMessage],
        suggestedQuestions: res.suggestedFollowups.isNotEmpty
            ? res.suggestedFollowups
            : current.suggestedQuestions,
      );
      if (_authRepository.voiceRepliesEnabled) {
        await speakText(res.assistantMessage.content);
      }
      return true;
    } on ApiException catch (e) {
      _chatError = e.message;
      return false;
    } catch (_) {
      _chatError = 'Failed to send question. Please try again.';
      return false;
    } finally {
      _isSendingChat = false;
      notifyListeners();
    }
  }

  Future<bool> rename(String newTitle) async {
    final current = _analysis;
    final trimmed = newTitle.trim();
    if (current == null || trimmed.isEmpty) return false;

    try {
      _analysis = await _analysisRepository.updateAnalysis(
        current.id,
        title: trimmed,
      );
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> delete() async {
    final current = _analysis;
    if (current == null) return false;

    await _analysisRepository.deleteAnalysis(current.id);
    return true;
  }

  Future<void> speakText(String text) async {
    _isSpeaking = true;
    notifyListeners();
    await _voiceService.speak(text);
    _isSpeaking = false;
    notifyListeners();
  }

  Future<void> stopSpeaking() async {
    await _voiceService.stopSpeaking();
    _isSpeaking = false;
    notifyListeners();
  }

  Future<bool> toggleListening(void Function(String text) onRecognized) async {
    if (_isListening) {
      await _voiceService.stopListening();
      _isListening = false;
      notifyListeners();
      return true;
    }

    _chatError = null;
    final started = await _voiceService.startListening(
      onResult: onRecognized,
      onDone: () {
        _isListening = false;
        notifyListeners();
      },
    );
    _isListening = started;
    if (!started) {
      _chatError =
          'Microphone speech recognition is unavailable on this device.';
    }
    notifyListeners();
    return started;
  }

  @override
  void dispose() {
    _voiceService.stopListening();
    _voiceService.stopSpeaking();
    super.dispose();
  }
}
