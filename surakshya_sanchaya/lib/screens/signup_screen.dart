import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/auth/auth_api_client.dart';
import '../services/auth/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand.dart';
import '../widgets/language_menu_button.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.onAuthenticated});

  final VoidCallback? onAuthenticated;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.register(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        confirmPassword: _confirmController.text,
      );
      if (!mounted) return;
      widget.onAuthenticated?.call();
      // _AuthGate rebuilds on auth state change; pop back to root so the
      // new auth screen is shown without a stale Login route underneath.
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = AppStrings.of(context).registrationFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const AppBrand(),
        actions: const [LanguageMenuButton(), SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.greenSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.person_add_outlined, color: AppTheme.green),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.signUpTitle, style: theme.textTheme.headlineSmall),
                            const SizedBox(height: 4),
                            Text(s.appTitle, style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.red.withAlpha(14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.red.withAlpha(60)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: AppTheme.red, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_error!, style: const TextStyle(color: AppTheme.redDark))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              focusNode: _nameFocus,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_emailFocus),
                              decoration: InputDecoration(
                                labelText: s.fullNameLabel,
                                hintText: s.nameHint,
                                prefixIcon: const Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().length < 2) ? s.requiredField : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              focusNode: _emailFocus,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_passwordFocus),
                              decoration: InputDecoration(
                                labelText: s.emailLabel,
                                hintText: s.emailHint,
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                              validator: (v) {
                                final value = (v ?? '').trim();
                                if (value.isEmpty) return s.requiredField;
                                if (!value.contains('@') || !value.contains('.')) return s.invalidEmail;
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              obscureText: _obscure,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_confirmFocus),
                              decoration: InputDecoration(
                                labelText: s.passwordLabel,
                                hintText: s.passwordHint,
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _obscure ? s.showPassword : s.hidePassword,
                                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () {
                                    setState(() => _obscure = !_obscure);
                                    FocusScope.of(context).requestFocus(_passwordFocus);
                                  },
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return s.requiredField;
                                if (v.length < 8) return s.passwordTooShort;
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _confirmController,
                              focusNode: _confirmFocus,
                              obscureText: _obscureConfirm,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: s.confirmPasswordLabel,
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _obscureConfirm ? s.showPassword : s.hidePassword,
                                  icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () {
                                    setState(() => _obscureConfirm = !_obscureConfirm);
                                    FocusScope.of(context).requestFocus(_confirmFocus);
                                  },
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return s.requiredField;
                                if (v != _passwordController.text) return s.passwordsDoNotMatch;
                                return null;
                              },
                              onFieldSubmitted: (_) => _submit(),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _submit,
                                child: _loading
                                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : Text(s.createAccountButton),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(s.haveAccount, style: theme.textTheme.bodyMedium),
                      TextButton(
                        onPressed: _loading ? null : () => Navigator.of(context).pop(),
                        child: Text(s.loginLink),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
