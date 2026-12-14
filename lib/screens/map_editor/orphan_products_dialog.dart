import 'package:flutter/material.dart';

import '../../repositories/store_repository.dart';

Future<void> showOrphanProductsDialog(
  BuildContext context, {
  required StoreRepository repository,
  required void Function(OrphanProduct item) onAddShelf,
}) {
  final List<OrphanProduct> orphans = repository.productsWithoutShelf();

  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Produtos sem prateleira'),
        content: SizedBox(
          width: 420,
          height: 400,
          child: orphans.isEmpty
              ? const Center(child: Text('Nenhum problema encontrado.'))
              : ListView.builder(
                  itemCount: orphans.length,
                  itemBuilder: (context, index) {
                    final OrphanProduct item = orphans[index];
                    final String subtitle = item.expectedShelfId != null
                        ? 'Prateleira esperada: ${item.expectedShelfId}'
                        : 'Sem localização definida';
                    return ListTile(
                      title: Text(item.product.name),
                      subtitle: Text(subtitle),
                      trailing: IconButton(
                        tooltip: 'Adicionar prateleira no mapa',
                        icon: const Icon(Icons.add_box_outlined),
                        onPressed: () => onAddShelf(item),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      );
    },
  );
}
