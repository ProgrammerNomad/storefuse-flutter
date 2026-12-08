import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';

class SaleBadge extends StatelessWidget {
  const SaleBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        context.l10n.sale,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onError,
          fontSize: 11,
        ),
      ),
    );
  }
}
