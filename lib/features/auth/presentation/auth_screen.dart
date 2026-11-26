import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/l10n/app_localizations.dart';
import '../domain/auth_failure.dart';
import 'auth_providers.dart';

enum AuthScreenMode { signIn, signUp, resetPassword }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({required this.mode, super.key});
  final AuthScreenMode mode;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final auth = ref.read(authRepositoryProvider);
    final l10n = AppLocalizations.of(context);
    try {
      switch (widget.mode) {
        case AuthScreenMode.signIn:
          await auth.signIn(email: _emailController.text, password: _passwordController.text);
        case AuthScreenMode.signUp:
          final result = await auth.signUp(email: _emailController.text, password: _passwordController.text);
          if (result.emailConfirmationRequired && mounted) {
            setState(() {
              _message = l10n.verifyEmailMessage;
              _isError = false;
            });
          }
        case AuthScreenMode.resetPassword:
          await auth.requestPasswordReset(email: _emailController.text);
          if (mounted) {
            setState(() {
              _message = l10n.resetEmailSent;
              _isError = false;
            });
          }
      }
    } on AuthFailure catch (failure) {
      if (mounted) {
        setState(() {
          _message = _failureMessage(l10n, failure.code);
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _failureMessage(AppLocalizations l10n, AuthFailureCode code) => switch (code) {
        AuthFailureCode.invalidCredentials => l10n.authInvalidCredentials,
        AuthFailureCode.emailNotConfirmed => l10n.authEmailNotConfirmed,
        AuthFailureCode.weakPassword => l10n.authWeakPassword,
        AuthFailureCode.emailInUse => l10n.authEmailInUse,
        AuthFailureCode.rateLimited => l10n.authRateLimited,
        AuthFailureCode.network => l10n.authNetworkError,
        AuthFailureCode.unknown => l10n.authGenericError,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isReset = widget.mode == AuthScreenMode.resetPassword;
    final isSignUp = widget.mode == AuthScreenMode.signUp;
    final title = isReset ? l10n.resetPassword : isSignUp ? l10n.createAccount : l10n.signIn;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Text(l10n.appName, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 28),
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 20),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: isReset ? TextInputAction.done : TextInputAction.next,
                        decoration: InputDecoration(labelText: l10n.email),
                        validator: (value) => value == null || !value.contains('@') ? l10n.authEmailRequired : null,
                      ),
                      if (!isReset) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          autofillHints: [isSignUp ? AutofillHints.newPassword : AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(labelText: l10n.password),
                          validator: (value) => value == null || value.isEmpty ? l10n.authPasswordRequired : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                      ],
                      if (_message != null) ...[
                        const SizedBox(height: 16),
                        Semantics(liveRegion: true, child: Text(_message!, style: TextStyle(color: _isError ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.secondary))),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(isReset ? l10n.sendResetLink : isSignUp ? l10n.createAccount : l10n.signIn))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (widget.mode == AuthScreenMode.signIn) ...[
                  TextButton(onPressed: () => context.go('/reset-password'), child: Text(l10n.forgotPassword)),
                  TextButton(onPressed: () => context.go('/sign-up'), child: Text(l10n.noAccount)),
                ] else if (widget.mode == AuthScreenMode.signUp)
                  TextButton(onPressed: () => context.go('/sign-in'), child: Text(l10n.haveAccount))
                else
                  TextButton(onPressed: () => context.go('/sign-in'), child: Text(l10n.backToSignIn)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
