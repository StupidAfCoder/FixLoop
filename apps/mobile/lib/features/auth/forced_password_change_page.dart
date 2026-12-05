import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../design/widgets.dart';
import '../../state/app_controller.dart';

/// Shown instead of the app while the account still has a one-time password
/// from an administrator (bible 14.2, FR-105). There is no other screen and no
/// back action: the server refuses every other endpoint until the person picks
/// their own password, so leaving this screen would only show errors.
class ForcedPasswordChangePage extends StatefulWidget {
  const ForcedPasswordChangePage({required this.controller, super.key});

  final AppController controller;

  @override
  State<ForcedPasswordChangePage> createState() => _ForcedPasswordChangePageState();
}

class _ForcedPasswordChangePageState extends State<ForcedPasswordChangePage> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  bool _submitting = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final currentPassword = _current.text;
    final newPassword = _next.text;
    if (currentPassword.isEmpty || newPassword.isEmpty) {
      setState(() => _error = 'Enter the one-time password and a new password.');
      return;
    }
    if (newPassword != _confirm.text) {
      setState(() => _error = 'The two new passwords do not match.');
      return;
    }
    if (newPassword.length < 12) {
      setState(() => _error = 'Use at least 12 characters.');
      return;
    }
    if (newPassword == currentPassword) {
      setState(() => _error = 'Choose a password different from the one-time one.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // The server revokes every session on success, so this signs out and
      // returns to sign-in with the new password as the only way forward.
      await widget.controller.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = e.details.isNotEmpty
              ? e.details.entries.map((entry) => '${entry.key}: ${entry.value}').join('\n')
              : e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Could not change the password right now. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final user = widget.controller.currentUser;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const MoonGraphic(phase: MoonPhase.almostFull, size: 52, orbit: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('Set a new password', style: text.headlineSmall),
                            Text(
                              user == null ? 'Fix Loop' : user.email,
                              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'This account is using a one-time password from an '
                      'administrator. Choose your own password to continue; the '
                      'one-time password stops working immediately and every '
                      'other session is signed out.',
                      style: text.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) ...<Widget>[
                    StatusBanner(message: _error!),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    key: const ValueKey<String>('forced-current-password'),
                    controller: _current,
                    obscureText: _obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'One-time password',
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show passwords' : 'Hide passwords',
                        icon: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey<String>('forced-new-password'),
                    controller: _next,
                    obscureText: _obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                      helperText: 'At least 12 characters, not your email address',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey<String>('forced-confirm-password'),
                    controller: _confirm,
                    obscureText: _obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(labelText: 'Repeat new password'),
                  ),
                  const SizedBox(height: 18),
                  PrimaryAction(
                    key: const ValueKey<String>('forced-password-submit'),
                    label: 'Save password and sign in again',
                    icon: Icons.lock_reset_rounded,
                    busy: _submitting,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    key: const ValueKey<String>('forced-sign-out'),
                    onPressed: _submitting ? null : () => widget.controller.signOut(),
                    child: const Text('Sign out instead'),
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
