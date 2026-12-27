import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../core/widgets/server_url_dialog.dart';
import '../../../core/widgets/status_banner.dart';
import '../view_models/auth_view_model.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final AuthViewModel _viewModel;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _viewModel = AuthViewModel(authRepository: widget.authRepository);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await _viewModel.submit(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 18,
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
        actions: [
          IconButton(
            tooltip: 'Configure backend URL',
            icon: const Icon(Icons.dns_outlined),
            onPressed: () => showServerUrlDialog(
              context: context,
              authRepository: widget.authRepository,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_viewModel, widget.authRepository]),
          builder: (context, _) {
            final health = widget.authRepository.healthStatus;
            final healthError = widget.authRepository.healthError;
            final isLogin = _viewModel.mode == AuthMode.login;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Understand anything you see.',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800, height: 1.18),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Snap notices, receipts, medicine labels, textbook pages, '
                    'and everyday objects. Get grounded explanations and ask '
                    'follow-up questions by text or voice.',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (health != null && !health.aiConfigured)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: StatusBanner(
                        tone: BannerTone.warning,
                        message: 'Backend is online, but GEMINI_API_KEY is not configured yet on the server.',
                      ),
                    )
                  else if (healthError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StatusBanner(
                        tone: BannerTone.warning,
                        icon: Icons.cloud_off_rounded,
                        message:
                            'Server unreachable (${widget.authRepository.currentBaseUrl}). '
                            'Tap the server icon above to change URL.',
                        action: TextButton(
                          onPressed: widget.authRepository.refreshHealth,
                          child: const Text('Retry'),
                        ),
                      ),
                    )
                  else if (health != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StatusBanner(
                        tone: BannerTone.info,
                        icon: Icons.verified_rounded,
                        message: 'Connected · ${health.model}',
                      ),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<AuthMode>(
                              segments: const [
                                ButtonSegment(
                                  value: AuthMode.login,
                                  label: Text('Sign In'),
                                ),
                                ButtonSegment(
                                  value: AuthMode.register,
                                  label: Text('Create Account'),
                                ),
                              ],
                              selected: {_viewModel.mode},
                              onSelectionChanged: (selected) {
                                _viewModel.setMode(selected.first);
                              },
                            ),
                            const SizedBox(height: 18),
                            if (!isLogin) ...[
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                autofillHints: const [AutofillHints.name],
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                  ),
                                ),
                                validator: (value) {
                                  if ((value ?? '').trim().length < 2) {
                                    return 'Enter your name (at least 2 characters)';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                labelText: 'Email Address',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (value) {
                                final v = (value ?? '').trim();
                                if (v.isEmpty || !v.contains('@')) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              autofillHints: [
                                isLogin
                                    ? AutofillHints.password
                                    : AutofillHints.newPassword,
                              ],
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                final v = value ?? '';
                                if (isLogin && v.isEmpty) {
                                  return 'Enter your password';
                                }
                                if (!isLogin && v.length < 8) {
                                  return 'Use at least 8 characters';
                                }
                                return null;
                              },
                            ),
                            if (_viewModel.errorMessage != null) ...[
                              const SizedBox(height: 12),
                              StatusBanner(
                                tone: BannerTone.danger,
                                message: _viewModel.errorMessage!,
                              ),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _viewModel.isSubmitting
                                  ? null
                                  : _onSubmit,
                              child: _viewModel.isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      isLogin ? 'Sign In' : 'Create Account',
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
