import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/paginated_product_catalog.dart';
import '../bootstrap/app_ui_config.dart';
import 'catalog_repository.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key, this.categorySlug});

  final String? categorySlug;

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _listKey = GlobalKey<PaginatedProductCatalogState>();
  String? _orderby;
  String _order = 'desc';
  bool _onSaleOnly = false;
  double? _minPrice;
  double? _maxPrice;

  Future<void> _openFilters() async {
    var orderby = _orderby;
    var order = _order;
    var onSale = _onSaleOnly;
    final minCtrl = TextEditingController(text: _minPrice?.toString() ?? '');
    final maxCtrl = TextEditingController(text: _maxPrice?.toString() ?? '');

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.l10n.sortFilter,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: orderby,
                        decoration: InputDecoration(
                          labelText: context.l10n.sortBy,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(context.l10n.recommended),
                          ),
                          DropdownMenuItem(
                            value: 'date',
                            child: Text(context.l10n.newest),
                          ),
                          DropdownMenuItem(
                            value: 'price',
                            child: Text(context.l10n.price),
                          ),
                          DropdownMenuItem(
                            value: 'popularity',
                            child: Text(context.l10n.popularity),
                          ),
                          DropdownMenuItem(
                            value: 'rating',
                            child: Text(context.l10n.rating),
                          ),
                        ],
                        onChanged: (v) => setModalState(() => orderby = v),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: order,
                        decoration: InputDecoration(
                          labelText: context.l10n.order,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'desc',
                            child: Text(context.l10n.highestNewestFirst),
                          ),
                          DropdownMenuItem(
                            value: 'asc',
                            child: Text(context.l10n.lowestOldestFirst),
                          ),
                        ],
                        onChanged: (v) =>
                            setModalState(() => order = v ?? 'desc'),
                      ),
                      SwitchListTile(
                        value: onSale,
                        onChanged: (v) => setModalState(() => onSale = v),
                        title: Text(context.l10n.onSaleOnly),
                        contentPadding: EdgeInsets.zero,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: minCtrl,
                              decoration: InputDecoration(
                                labelText: context.l10n.minPrice,
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: maxCtrl,
                              decoration: InputDecoration(
                                labelText: context.l10n.maxPrice,
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(context.l10n.apply),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    final minText = minCtrl.text.trim();
    final maxText = maxCtrl.text.trim();
    minCtrl.dispose();
    maxCtrl.dispose();
    if (applied != true) return;

    setState(() {
      _orderby = orderby;
      _order = order;
      _onSaleOnly = onSale;
      _minPrice = double.tryParse(minText);
      _maxPrice = double.tryParse(maxText);
    });
    _listKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final ui = ref.watch(appUiConfigProvider);
    final catalog = ui.catalogForScreen('shop');
    final title =
        ui.screenTitle('shop') ??
        (widget.categorySlug == null
            ? context.l10n.products
            : context.l10n.category);

    return AppScaffold(
      title: title,
      actions: [
        IconButton(
          icon: Icon(Icons.tune),
          onPressed: _openFilters,
          tooltip: context.l10n.filter,
        ),
      ],
      body: PaginatedProductCatalog(
        key: _listKey,
        physics: AlwaysScrollableScrollPhysics(),
        catalogConfig: catalog,
        cardConfig: ui.productCard,
        emptyTitle: context.l10n.noProductsYet,
        emptyMessage: context.l10n.checkBackSoonForNewItems,
        refreshKey: Object.hash(
          _orderby,
          _order,
          _onSaleOnly,
          _minPrice,
          _maxPrice,
          widget.categorySlug,
        ),
        loadPage: (page) => ref
            .read(catalogRepositoryProvider)
            .productsPage(
              page: page,
              category: widget.categorySlug,
              orderby: _orderby,
              order: _order,
              minPrice: _minPrice,
              maxPrice: _maxPrice,
              onSale: _onSaleOnly ? true : null,
            ),
      ),
    );
  }
}
