import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/auth_models.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/theme/colors.dart';
import '../providers/auth_providers.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  AccountType _accountType = AccountType.tenant;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _signIn() async {
    final error = await ref.read(authStateProvider.notifier).signIn(
          email: _email.text.trim(),
          password: _password.text,
          accountType: _accountType,
        );
    if (!mounted || error == null) return;
    _snack(error);
  }

  Future<void> _google() async {
    // UPDATED SECTION (Mini Phase 3.1 - Native Google Sign-In when Firebase is active; mock picker in tests)
    if (FirebaseBootstrap.isReady) {
      final error = await ref.read(authStateProvider.notifier).signInWithGoogle(
            email: '',
            fullName: '',
            isSignIn: true,
            accountType: _accountType,
          );
      if (!mounted || error == null) return;
      _snack(error);
      return;
    }
    final account = await showGoogleAccountPicker(context);
    if (account == null || !mounted) return;
    final error = await ref.read(authStateProvider.notifier).signInWithGoogle(
          email: account.email,
          fullName: account.name,
          isSignIn: true,
          accountType: _accountType,
        );
    if (!mounted || error == null) return;
    _snack(error);
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(authBusyProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthLogoHeader(),
              const SizedBox(height: 24),
              Text('WELCOME BACK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('Sign in to Rentley',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: scheme.onSurface)),
              const SizedBox(height: 6),
              Text(
                'Use demo@rentley.app for pre-loaded demo data, or any other email for a clean account.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 24),
              const AuthFieldLabel('Account type'),
              AccountTypeSelector(
                  selected: _accountType,
                  onChanged: (t) => setState(() => _accountType = t)),
              const SizedBox(height: 16),
              const AuthFieldLabel('Email address'),
              AuthTextField(
                controller: _email,
                hint: 'name@example.com',
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              const AuthFieldLabel('Password'),
              AuthTextField(
                controller: _password,
                hint: 'Enter your password',
                icon: Icons.lock_outline,
                obscureText: _obscure,
                suffix: IconButton(
                  icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.mutedText),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go(AppRoutes.forgotPassword),
                  child: const Text('Forgot password?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w600,
                          fontSize: 13)),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: busy ? null : _signIn,
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Sign In',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              const OrDivider(),
              const SizedBox(height: 16),
              GoogleSignInButton(onTap: _google, busy: busy),
              const SizedBox(height: 24),
              const AuthFooterLink(
                  prefix: "Don't have an account?",
                  link: 'Create account',
                  route: AppRoutes.register),
            ],
          ),
        ),
      ),
    );
  }
}