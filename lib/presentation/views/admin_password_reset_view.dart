import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'admin_auth_dialogs.dart';

class AdminPasswordResetView extends StatefulWidget {
  final String email;
  final String token;

  const AdminPasswordResetView(
      {super.key, required this.email, required this.token});

  @override
  State<AdminPasswordResetView> createState() => _AdminPasswordResetViewState();
}

class _AdminPasswordResetViewState extends State<AdminPasswordResetView> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.email.isEmpty ||
        !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(widget.token)) {
      setState(() =>
          _error = 'This password reset link is invalid. Request a new one.');
      return;
    }
    if (!isValidAdminPassword(_password.text)) {
      setState(() => _error =
          'Password must be 4–8 characters. An 8-character password cannot be all letters or all digits.');
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _error = 'The passwords do not match.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<BhandarRepository>().resetAdminPassword(
            email: widget.email,
            token: widget.token,
            password: _password.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Password reset. Sign in with your new password.'),
        behavior: SnackBarBehavior.floating,
      ));
      context.go('/login');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is ApiException
          ? error.message
          : 'Could not reset the password.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Reset admin password')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Create a new password',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text('Resetting password for ${widget.email}',
                        style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 20),
                    TextField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(
                            labelText: 'New password',
                            border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(
                        controller: _confirm,
                        obscureText: true,
                        decoration: const InputDecoration(
                            labelText: 'Confirm new password',
                            border: OutlineInputBorder()),
                        onSubmitted: (_) => _loading ? null : _submit()),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: colors.error)),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Reset password')),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
