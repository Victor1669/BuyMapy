import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import '../../models/tile_catalog.dart';
import '../../repositories/store_repository.dart';
import '../../utils/map_saver.dart';

import 'product_list_dialog.dart';
import 'aisle_edit_bar.dart';
import 'app_bar.dart';
import 'drawer.dart';
import 'empty_shelves_dialog.dart';
import 'highlight_legend.dart';
import 'map_canvas.dart';
import 'map_editor_controller.dart';
import 'orphan_products_dialog.dart';
import 'shelf_dialog.dart';
import 'shelf_id_dialog.dart';
import 'tile_palette.dart';

class MapEditorScreen extends StatefulWidget {
  final StoreRepository repository;
  final String? storeId;

  const MapEditorScreen({super.key, required this.repository, this.storeId});

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  late final MapEditorController _ctrl;
  final TransformationController _transform = TransformationController();

  @override
  void initState() {
    super.initState();
    _ctrl = MapEditorController(widget.repository);
    _ctrl.bootstrap(storeId: widget.storeId);
  }

  @override
  void dispose() {
    _transform.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _startAddMissingShelf(OrphanProduct item) async {
    Navigator.of(context).pop();

    if (item.expectedShelfId != null &&
        _ctrl.repository.shelfExists(item.expectedShelfId!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Prateleira ${item.expectedShelfId} já existe no mapa'),
        ),
      );
      return;
    }

    final ShelfCreateResult? result = await showShelfIdDialog(
      context,
      exists: _ctrl.repository.shelfExists,
      sectors: _ctrl.map.sectors,
      initialId: item.expectedShelfId,
    );
    if (result == null || !mounted) return;

    _ctrl.beginShelfPlacement(id: result.id, sectorId: result.sectorId);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Toque no mapa para posicionar a prateleira ${result.id}',
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _openShelf(String shelfId, {String? expandProductId}) {
    showDialog<void>(
      context: context,
      builder: (_) => ShelfDialog(
        shelfId: shelfId,
        repository: _ctrl.repository,
        expandProductId: expandProductId,
      ),
    );
  }

  void _focusShelf(String shelfId) {
    final Shelf? shelf = _ctrl.map.shelves[shelfId];
    if (shelf == null) return;

    final Size viewport = MediaQuery.sizeOf(context);
    final double viewH = viewport.height - 160;
    final double viewW = viewport.width;

    final double targetX = (shelf.x + 0.5) * MapCanvas.tileSize;
    final double targetY = (shelf.y + 0.5) * MapCanvas.tileSize;
    const double scale = 1.5;

    final Matrix4 matrix = Matrix4.identity()
      ..translate(viewW / 2 - targetX * scale, viewH / 2 - targetY * scale)
      ..scale(scale);

    _transform.value = matrix;
  }

  void _goToProduct(ShelfEntry entry) {
    Navigator.of(context).pop();
    _focusShelf(entry.location.shelfId);
    _openShelf(entry.location.shelfId, expandProductId: entry.product.id);
  }

  void _goToShelf(String shelfId) {
    Navigator.of(context).pop();
    _focusShelf(shelfId);
    _openShelf(shelfId);
  }

  Future<void> _showProductsList() async {
    await showDialog<void>(
      context: context,
      builder: (context) => ProductsListDialog(
        repository: _ctrl.repository,
        onSelect: _goToProduct,
      ),
    );
  }

  Future<void> _showOrphanProducts() async {
    await showOrphanProductsDialog(
      context,
      repository: _ctrl.repository,
      onAddShelf: _startAddMissingShelf,
    );
  }

  Future<void> _showEmptyShelves() async {
    await showEmptyShelvesDialog(
      context,
      repository: _ctrl.repository,
      onSelect: _goToShelf,
    );
  }

  Future<void> _saveMap() async {
    if (_ctrl.saving) return;

    try {
      final String path = await _ctrl.saveMap();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Mapa salvo em $path')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    }
  }

  Future<void> _loadMap() async {
    final List<File> files = await listSavedMaps();
    if (!mounted) return;

    if (files.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum mapa salvo em lib/content/')),
      );
      return;
    }

    final File? chosen = await showDialog<File>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Carregar mapa'),
          content: SizedBox(
            width: 360,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: files.length,
              itemBuilder: (context, index) {
                final File file = files[index];
                final String name = file.uri.pathSegments.last;
                return ListTile(
                  title: Text(name, style: const TextStyle(fontSize: 13)),
                  onTap: () => Navigator.pop(context, file),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
          ],
        );
      },
    );

    if (chosen == null || !mounted) return;

    try {
      final StoreMap map = await loadMapFromFile(chosen);
      if (!mounted) return;
      _ctrl.replaceMap(map);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Mapa carregado: ${map.name}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao carregar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        if (_ctrl.loading) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (_ctrl.error != null) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Erro ao carregar: ${_ctrl.error}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _ctrl.bootstrap,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
          );
        }

        final StoreMap map = _ctrl.map;
        final Map<String, Color> aisleColors = _ctrl.colorsFor(
          map.aisles.map((a) => a.id).toList(),
        );
        final Map<String, Color> sectorColors = _ctrl.colorsFor(
          map.sectors.map((s) => s.id).toList(),
          offset: 3,
        );
        final Map<String, String> aisleNames = {
          for (final a in map.aisles) a.id: a.name,
        };
        final Map<String, String> sectorNames = {
          for (final s in map.sectors) s.id: s.name,
        };

        return Scaffold(
          backgroundColor: Colors.black,
          appBar: MapEditorAppBar(
            title: map.name,
            isSaving: _ctrl.saving,
            onLoadMap: _loadMap,
            onSaveMap: _saveMap,
          ),
          drawer: MapEditorDrawer(
            onShowProducts: _showProductsList,
            onShowOrphanProducts: _showOrphanProducts,
            onShowEmptyShelves: _showEmptyShelves,
          ),
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    MapCanvas(
                      ctrl: _ctrl,
                      transform: _transform,
                      onOpenShelf: _openShelf,
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Material(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _LayerChip(
                                label: 'Chão',
                                selected: _ctrl.editLayer == EditLayer.floor,
                                onTap: () =>
                                    _ctrl.setEditLayer(EditLayer.floor),
                              ),
                              const SizedBox(width: 4),
                              _LayerChip(
                                label: 'Objeto',
                                selected: _ctrl.editLayer == EditLayer.object,
                                onTap: () =>
                                    _ctrl.setEditLayer(EditLayer.object),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_ctrl.isPlacingShelf)
                      Positioned(
                        top: 52,
                        left: 8,
                        right: 80,
                        child: Material(
                          color: Colors.amber.shade800,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.touch_app,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Toque no mapa para posicionar '
                                    '${_ctrl.pendingShelfId}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: _ctrl.cancelShelfPlacement,
                                  child: const Text(
                                    'Cancelar',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FilterChip(
                            label: const Text('Corredores'),
                            selected: _ctrl.highlightAisles,
                            onSelected: _ctrl.setHighlightAisles,
                            selectedColor: Colors.blue.shade200,
                            backgroundColor: Colors.grey.shade800,
                            labelStyle: TextStyle(
                              color: _ctrl.highlightAisles
                                  ? Colors.black
                                  : Colors.white,
                            ),
                            checkmarkColor: Colors.black,
                          ),
                          const SizedBox(height: 4),
                          FilterChip(
                            label: const Text('Setores'),
                            selected: _ctrl.highlightSectors,
                            onSelected: _ctrl.setHighlightSectors,
                            selectedColor: Colors.orange.shade200,
                            backgroundColor: Colors.grey.shade800,
                            labelStyle: TextStyle(
                              color: _ctrl.highlightSectors
                                  ? Colors.black
                                  : Colors.white,
                            ),
                            checkmarkColor: Colors.black,
                          ),
                          const SizedBox(height: 4),
                          FilterChip(
                            label: const Text('Editar corredores'),
                            selected: _ctrl.aisleEditMode,
                            onSelected: _ctrl.setAisleEditMode,
                            selectedColor: Colors.teal.shade200,
                            backgroundColor: Colors.grey.shade800,
                            labelStyle: TextStyle(
                              color: _ctrl.aisleEditMode
                                  ? Colors.black
                                  : Colors.white,
                            ),
                            checkmarkColor: Colors.black,
                          ),
                        ],
                      ),
                    ),
                    if (_ctrl.highlightAisles || _ctrl.highlightSectors)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: HighlightLegend(
                          aisleColors: aisleColors,
                          aisleNames: aisleNames,
                          sectorColors: sectorColors,
                          sectorNames: sectorNames,
                          showAisles: _ctrl.highlightAisles,
                          showSectors: _ctrl.highlightSectors,
                        ),
                      ),
                  ],
                ),
              ),
              if (_ctrl.aisleEditMode)
                AisleEditBar(ctrl: _ctrl)
              else
                TilePalette(
                  tiles: _ctrl.paletteTiles,
                  images: _ctrl.images,
                  selectedTileType: _ctrl.selectedTileType,
                  onSelected: _ctrl.selectTileType,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LayerChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LayerChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : Colors.white70,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
