import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';

import '../models/address.dart';
import '../models/json_helpers.dart';
import 'order_status_badge.dart';
import 'price_text.dart';

class OrderDetailBody extends StatelessWidget {
  const OrderDetailBody({super.key, required this.order});

  final JsonMap order;

  @override
  Widget build(BuildContext context) {
    final items = asJsonList(order['items']);
    final totals = asJsonMap(order['totals']);
    final billing = Address.fromJson(asJsonMap(order['billing']) ?? {});
    final shipping = Address.fromJson(asJsonMap(order['shipping']) ?? {});

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.orderNumber((order['number'] ?? order['id']).toString()),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            OrderStatusBadge(status: order['status']?.toString()),
          ],
        ),
        if (order['date_created'] != null)
          Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(order['date_created'].toString()),
          ),
        SizedBox(height: 20),
        Text(
          context.l10n.items,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        SizedBox(height: 8),
        ...items.map((line) {
          final product = asJsonMap(line['product']);
          final thumb = product != null
              ? imageUrl(asJsonMap(product['thumbnail']))
              : null;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: thumb != null
                ? Image.network(thumb, width: 48, height: 48, fit: BoxFit.cover)
                : Icon(Icons.shopping_bag_outlined),
            title: Text(line['name']?.toString() ?? context.l10n.item),
            subtitle: Text(context.l10n.quantityValue(line['quantity'].toString())),
            trailing: PriceText(
              price: asJsonMap(line['total'] ?? line['subtotal']),
            ),
          );
        }),
        Divider(height: 32),
        if (totals != null) ...[
          Text(
            context.l10n.totals,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          _totalRow(context.l10n.subtotal, totals['subtotal']),
          _totalRow(context.l10n.shipping, totals['shipping']),
          _totalRow(context.l10n.tax, totals['tax']),
          _totalRow(context.l10n.total, totals['total'], bold: true),
          SizedBox(height: 16),
        ],
        Text(
          context.l10n.billing,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(billing.formattedLines),
        SizedBox(height: 12),
        Text(
          context.l10n.shipping,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(shipping.formattedLines),
      ],
    );
  }

  Widget _totalRow(String label, dynamic price, {bool bold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: bold ? TextStyle(fontWeight: FontWeight.bold) : null,
          ),
          PriceText(price: asJsonMap(price)),
        ],
      ),
    );
  }
}
