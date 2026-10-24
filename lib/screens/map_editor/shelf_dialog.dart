import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../repositories/store_repository.dart';
import '../../utils/formatters.dart';

class ShelfDialog extends StatefulWidget {
  final String shelfId;
  final StoreRepository repository;
  final String? expandProductId;

  const ShelfDialog({
    super.key,
    required this.shelfId,
    required this.repository,
    this.expandProductId,
  });

  @override
  State<ShelfDialog> createState() => _ShelfDialogState();
}

class _ShelfDialogState extends State<ShelfDialog> {
  static const List<String> _units = ['un', 'kg', 'g', 'L', 'ml', 'cx', 'pct'];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  String _unit = 'un';
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _addManual() {
    final String name = _nameController.text.trim();
    final double? quantity = parseNumber(_quantityController.text);
    final double? price = parseNumber(_priceController.text);

    if (name.isEmpty ||
        quantity == null ||
        quantity < 0 ||
        price == null ||
        price < 0) {
      setState(() {
        _error = 'Preencha nome, quantidade e preço com valores válidos.';
      });
      return;
    }

    setState(() {
      widget.repository.addManualEntry(
        shelfId: widget.shelfId,
        name: name,
        quantity: quantity,
        price: price,
        unit: _unit,
      );
      _nameController.clear();
      _quantityController.clear();
      _priceController.clear();
      _error = null;
    });
  }

  Widget _line(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(text),
    );
  }

  String _conditionText(PriceCondition condition) {
    final String label = condition.type == 'promotion'
        ? 'Promoção'
        : condition.type;
    final List<String> parts = [label];

    if (condition.minQuantity != null) {
      parts.add('a partir de ${formatNumber(condition.minQuantity!)}');
    }
    if (condition.validUntil != null) {
      parts.add('até ${formatDate(condition.validUntil!)}');
    }

    return parts.join(' • ');
  }

  Widget _buildEntry(ShelfEntry entry) {
    final InventoryRecord? inventory = entry.inventory;
    final PriceRecord? price = entry.price;
    final Product product = entry.product;

    final List<String> summary = [];
    if (inventory != null) {
      summary.add('${formatNumber(inventory.quantity)} ${inventory.unit}');
    }
    if (price != null) {
      summary.add('${formatMoney(price.amount, price.currency)}/${price.unit}');
    }

    final List<Widget> details = [
      _line(
        'Nível ${entry.location.level} • Posição ${entry.location.position}',
      ),
      if (product.sku != null) _line('SKU: ${product.sku}'),
      if (product.brand != null) _line('Marca: ${product.brand}'),
      if (product.category != null) _line('Categoria: ${product.category}'),
      if (product.barcode != null)
        _line('Código de barras: ${product.barcode}'),
      if (inventory != null)
        _line(inventory.available ? 'Disponível' : 'Indisponível'),
      if (price?.condition != null) _line(_conditionText(price!.condition!)),
      if (entry.history.isNotEmpty) ...[
        const Padding(
          padding: EdgeInsets.only(top: 8, bottom: 2),
          child: Text(
            'Histórico de preços',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        ...entry.history.map(
          (h) => _line(
            '${formatDate(h.changedAt)}  ${formatMoney(h.amount, h.currency)}/${h.unit}',
          ),
        ),
      ],
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: () {
            setState(() {
              widget.repository.removeEntry(entry);
            });
          },
          icon: const Icon(Icons.delete_outline),
          label: const Text('Remover da prateleira'),
        ),
      ),
    ];

    return ExpansionTile(
      key: PageStorageKey<String>('shelf-entry-${product.id}'),
      initiallyExpanded: product.id == widget.expandProductId,
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedAlignment: Alignment.centerLeft,
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(product.name),
      subtitle: Text(summary.join(' • ')),
      children: details,
    );
  }

  Widget _buildManualForm() {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      title: const Text('Adicionar manualmente'),
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Nome'),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Quantidade'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Preço (R\$)'),
              ),
            ),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: _unit,
              items: _units
                  .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _unit = value);
                }
              },
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _addManual,
            icon: const Icon(Icons.add),
            label: const Text('Adicionar'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<ShelfEntry> entries = widget.repository.entriesFor(
      widget.shelfId,
    );

    return AlertDialog(
      title: Text('Prateleira ${widget.shelfId}'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Nenhum produto nesta prateleira.'),
                )
              else
                ...entries.map(_buildEntry),
              const Divider(),
              _buildManualForm(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
