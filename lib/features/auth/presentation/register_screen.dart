import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/auth_models.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/theme/colors.dart';
import '../providers/auth_providers.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  AccountType _accountType = AccountType.tenant;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _createAccount() async {
    final error =
        await ref.read(authStateProvider.notifier).createAccount(
              fullName: _fullName.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
              accountType: _accountType,
              phone: _phone.text.trim(),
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
            isSignIn: false,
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
          isSignIn: false,
          accountType: _accountType,
        );
    if (!mounted || error == null) return;
    _snack(error);
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(authBusyProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthLogoHeader(),
              const SizedBox(height: 32),
              const Text('JOIN RENTLEY',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('Create your account',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy)),
              const SizedBox(height: 6),
              const Text(
                  "Choose how you'll use Rentley. You can update this later.",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 14)),
              const SizedBox(height: 24),
              const AuthFieldLabel('Account type'),
              AccountTypeSelector(
                  selected: _accountType,
                  onChanged: (t) => setState(() => _accountType = t)),
              const SizedBox(height: 16),
              const AuthFieldLabel('Full name'),
              AuthTextField(
                controller: _fullName,
                hint: 'e.g. Aladin Hossain',
                icon: Icons.person_outline,
                keyboardType: TextInputType.name,
              ),
              const SizedBox(height: 16),
              const AuthFieldLabel('Email address'),
              AuthTextField(
                controller: _email,
                hint: 'name@example.com',
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              // NEW UPDATE (Phone Number field during Sign Up)
              const AuthFieldLabel('Phone number'),
              AuthTextField(
                controller: _phone,
                hint: 'e.g. 01712345678 (optional)',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              const AuthFieldLabel('Password'),
              AuthTextField(
                controller: _password,
                hint: 'At least 8 characters',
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
              const SizedBox(height: 6),
              const Text('Use 8+ characters with at least one number.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: busy ? null : _createAccount,
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Create account',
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
                  prefix: 'Already have an account?',
                  link: 'Sign in',
                  route: AppRoutes.login),
            ],
          ),
        ),
      ),
    );
  }
}