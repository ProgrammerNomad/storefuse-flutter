import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'language_provider.dart';

/// Recreate catalog page state when its content language changes. The router,
/// authentication, cart and checkout providers remain alive.
class LocalizedCatalog extends ConsumerWidget {
  const LocalizedCatalog({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyedSubtree(
    key: ValueKey(
      ref.watch(languageProvider.select((value) => value.revision)),
    ),
    child: child,
  );
}
