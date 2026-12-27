import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/analysis_repository.dart';
import '../../../core/app_constants.dart';
import '../../../core/widgets/analysis_card.dart';
import '../../../core/widgets/status_banner.dart';
import '../view_models/history_view_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.analysisRepository});

  final AnalysisRepository analysisRepository;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final HistoryViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = HistoryViewModel(
      analysisRepository: widget.analysisRepository,
    );
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all history?'),
        content: const Text(
          'All saved analyses, images, and chat messages will be deleted permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _viewModel.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _viewModel.total > 0
                  ? 'Saved History (${_viewModel.total})'
                  : 'Saved History',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              if (_viewModel.items.isNotEmpty)
                TextButton(
                  onPressed: _confirmClearAll,
                  child: Text(
                    'Clear All',
                    style: TextStyle(color: scheme.error),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              SizedBox(
                height: 46,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: AppConstants.categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final option = AppConstants.categories[index];
                    final selected = _viewModel.selectedCategory == option.key;
                    return FilterChip(
                      selected: selected,
                      label: Text(option.label),
                      onSelected: (_) => _viewModel.load(
                        category: option.key,
                        updateFilter: true,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _viewModel.load(),
                  child: _buildList(context, scheme),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, ColorScheme scheme) {
    if (_viewModel.isLoading && _viewModel.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          StatusBanner(
            tone: BannerTone.danger,
            message: _viewModel.errorMessage!,
            action: TextButton(
              onPressed: () => _viewModel.load(),
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }
    if (_viewModel.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(Icons.history_rounded, size: 46, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          const Text(
            'No saved analyses here',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            _viewModel.selectedCategory == null
                ? 'Your scanned documents and labels will show up here.'
                : 'Try switching to "All" categories above.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: _viewModel.items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _viewModel.items[index];
        return AnalysisCard(
          item: item,
          analysisRepository: widget.analysisRepository,
          onTap: () => context.push('/analyses/${item.id}'),
          onDelete: () => _viewModel.deleteItem(item.id),
        );
      },
    );
  }
}
