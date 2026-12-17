import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_event.dart';

const _commonAdminPasswords = {
  'password', 'password1', 'password123', '12345678', '123456789',
  'abcdefgh', 'qwerty123', 'admin123',
};

bool isValidAdminPassword(String value) {
  return value.trim().isNotEmpty &&
      value.runes.length >= 8 &&
      utf8.encode(value).length <= 72 &&
      !_commonAdminPasswords.contains(value.toLowerCase());
}

void showForgotAdminPasswordDialog(BuildContext context,
    {String initialEmail = ''}) {
  showDialog<void>(
    context: context,
    builder: (_) => _ForgotPasswordDialog(initialEmail: initialEmail),
  );
}

void showChangeAdminPasswordDialog(BuildContext context) {
  showDialog<void>(
      context: context, builder: (_) => const _ChangePasswordDialog());
}

class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  const _ForgotPasswordDialog({required this.initialEmail});

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _emailController;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context
          .read<BhandarRepository>()
          .requestAdminPasswordReset(email: email);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(
        content: Text(
            'If the account is eligible, password reset instructions will be sent.'),
        behavior: SnackBarBehavior.floating,
      ));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException
          ? error.message
          : 'Could not request a password reset.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reset admin password'),
        content: SizedBox(
          width: 380,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Enter the administrator email. If eligible, reset instructions will be sent.'),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                      labelText: 'Admin email', border: OutlineInputBorder()),
                  onSubmitted: (_) => _loading ? null : _submit(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ],
              ]),
        ),
        actions: [
          TextButton(
              onPressed: _loading ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Send instructions')),
        ],
      );
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!isValidAdminPassword(_password.text)) {
      setState(() => _error =
          'Use 8 or more characters (maximum 72 UTF-8 bytes) and avoid common passwords.');
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _error = 'The new passwords do not match.');
      return;
    }
    if (_current.text == _password.text) {
      setState(() =>
          _error = 'Choose a password different from the current password.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<BhandarRepository>().changeAdminPassword(
            currentPassword: _current.text,
            password: _password.text,
          );
      if (!mounted) return;
      context.read<AuthBloc>().add(const AdminPasswordChanged());
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException
          ? error.message
          : 'Could not change the password.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _passwordField(
    String label,
    TextEditingController controller,
    bool obscureText,
    VoidCallback onVisibilityPressed,
  ) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: obscureText ? 'Show password' : 'Hide password',
              onPressed: onVisibilityPressed,
              icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Change admin password'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _passwordField('Current password', _current, _obscureCurrent,
                () => setState(() => _obscureCurrent = !_obscureCurrent)),
            _passwordField('New password', _password, _obscureNew,
                () => setState(() => _obscureNew = !_obscureNew)),
            _passwordField('Confirm new password', _confirm, _obscureConfirm,
                () => setState(() => _obscureConfirm = !_obscureConfirm)),
            if (_error != null)
              Align(
                  alignment: Alignment.centerLeft,
                  child: Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error))),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: _loading ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Change password')),
        ],
      );
}
