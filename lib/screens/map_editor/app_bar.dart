import 'package:flutter/material.dart';

class MapEditorAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isSaving;
  final VoidCallback onLoadMap;
  final VoidCallback onSaveMap;

  const MapEditorAppBar({
    super.key,
    required this.title,
    required this.isSaving,
    required this.onLoadMap,
    required this.onSaveMap,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      backgroundColor: Colors.grey[700],
      actions: [
        IconButton(
          tooltip: 'Carregar mapa',
          onPressed: onLoadMap,
          icon: const Icon(Icons.folder_open, color: Colors.black),
        ),
        IconButton(
          tooltip: 'Salvar mapa',
          onPressed: isSaving ? null : onSaveMap,
          icon: isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save, color: Colors.black),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
