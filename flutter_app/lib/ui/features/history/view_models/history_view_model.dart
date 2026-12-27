import 'package:flutter/foundation.dart';

import '../../../../data/models/api_models.dart';
import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/services/api_client.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({required AnalysisRepository analysisRepository})
    : _analysisRepository = analysisRepository;

  final AnalysisRepository _analysisRepository;

  List<AnalysisSummary> _items = const [];
  List<AnalysisSummary> get items => _items;

  int _total = 0;
  int get total => _total;

  String? _selectedCategory;
  String? get selectedCategory => _selectedCategory;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> load({String? category, bool updateFilter = false}) async {
    if (updateFilter) {
      _selectedCategory = category;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _analysisRepository.listAnalyses(
        limit: 50,
        category: _selectedCategory,
      );
      _items = result.items;
      _total = result.total;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load history.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteItem(String id) async {
    await _analysisRepository.deleteAnalysis(id);
    _items = _items.where((item) => item.id != id).toList(growable: false);
    _total = (_total - 1).clamp(0, _total);
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _analysisRepository.clearAllAnalyses();
    _items = const [];
    _total = 0;
    notifyListeners();
  }
}
