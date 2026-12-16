import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/validators.dart';
import '../../../core/models/auth_models.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/app_logo.dart';

class AuthLogoHeader extends StatelessWidget {
  const AuthLogoHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AppLogo(size: 44),
        const SizedBox(width: 10),
        Text.rich(
          TextSpan(
            children: const [
              TextSpan(
                  text: 'Rent',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy)),
              TextSpan(
                  text: 'ley',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.greenAccent)),
            ],
          ),
        ),
      ],
    );
  }
}

class AccountTypeSelector extends StatelessWidget {
  final AccountType selected;
  final ValueChanged<AccountType> onChanged;
  const AccountTypeSelector(
      {super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const options = [
      (type: AccountType.propertyOwner,
          icon: Icons.apartment_rounded, label: 'Property owner'),
      (type: AccountType.tenant,
          icon: Icons.person_outline_rounded, label: 'Tenant'),
    ];

    return Row(
      children: [
        for (final option in options)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                  right: option.type == AccountType.propertyOwner ? 6 : 0,
                  left: option.type == AccountType.tenant ? 6 : 0),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onChanged(option.type),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selected == option.type
                        ? AppColors.lightBlue.withOpacity(0.12)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected == option.type
                          ? AppColors.navy
                          : const Color(0xFFE0E6EF),
                      width: selected == option.type ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(option.icon,
                          color: selected == option.type
                              ? AppColors.navy
                              : AppColors.mutedText,
                          size: 26),
                      const SizedBox(height: 6),
                      Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: selected == option.type
                              ? AppColors.navy
                              : AppColors.mutedText,
                        ),
                      ),
                      if (selected == option.type)
                        const Text('Selected',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppColors.mutedText, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final Widget? suffix;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(color: AppColors.mutedText, fontSize: 14),
        prefixIcon: Icon(icon, size: 20, color: AppColors.mutedText),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E6EF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E6EF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightBlue, width: 1.5),
        ),
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child:
                Container(height: 1, color: const Color(0xFFE0E6EF))),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('Or continue with',
              style:
                  TextStyle(color: AppColors.mutedText, fontSize: 12)),
        ),
        Expanded(
            child:
                Container(height: 1, color: const Color(0xFFE0E6EF))),
      ],
    );
  }
}

class GoogleSignInButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool busy;
  const GoogleSignInButton(
      {super.key, required this.onTap, required this.busy});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: Color(0xFFE0E6EF)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: busy ? null : onTap,
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.navy))
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('G',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4285F4))),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text('Continue with Google',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15)),
                  ),
                ],
              ),
      ),
    );
  }
}

/// MOCK account picker — simulates the native Google account chooser.
/// With the real google_sign_in plugin, the OS shows this natively
/// and this sheet is deleted.
Future<({String email, String name})?> showGoogleAccountPicker(
    BuildContext context) {
  const accounts = [
    (
      name: 'Kamrul Hassan (Demo Data)',
      email: 'demo@rentley.app',
    ),
    (
      name: 'New Clean User',
      email: 'new.user@rentley.app',
    ),
  ];

  return showModalBottomSheet<({String email, String name})>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose an account',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: scheme.onSurface)),
              const SizedBox(height: 4),
              Text(
                  'Mock Google picker (live Google OAuth connects in Phase 2)',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.onSurfaceVariant, fontSize: 12)),
              const SizedBox(height: 12),
              for (final account in accounts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.lightBlue.withValues(alpha: 0.2),
                    child: Text(
                      account.name
                          .split(' ')
                          .where((p) => p.isNotEmpty)
                          .map((p) => p[0])
                          .take(2)
                          .join()
                          .toUpperCase(),
                      style: TextStyle(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 13),
                    ),
                  ),
                  title: Text(account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                          fontSize: 14)),
                  subtitle: Text(account.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: scheme.onSurfaceVariant, fontSize: 12)),
                  onTap: () => Navigator.of(context).pop(account),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Small "Label" above auth fields, matching the design.
class AuthFieldLabel extends StatelessWidget {
  final String text;
  const AuthFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.navy,
            fontSize: 14),
      ),
    );
  }
}

/// "Don't have an account? Create account" style footer link.
class AuthFooterLink extends StatelessWidget {
  final String prefix;
  final String link;
  final String route;
  const AuthFooterLink(
      {super.key,
      required this.prefix,
      required this.link,
      required this.route});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(prefix,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(color: AppColors.mutedText, fontSize: 13)),
        ),
        GestureDetector(
          onTap: () => context.go(route),
          child: Text(' $link',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.lightBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ),
      ],
    );
  }
}

// NEW UPDATE (Feedback #1 - Shared Edit Profile Name Dialog)
Future<String?> showEditProfileNameDialog(
  BuildContext context, {
  required String initialName,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _EditProfileNameDialog(initialName: initialName),
  );
}

class _EditProfileNameDialog extends StatefulWidget {
  final String initialName;
  const _EditProfileNameDialog({required this.initialName});

  @override
  State<_EditProfileNameDialog> createState() => _EditProfileNameDialogState();
}

class _EditProfileNameDialogState extends State<_EditProfileNameDialog> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.initialName);
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Display Name'),
      content: TextField(
        controller: _nameCtrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Full Name',
          hintText: 'Enter your full name',
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) {
              setState(() => _errorText = 'Full name is required.');
              return;
            }
            Navigator.pop(context, name);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// NEW UPDATE (Phone Number Collection & Edit Dialog)
Future<String?> showEditPhoneDialog(
  BuildContext context, {
  required String initialPhone,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _EditPhoneDialog(initialPhone: initialPhone),
  );
}

class _EditPhoneDialog extends StatefulWidget {
  final String initialPhone;
  const _EditPhoneDialog({required this.initialPhone});

  @override
  State<_EditPhoneDialog> createState() => _EditPhoneDialogState();
}

class _EditPhoneDialogState extends State<_EditPhoneDialog> {
  late final TextEditingController _phoneCtrl =
      TextEditingController(text: widget.initialPhone);
  String? _errorText;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Phone Number'),
      content: TextField(
        controller: _phoneCtrl,
        autofocus: true,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(
          labelText: 'Phone Number',
          hintText: 'e.g. 01712345678',
          prefixIcon: const Icon(Icons.phone_outlined),
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () {
            final err = validateBdPhone(_phoneCtrl.text);
            if (err != null) {
              setState(() => _errorText = err);
              return;
            }
            Navigator.pop(context, normalizeBdPhone(_phoneCtrl.text));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}