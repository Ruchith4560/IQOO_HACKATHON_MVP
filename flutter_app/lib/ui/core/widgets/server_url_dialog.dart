import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/auth_repository.dart';

Future<void> showServerUrlDialog({
  required BuildContext context,
  required AuthRepository authRepository,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (_) => _ServerUrlDialog(
      initialUrl: authRepository.currentBaseUrl,
      defaultUrl: authRepository.defaultBaseUrl,
    ),
  );

  if (result == null) return;
  await authRepository.updateServerUrl(result);
  if (context.mounted) {
    final msg = authRepository.healthStatus != null
        ? 'Connected to ${authRepository.currentBaseUrl}'
        : 'Saved URL, but server is unreachable right now.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _ServerUrlDialog extends StatefulWidget {
  const _ServerUrlDialog({required this.initialUrl, required this.defaultUrl});

  final String initialUrl;
  final String defaultUrl;

  @override
  State<_ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends State<_ServerUrlDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Backend Server URL'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Emulator default: http://10.0.2.2:8000\n'
              'Phone on Wi-Fi: http://<PC-LAN-IP>:8000\n'
              'Production: https://your-api.onrender.com',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _controller,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Server URL',
                hintText: 'https://your-api.onrender.com',
              ),
              validator: (value) {
                final trimmed = (value ?? '').trim();
                if (trimmed.isEmpty) return null; // Resets to default.
                final uri = Uri.tryParse(trimmed);
                if (uri == null ||
                    (uri.scheme != 'http' && uri.scheme != 'https') ||
                    uri.host.isEmpty) {
                  return 'Enter a valid http:// or https:// URL';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(widget.defaultUrl),
          child: const Text('Reset Default'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
