import 'package:flutter/material.dart';

class MapEditorDrawer extends StatelessWidget {
  final VoidCallback onShowProducts;
  final VoidCallback onShowOrphanProducts;
  final VoidCallback onShowEmptyShelves;

  const MapEditorDrawer({
    super.key,
    required this.onShowProducts,
    required this.onShowOrphanProducts,
    required this.onShowEmptyShelves,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.black87),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Menu',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.shopping_basket),
            title: const Text('Produtos do mercado'),
            onTap: () {
              Navigator.pop(context);
              onShowProducts();
            },
          ),
          ListTile(
            leading: const Icon(Icons.warning_amber),
            title: const Text('Produtos sem prateleira'),
            onTap: () {
              Navigator.pop(context);
              onShowOrphanProducts();
            },
          ),
          ListTile(
            leading: const Icon(Icons.inbox),
            title: const Text('Prateleiras vazias'),
            onTap: () {
              Navigator.pop(context);
              onShowEmptyShelves();
            },
          ),
        ],
      ),
    );
  }
}
