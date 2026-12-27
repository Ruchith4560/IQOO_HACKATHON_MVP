import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/analysis_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../core/widgets/server_url_dialog.dart';
import '../view_models/settings_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.authRepository,
    required this.analysisRepository,
  });

  final AuthRepository authRepository;
  final AnalysisRepository analysisRepository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = SettingsViewModel(
      authRepository: widget.authRepository,
      analysisRepository: widget.analysisRepository,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _confirmAction({
    required String title,
    required String body,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onConfirm();
      if (mounted && _viewModel.statusMessage != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_viewModel.statusMessage!)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profile & Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.authRepository, _viewModel]),
        builder: (context, _) {
          final user = widget.authRepository.user;
          final health = widget.authRepository.healthStatus;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          (user?.fullName.isNotEmpty ?? false)
                              ? user!.fullName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.fullName ?? 'SnapSense User',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? '',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Preferences',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Theme'),
                          DropdownButton<String>(
                            value: widget.authRepository.themePreference,
                            underline: const SizedBox.shrink(),
                            items: const [
                              DropdownMenuItem(
                                value: 'system',
                                child: Text('System'),
                              ),
                              DropdownMenuItem(
                                value: 'light',
                                child: Text('Light'),
                              ),
                              DropdownMenuItem(
                                value: 'dark',
                                child: Text('Dark'),
                              ),
                            ],
                            onChanged: _viewModel.isBusy
                                ? null
                                : (val) {
                                    if (val != null) _viewModel.setTheme(val);
                                  },
                          ),
                        ],
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto-read AI replies (TTS)'),
                        subtitle: const Text('Speak answers automatically'),
                        value: widget.authRepository.voiceRepliesEnabled,
                        onChanged: _viewModel.isBusy
                            ? null
                            : _viewModel.setVoiceReplies,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: Icon(Icons.dns_outlined, color: scheme.primary),
                  title: const Text('Backend Server URL'),
                  subtitle: Text(
                    '${widget.authRepository.currentBaseUrl}\n'
                    '${health != null ? (health.aiConfigured ? "Online · ${health.model}" : "Online · API key missing") : "Unreachable"}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => showServerUrlDialog(
                    context: context,
                    authRepository: widget.authRepository,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Privacy & Data',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Images are re-encoded server-side to strip EXIF GPS metadata, '
                        'isolated to your account, and sent to Gemini with server-side '
                        'storage disabled (store=False).',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _viewModel.isBusy
                            ? null
                            : () => _confirmAction(
                                title: 'Clear history?',
                                body: 'This permanently deletes all saved scans and chats.',
                                confirmLabel: 'Clear',
                                onConfirm: _viewModel.clearHistory,
                              ),
                        icon: const Icon(Icons.delete_sweep_outlined),
                        label: const Text('Clear Analysis History'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _viewModel.isBusy ? null : _viewModel.logout,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Sign Out'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.error,
                          side: BorderSide(color: scheme.error),
                        ),
                        onPressed: _viewModel.isBusy
                            ? null
                            : () => _confirmAction(
                                title: 'Delete account?',
                                body: 'This permanently deletes your account, scans, images, and chats.',
                                confirmLabel: 'Delete Account',
                                onConfirm: _viewModel.deleteAccount,
                              ),
                        icon: const Icon(Icons.person_remove_outlined),
                        label: const Text('Delete Account & Data'),
                      ),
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
