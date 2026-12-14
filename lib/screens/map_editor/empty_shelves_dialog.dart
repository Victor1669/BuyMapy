import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import '../../repositories/store_repository.dart';

Future<void> showEmptyShelvesDialog(
  BuildContext context, {
  required StoreRepository repository,
  required void Function(String shelfId) onSelect,
}) {
  final List<Shelf> empty = repository.emptyShelves();

  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Prateleiras vazias'),
        content: SizedBox(
          width: 360,
          height: 400,
          child: empty.isEmpty
              ? const Center(child: Text('Nenhuma prateleira vazia.'))
              : ListView.builder(
                  itemCount: empty.length,
                  itemBuilder: (context, index) {
                    final Shelf shelf = empty[index];
                    return ListTile(
                      title: Text(shelf.id),
                      subtitle: Text('(${shelf.x}, ${shelf.y})'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => onSelect(shelf.id),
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
