import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/providers.dart';
import '../../core/widgets/confirm_dialog.dart';

class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final client = await ref.read(apiClientProvider.future);
      final result = await client.accountDeletionStatus();
      final status = result.data['status']?.toString() ?? 'none';
      if (mounted && status != 'none') {
        setState(
          () => _message =
              'Deletion request: ${status.replaceAll('request-', '').replaceAll('-', ' ')}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _message = 'Unable to load request status. $e');
      }
    }
  }

  Future<void> _request() async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.l10n.requestAccountDeletion2,
      message:
          'The store administrator will remove your customer account and process your personal data request. Required order records may be retained under the store privacy policy.',
      confirmLabel: context.l10n.requestDeletion,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final client = await ref.read(apiClientProvider.future);
      final result = await client.requestAccountDeletion();
      if (mounted) {
        setState(
          () => _message =
              result.data['message']?.toString() ??
              context.l10n.requestReceived,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _message = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.privacyAndAccountDeletion)),
    body: ListView(
      padding: EdgeInsets.all(24),
      children: [
        Text(
          context
              .l10n
              .youCanRequestDeletionFromHereTheStoreProcessesRequestsThroughItsPrivacyToolsDeletingTheAppAloneDoesNotDeleteYourAccount,
        ),
        SizedBox(height: 24),
        if (_message != null) Text(_message!),
        FilledButton(
          onPressed: _busy ? null : _request,
          child: Text(
            _busy ? 'Sending request…' : context.l10n.requestAccountDeletion,
          ),
        ),
      ],
    ),
  );
}
