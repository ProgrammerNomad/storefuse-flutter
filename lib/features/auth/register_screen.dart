import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/widgets/error_view.dart';
import 'auth_repository.dart';
import 'auth_session_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _obscure = true;
  bool _loading = false;
  StoreFuseApiException? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .register(
            email: _email.text.trim(),
            password: _password.text,
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
          );
      ref.invalidate(authSessionProvider);
      if (mounted) context.go('/account');
    } on StoreFuseApiException catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.register)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            if (_error != null) ErrorView.fromException(_error!),
            TextFormField(
              controller: _firstName,
              decoration: InputDecoration(labelText: context.l10n.firstName),
            ),
            TextFormField(
              controller: _lastName,
              decoration: InputDecoration(labelText: context.l10n.lastName),
            ),
            TextFormField(
              controller: _email,
              decoration: InputDecoration(labelText: context.l10n.email),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return context.l10n.emailRequired;
                if (!t.contains('@')) return context.l10n.invalidEmail;
                return null;
              },
            ),
            TextFormField(
              controller: _password,
              decoration: InputDecoration(
                labelText: context.l10n.password,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              obscureText: _obscure,
              validator: (v) => (v == null || v.length < 6)
                  ? context.l10n.min6Characters
                  : null,
            ),
            TextFormField(
              controller: _confirm,
              decoration: InputDecoration(
                labelText: context.l10n.confirmPassword,
              ),
              obscureText: _obscure,
              validator: (v) =>
                  v != _password.text ? context.l10n.passwordsMustMatch : null,
            ),
            SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: Text(context.l10n.createAccount),
            ),
          ],
        ),
      ),
    );
  }
}
