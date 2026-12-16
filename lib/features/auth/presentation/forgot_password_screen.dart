import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/colors.dart';
import '../providers/auth_providers.dart';
import '../providers/firebase_auth_repository.dart';
import 'auth_widgets.dart';

/// 3 steps: email → code + new password → done.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  bool _sentEmailLink = false;
  int _step = 0; // 0 = email, 1 = code+password, 2 = done

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _sendCode() async {
    setState(() => _busy = true);
    try {
      final code = await ref
          .read(authRepositoryProvider)
          .sendPasswordResetCode(email: _email.text.trim());
      if (!mounted) return;
      if (code == FirebaseAuthRepository.firebaseEmailLinkSentinel) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Reset link sent'),
            content: Text(
              'A password reset link was sent to ${_email.text.trim()}.\n\nOpen the link in your email inbox to choose a new password, then return here to sign in.',
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK')),
            ],
          ),
        );
        if (mounted) {
          setState(() {
            _sentEmailLink = true;
            _step = 2;
          });
        }
        return;
      }
      // MOCK: show the code. In production it arrives by email only.
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Code sent (demo)'),
          content: Text(
              'A 6-digit code was sent to ${_email.text.trim()}.\n\nDemo code: $code\n\n(In production this arrives by email.)'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK')),
          ],
        ),
      );
      if (mounted) {
        setState(() {
          _sentEmailLink = false;
          _step = 1;
        });
      }
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            email: _email.text.trim(),
            code: _code.text.trim(),
            newPassword: _newPassword.text,
          );
      if (!mounted) return;
      setState(() => _step = 2);
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: scheme.onSurface),
          onPressed: () => _step == 1
              ? setState(() => _step = 0)
              : context.go(AppRoutes.login),
        ),
        title: Text('Reset Password',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: switch (_step) {
            0 => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Enter the email address linked to your account and we\'ll send you a 6-digit reset code.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.mutedText, fontSize: 14)),
                  const SizedBox(height: 24),
                  const AuthFieldLabel('Email address'),
                  AuthTextField(
                    controller: _email,
                    hint: 'name@example.com',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _busy ? null : _sendCode,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Send Reset Code',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            1 => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Enter the 6-digit code from your email and choose a new password.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.mutedText, fontSize: 14)),
                  const SizedBox(height: 24),
                  const AuthFieldLabel('Reset code'),
                  AuthTextField(
                    controller: _code,
                    hint: '6-digit code',
                    icon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  const AuthFieldLabel('New password'),
                  AuthTextField(
                    controller: _newPassword,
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
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('Use 8+ characters with at least one number.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.mutedText, fontSize: 12)),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _busy ? null : _resetPassword,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Reset Password',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            _ => Column(
                children: [
                  const SizedBox(height: 24),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.greenAccent.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_circle_outline,
                        color: AppColors.greenAccent, size: 40),
                  ),
                  const SizedBox(height: 16),
                  Text(
                      _sentEmailLink ? 'Reset link sent' : 'Password updated',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy)),
                  const SizedBox(height: 6),
                  Text(
                      _sentEmailLink
                          ? 'Check ${_email.text.trim()} for the reset link, then sign in with your new password.'
                          : 'Your password has been reset. Sign in with your new password.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.mutedText, fontSize: 14)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () => context.go(AppRoutes.login),
                      child: const Text('Back to Sign In',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
          },
        ),
      ),
    );
  }
}