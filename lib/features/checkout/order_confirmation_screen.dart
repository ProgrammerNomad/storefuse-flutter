import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/order.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/order_status_badge.dart';
import '../orders/orders_repository.dart';

class OrderConfirmationScreen extends ConsumerStatefulWidget {
  const OrderConfirmationScreen({super.key, required this.orderKey});

  final String orderKey;

  @override
  ConsumerState<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState
    extends ConsumerState<OrderConfirmationScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(ordersRepositoryProvider).byKey(widget.orderKey);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.orderStatus,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: () => setState(() {
                _future = ref
                    .read(ordersRepositoryProvider)
                    .byKey(widget.orderKey);
              }),
            );
          }
          final order = Order.fromJson(snapshot.data!);
          final confirmed = {
            'processing',
            'completed',
            'on-hold',
          }.contains(order.status);
          final failed = {'failed', 'cancelled'}.contains(order.status);
          return Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  confirmed ? Icons.check_circle : Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                  size: 56,
                ),
                Text(
                  confirmed
                      ? context.l10n.orderReceived
                      : failed
                      ? context.l10n.paymentWasNotCompleted
                      : context.l10n.awaitingPaymentConfirmation,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(context.l10n.orderNumber(order.number.toString())),
                OrderStatusBadge(status: order.status ?? ''),
                if (order.totalFormatted != null)
                  Text(context.l10n.formattedTotal(order.totalFormatted ?? "")),
                SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: order.lineItems
                        .map(
                          (line) => ListTile(
                            title: Text(line.name),
                            subtitle: Text(context.l10n.quantityValue(line.quantity.toString())),
                            trailing: Text(line.totalFormatted ?? ''),
                          ),
                        )
                        .toList(),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => context.go('/home'),
                    child: Text(context.l10n.continueShopping),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
