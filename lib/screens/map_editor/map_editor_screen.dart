import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import '../../models/tile_catalog.dart';
import '../../repositories/store_repository.dart';
import '../../utils/map_saver.dart';

import 'product_list_dialog.dart';
import 'app_bar.dart';
import 'drawer.dart';
import 'highlight_legend.dart';
import 'map_editor_controller.dart';
import 'map_painter.dart';
import 'shelf_dialog.dart';
import 'shelf_id_dialog.dart';
import 'tile_palette.dart';
import 'cell_context_menu.dart';

class MapEditorScreen extends StatefulWidget {
  final StoreRepository repository;
  final String? storeId;

  const MapEditorScreen({super.key, required this.repository, this.storeId});

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  static const double tileSize = 32.0;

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

  math.Point<int>? _cellAt(Offset position) {
    final StoreMap map = _ctrl.map;
    final int x = (position.dx / tileSize).floor();
    final int y = (position.dy / tileSize).floor();

    if (x < 0 || x >= map.width || y < 0 || y >= map.height) return null;
    return math.Point<int>(x, y);
  }

  // --- gestos: paint / place / move ---

  Future<void> _handleTap(TapUpDetails details) async {
    if (_ctrl.isPainting || _ctrl.isMoving) return;

    final math.Point<int>? point = _cellAt(details.localPosition);
    if (point == null) return;

    // Modo: posicionar prateleira faltante.
    if (_ctrl.isPlacingShelf) {
      await _placePendingShelf(point);
      return;
    }

    final MapCell cell = _ctrl.map.cells[point.y][point.x];
    final int current = _ctrl.editLayer == EditLayer.floor
        ? cell.floorType
        : cell.objectType;
    if (current == _ctrl.selectedTileType) return;

    final TileDef tile = TileCatalog.tiles[_ctrl.selectedTileType]!;
    String? shelfId;
    String? aisleId;
    String? sectorId;

    if (_ctrl.editLayer == EditLayer.object && tile.isContainer) {
      final ShelfCreateResult? result = await showShelfIdDialog(
        context,
        exists: _ctrl.repository.shelfExists,
        aisles: _ctrl.map.aisles,
        sectors: _ctrl.map.sectors,
      );
      if (result == null || !mounted) return;
      shelfId = result.id;
      aisleId = result.aisleId;
      sectorId = result.sectorId;
    }

    _ctrl.placeTile(
      point.x,
      point.y,
      _ctrl.selectedTileType,
      shelfId: shelfId,
      aisleId: aisleId,
      sectorId: sectorId,
    );
  }

  Future<void> _placePendingShelf(math.Point<int> point) async {
    final MapCell cell = _ctrl.map.cells[point.y][point.x];
    final bool targetIsContainer = TileCatalog.isContainerType(cell.objectType);

    if (targetIsContainer) {
      final bool ok = await _confirmAction(
        'Esta célula já tem uma prateleira. '
        'Ela será substituída e seus itens removidos. Continuar?',
      );
      if (!ok || !mounted) return;
    }

    final String? id = _ctrl.pendingShelfId;
    _ctrl.completeShelfPlacement(point.x, point.y);

    if (!mounted || id == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Prateleira $id adicionada no mapa')),
    );
  }

  Future<void> _startAddMissingShelf(OrphanProduct item) async {
    Navigator.of(context).pop(); // fecha lista de órfãos

    // Já existe no mapa (não deveria, mas evita conflito).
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
      aisles: _ctrl.map.aisles,
      sectors: _ctrl.map.sectors,
      initialId: item.expectedShelfId,
    );
    if (result == null || !mounted) return;

    _ctrl.beginShelfPlacement(
      id: result.id,
      aisleId: result.aisleId,
      sectorId: result.sectorId,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Toque no mapa para posicionar a prateleira ${result.id}',
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _onPaintStart(LongPressStartDetails details) {
    if (_ctrl.selectedIsContainer || _ctrl.isMoving || _ctrl.isPlacingShelf) {
      return;
    }

    final math.Point<int>? point = _cellAt(details.localPosition);
    if (point == null) return;

    _ctrl.beginPaint(point);
  }

  void _onPaintUpdate(LongPressMoveUpdateDetails details) {
    if (!_ctrl.isPainting) return;

    final math.Point<int>? point = _cellAt(details.localPosition);
    if (point == null) return;

    _ctrl.addPaintCell(point);
  }

  Future<void> _onPaintEnd(LongPressEndDetails details) async {
    if (!_ctrl.isPainting) return;
    _ctrl.endPaintSession();

    if (_ctrl.paintPreview.isEmpty) {
      _ctrl.clearPaintPreview();
      return;
    }

    final int count = _ctrl.paintPreview.length;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Aplicar tiles'),
          content: Text(
            count == 1
                ? 'Aplicar 1 tile selecionado?'
                : 'Aplicar $count tiles selecionados?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Aplicar'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (confirmed == true) {
      _ctrl.applyPaintPreview();
    } else {
      _ctrl.clearPaintPreview();
    }
  }

  void _onPaintCancel() {
    _ctrl.cancelPaint();
  }

  void _onMoveDoubleTapDown(TapDownDetails details) {
    if (_ctrl.isPainting || _ctrl.isMoving || _ctrl.isPlacingShelf) return;

    final math.Point<int>? point = _cellAt(details.localPosition);
    if (point == null) return;

    final MapCell cell = _ctrl.map.cells[point.y][point.x];
    if (cell.objectType == TileCatalog.empty) return;

    _ctrl.beginMove(point);
  }

  void _onMovePointerMove(PointerMoveEvent event) {
    if (!_ctrl.isMoving) return;
    _ctrl.updateMoveHover(_cellAt(event.localPosition));
  }

  Future<void> _onMovePointerUp(PointerUpEvent event) async {
    if (!_ctrl.isMoving) return;
    await _finishMove(_cellAt(event.localPosition));
  }

  void _onMovePointerCancel(PointerCancelEvent event) {
    if (!_ctrl.isMoving) return;
    _ctrl.cancelMove();
  }

  Future<bool> _confirmAction(String message) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  Future<void> _finishMove(math.Point<int>? target) async {
    final math.Point<int>? from = _ctrl.moveFrom;
    if (from == null) {
      _ctrl.cancelMove();
      return;
    }

    final MapCell sourceCell = _ctrl.map.cells[from.y][from.x];
    final bool sourceIsContainer = TileCatalog.isContainerType(
      sourceCell.objectType,
    );

    if (target != null && target.x == from.x && target.y == from.y) {
      _ctrl.cancelMove();
      return;
    }

    if (target == null) {
      if (sourceIsContainer) {
        final bool ok = await _confirmAction(
          'Remover esta prateleira? Itens associados a ela serão removidos.',
        );
        if (!ok || !mounted) {
          _ctrl.cancelMove();
          return;
        }
      }
      _ctrl.deleteMoveSource();
      return;
    }

    final MapCell targetCell = _ctrl.map.cells[target.y][target.x];
    final bool targetIsContainer = TileCatalog.isContainerType(
      targetCell.objectType,
    );

    if (targetIsContainer) {
      final bool ok = await _confirmAction(
        'A célula de destino tem uma prateleira. '
        'Ela será substituída e seus itens removidos. Continuar?',
      );
      if (!ok || !mounted) {
        _ctrl.cancelMove();
        return;
      }
    }

    _ctrl.completeMoveTo(target);
  }

  void _handleSecondaryTap(TapUpDetails details) {
    final math.Point<int>? point = _cellAt(details.localPosition);
    if (point == null) return;

    final MapCell cell = _ctrl.map.cells[point.y][point.x];
    if (cell.objectType == TileCatalog.empty) return;

    final String? shelfId = cell.shelfId;

    showCellContextMenu(
      context: context,
      position: details.globalPosition,
      items: [
        CellMenuItem(
          icon: Icons.rotate_right,
          label: 'Rotacionar 90°',
          keepOpen: true,
          onTap: () => _ctrl.rotateCell(cell),
        ),
        CellMenuItem(
          icon: Icons.flip,
          label: cell.flipH ? 'Espelhar H (ligado)' : 'Espelhar horizontal',
          keepOpen: true,
          onTap: () => _ctrl.toggleFlipH(cell),
        ),
        CellMenuItem(
          icon: Icons.swap_vert,
          label: cell.flipV ? 'Espelhar V (ligado)' : 'Espelhar vertical',
          keepOpen: true,
          onTap: () => _ctrl.toggleFlipV(cell),
        ),
        if (shelfId != null)
          CellMenuItem(
            icon: Icons.inventory_2,
            label: 'Produtos da prateleira',
            onTap: () => _openShelf(shelfId),
          ),
      ],
    );
  }

  // --- dialogs / navegação (precisam de context) ---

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

    final double targetX = (shelf.x + 0.5) * tileSize;
    final double targetY = (shelf.y + 0.5) * tileSize;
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
    final List<OrphanProduct> orphans = _ctrl.repository.productsWithoutShelf();

    await showDialog<void>(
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
                          onPressed: () => _startAddMissingShelf(item),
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

  Future<void> _showEmptyShelves() async {
    final List<Shelf> empty = _ctrl.repository.emptyShelves();

    await showDialog<void>(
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
                        onTap: () => _goToShelf(shelf.id),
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
                    InteractiveViewer(
                      transformationController: _transform,
                      minScale: 0.2,
                      maxScale: 4.0,
                      boundaryMargin: const EdgeInsets.all(500),
                      constrained: false,
                      panEnabled: !_ctrl.isMoving,
                      scaleEnabled: !_ctrl.isMoving,
                      child: Listener(
                        onPointerMove: _onMovePointerMove,
                        onPointerUp: _onMovePointerUp,
                        onPointerCancel: _onMovePointerCancel,
                        child: GestureDetector(
                          onTapUp: _handleTap,
                          onSecondaryTapUp: _handleSecondaryTap,
                          onLongPressStart: _onPaintStart,
                          onLongPressMoveUpdate: _onPaintUpdate,
                          onLongPressEnd: _onPaintEnd,
                          onLongPressCancel: _onPaintCancel,
                          onDoubleTapDown: _onMoveDoubleTapDown,
                          child: CustomPaint(
                            size: Size(
                              map.width * tileSize,
                              map.height * tileSize,
                            ),
                            painter: MapPainter(
                              map: map,
                              tileSize: tileSize,
                              tiles: TileCatalog.tiles,
                              images: _ctrl.images,
                              revision: _ctrl.revision,
                              previewCells: _ctrl.paintPreview,
                              highlightAisles: _ctrl.highlightAisles,
                              highlightSectors: _ctrl.highlightSectors,
                              aisleColors: aisleColors,
                              sectorColors: sectorColors,
                              moveFrom: _ctrl.moveFrom,
                              moveHover: _ctrl.moveHover,
                            ),
                          ),
                        ),
                      ),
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
