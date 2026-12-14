import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import '../../models/tile_catalog.dart';

import 'cell_context_menu.dart';
import 'map_editor_controller.dart';
import 'map_painter.dart';
import 'shelf_id_dialog.dart';

class MapCanvas extends StatefulWidget {
  static const double tileSize = 32.0;

  final MapEditorController ctrl;
  final TransformationController transform;
  final void Function(String shelfId) onOpenShelf;

  const MapCanvas({
    super.key,
    required this.ctrl,
    required this.transform,
    required this.onOpenShelf,
  });

  @override
  State<MapCanvas> createState() => _MapCanvasState();
}

class _MapCanvasState extends State<MapCanvas> {
  static const double tileSize = MapCanvas.tileSize;

  MapEditorController get _ctrl => widget.ctrl;

  math.Point<int>? _cellAt(Offset position) {
    final StoreMap map = _ctrl.map;
    final int x = (position.dx / tileSize).floor();
    final int y = (position.dy / tileSize).floor();

    if (x < 0 || x >= map.width || y < 0 || y >= map.height) return null;
    return math.Point<int>(x, y);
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

  Future<void> _handleTap(TapUpDetails details) async {
    if (_ctrl.isPainting || _ctrl.isMoving) return;

    final math.Point<int>? point = _cellAt(details.localPosition);
    if (point == null) return;

    if (_ctrl.isPlacingShelf) {
      await _placePendingShelf(point);
      return;
    }

    final MapCell cell = _ctrl.map.cells[point.y][point.x];

    if (_ctrl.aisleEditMode) {
      final String? shelfId = cell.shelfId;
      if (shelfId != null) {
        _ctrl.toggleShelfSelection(shelfId);
      }
      return;
    }

    final int current = _ctrl.editLayer == EditLayer.floor
        ? cell.floorType
        : cell.objectType;
    if (current == _ctrl.selectedTileType) return;

    final TileDef tile = TileCatalog.tiles[_ctrl.selectedTileType]!;
    String? shelfId;
    String? sectorId;

    if (_ctrl.editLayer == EditLayer.object && tile.isContainer) {
      final ShelfCreateResult? result = await showShelfIdDialog(
        context,
        exists: _ctrl.repository.shelfExists,
        sectors: _ctrl.map.sectors,
      );
      if (result == null || !mounted) return;
      shelfId = result.id;
      sectorId = result.sectorId;
    }

    _ctrl.placeTile(
      point.x,
      point.y,
      _ctrl.selectedTileType,
      shelfId: shelfId,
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

  void _onPaintStart(LongPressStartDetails details) {
    if (_ctrl.selectedIsContainer ||
        _ctrl.isMoving ||
        _ctrl.isPlacingShelf ||
        _ctrl.aisleEditMode) {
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
            onTap: () => widget.onOpenShelf(shelfId),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        final StoreMap map = _ctrl.map;
        final Map<String, Color> aisleColors = _ctrl.colorsFor(
          map.aisles.map((a) => a.id).toList(),
        );
        final Map<String, Color> sectorColors = _ctrl.colorsFor(
          map.sectors.map((s) => s.id).toList(),
          offset: 3,
        );

        return InteractiveViewer(
          transformationController: widget.transform,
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
              onLongPressCancel: _ctrl.cancelPaint,
              onDoubleTapDown: _onMoveDoubleTapDown,
              child: CustomPaint(
                size: Size(map.width * tileSize, map.height * tileSize),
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
                  selectedShelfIds: _ctrl.selectedShelfIds,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
