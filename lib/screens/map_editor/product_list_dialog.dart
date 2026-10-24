import 'package:buy_mapy/models/product.dart';
import 'package:buy_mapy/repositories/store_repository.dart';
import 'package:buy_mapy/utils/formatters.dart';
import 'package:flutter/material.dart';

class ProductsListDialog extends StatefulWidget {
  final StoreRepository repository;
  final void Function(ShelfEntry entry) onSelect;

  const ProductsListDialog({
    required this.repository,
    required this.onSelect,
    super.key,
  });

  @override
  State<ProductsListDialog> createState() => _ProductsListDialogState();
}

class _ProductsListDialogState extends State<ProductsListDialog> {
  String _query = '';
  String? _category;
  String? _shelfId;

  @override
  Widget build(BuildContext context) {
    final List<ShelfEntry> all = widget.repository.allLocatedProducts();

    final List<String> categories =
        all.map((e) => e.product.category).whereType<String>().toSet().toList()
          ..sort();

    final List<String> shelves =
        all.map((e) => e.location.shelfId).toSet().toList()..sort();

    final String q = _query.toLowerCase();
    final List<ShelfEntry> filtered = all.where((e) {
      if (_category != null && e.product.category != _category) return false;
      if (_shelfId != null && e.location.shelfId != _shelfId) return false;
      if (q.isEmpty) return true;
      return e.product.name.toLowerCase().contains(q) ||
          (e.product.brand?.toLowerCase().contains(q) ?? false) ||
          (e.product.sku?.toLowerCase().contains(q) ?? false) ||
          e.location.shelfId.toLowerCase().contains(q);
    }).toList();

    return AlertDialog(
      title: const Text('Produtos do mercado'),
      content: SizedBox(
        width: 480,
        height: 480,
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Buscar',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _category,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Todas')),
                      ...categories.map(
                        (c) => DropdownMenuItem(value: c, child: Text(c)),
                      ),
                    ],
                    onChanged: (value) => setState(() => _category = value),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _shelfId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Prateleira',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Todas')),
                      ...shelves.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s)),
                      ),
                    ],
                    onChanged: (value) => setState(() => _shelfId = value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('Nenhum produto encontrado.'))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final ShelfEntry entry = filtered[index];
                        final Product product = entry.product;
                        final List<String> parts = [entry.location.shelfId];
                        if (product.category != null) {
                          parts.add(product.category!);
                        }
                        if (entry.price != null) {
                          parts.add(
                            formatMoney(
                              entry.price!.amount,
                              entry.price!.currency,
                            ),
                          );
                        }
                        return ListTile(
                          title: Text(product.name),
                          subtitle: Text(parts.join(' • ')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => widget.onSelect(entry),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
