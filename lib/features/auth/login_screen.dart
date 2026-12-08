import '../../l10n/l10n_context.dart';
import '../../core/models/json_helpers.dart';
import '../bootstrap/bootstrap_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_button.dart';
import 'auth_repository.dart';
import 'auth_session_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _obscure = true;
  var _loading = false;
  StoreFuseApiException? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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
          .login(email: _email.text.trim(), password: _password.text);
      ref.invalidate(authSessionProvider);
      if (mounted) context.pop();
    } on StoreFuseApiException catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.signIn)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            if (_error != null) ErrorView.fromException(_error!),
            TextFormField(
              controller: _email,
              decoration: InputDecoration(labelText: context.l10n.email),
              keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return context.l10n.emailIsRequired;
                if (!t.contains('@')) return context.l10n.enterAValidEmail;
                return null;
              },
            ),
            TextFormField(
              controller: _password,
              decoration: InputDecoration(
                labelText: context.l10n.password,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              obscureText: _obscure,
              validator: (v) => (v == null || v.isEmpty)
                  ? context.l10n.passwordIsRequired
                  : null,
            ),
            SizedBox(height: 16),
            LoadingButton(
              label: context.l10n.signIn,
              loading: _loading,
              onPressed: _submit,
            ),
            TextButton(
              onPressed: () => context.push('/auth/forgot-password'),
              child: Text(context.l10n.forgotPassword2),
            ),
            if (asJsonMap(
                  ref
                      .watch(bootstrapProvider)
                      .valueOrNull
                      ?.statusData?['features'],
                )?['registration'] !=
                false)
              TextButton(
                onPressed: () => context.push('/auth/register'),
                child: Text(context.l10n.createAccount),
              ),
          ],
        ),
      ),
    );
  }
}
