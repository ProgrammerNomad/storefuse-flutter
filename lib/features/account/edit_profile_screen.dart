import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/loading_button.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_session_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  var _loading = false;
  var _loaded = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final account = await ref.read(authRepositoryProvider).account();
      _firstName.text = account['first_name']?.toString() ?? '';
      _lastName.text = account['last_name']?.toString() ?? '';
      _email.text = account['email']?.toString() ?? '';
      if (mounted) setState(() => _loaded = true);
    } catch (e) {
      if (mounted) showStoreError(context, e, onRetry: _load);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).updateAccount({
        'first_name': _firstName.text.trim(),
        'last_name': _lastName.text.trim(),
        'email': _email.text.trim(),
      });
      ref.invalidate(authSessionProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.profileUpdated)));
        Navigator.pop(context);
      }
    } on StoreFuseApiException catch (e) {
      if (mounted) showStoreError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.editProfile,
      body: !_loaded
          ? Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _firstName,
                    decoration: InputDecoration(
                      labelText: context.l10n.firstName,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? context.l10n.required
                        : null,
                  ),
                  TextFormField(
                    controller: _lastName,
                    decoration: InputDecoration(
                      labelText: context.l10n.lastName,
                    ),
                  ),
                  TextFormField(
                    controller: _email,
                    decoration: InputDecoration(labelText: context.l10n.email),
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return context.l10n.required;
                      }
                      if (!v.contains('@')) {
                        return context.l10n.enterAValidEmail;
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 24),
                  LoadingButton(
                    label: context.l10n.save,
                    loading: _loading,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
    );
  }
}
