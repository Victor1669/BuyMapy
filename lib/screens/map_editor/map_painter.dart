import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import '../../models/tile_catalog.dart';

class MapPainter extends CustomPainter {
  final StoreMap map;
  final double tileSize;
  final Map<int, TileDef> tiles;
  final Map<int, ui.Image> images;
  final int revision;
  final Set<math.Point<int>> previewCells;
  final bool highlightAisles;
  final bool highlightSectors;
  final Map<String, Color> aisleColors;
  final Map<String, Color> sectorColors;
  final math.Point<int>? moveFrom;
  final math.Point<int>? moveHover;
  final Set<String> selectedShelfIds;

  MapPainter({
    required this.map,
    required this.tileSize,
    required this.tiles,
    required this.images,
    required this.revision,
    this.previewCells = const {},
    this.highlightAisles = false,
    this.highlightSectors = false,
    this.aisleColors = const {},
    this.sectorColors = const {},
    this.moveFrom,
    this.moveHover,
    this.selectedShelfIds = const {},
  });

  void _drawTile(
    Canvas canvas,
    Rect rect,
    int type,
    int rotation, {
    bool flipH = false,
    bool flipV = false,
    required Paint fillPaint,
    required Paint imagePaint,
  }) {
    if (type == 0) return;

    final ui.Image? image = images[type];
    final bool needsTransform = rotation != 0 || flipH || flipV;

    if (!needsTransform) {
      if (image != null) {
        final Rect source = Rect.fromLTWH(
          0,
          0,
          image.width.toDouble(),
          image.height.toDouble(),
        );
        canvas.drawImageRect(image, source, rect, imagePaint);
      } else {
        fillPaint.color = tiles[type]?.color ?? Colors.black;
        canvas.drawRect(rect, fillPaint);
      }
      return;
    }

    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    if (flipH || flipV) {
      canvas.scale(flipH ? -1.0 : 1.0, flipV ? -1.0 : 1.0);
    }
    if (rotation != 0) {
      canvas.rotate(rotation * math.pi / 2);
    }

    final Rect local = Rect.fromCenter(
      center: Offset.zero,
      width: tileSize,
      height: tileSize,
    );

    if (image != null) {
      final Rect source = Rect.fromLTWH(
        0,
        0,
        image.width.toDouble(),
        image.height.toDouble(),
      );
      canvas.drawImageRect(image, source, local, imagePaint);
    } else {
      fillPaint.color = tiles[type]?.color ?? Colors.black;
      canvas.drawRect(local, fillPaint);
    }

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    final Paint imagePaint = Paint()..filterQuality = FilterQuality.none;
    final Paint gridPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final Paint previewPaint = Paint()
      ..color = const Color(0x804FC3F7)
      ..style = PaintingStyle.fill;
    final Paint highlightPaint = Paint()..style = PaintingStyle.fill;

    for (int r = 0; r < map.height; r++) {
      for (int c = 0; c < map.width; c++) {
        final MapCell cell = map.cells[r][c];
        final Rect rect = Rect.fromLTWH(
          c * tileSize,
          r * tileSize,
          tileSize,
          tileSize,
        );

        // Camada 1: chão
        _drawTile(
          canvas,
          rect,
          cell.floorType,
          0,
          fillPaint: fillPaint,
          imagePaint: imagePaint,
        );

        // Camada 2: objeto (rotação + espelhamento)
        _drawTile(
          canvas,
          rect,
          cell.objectType,
          cell.rotation,
          flipH: cell.flipH,
          flipV: cell.flipV,
          fillPaint: fillPaint,
          imagePaint: imagePaint,
        );

        if ((highlightAisles || highlightSectors) && cell.shelfId != null) {
          final Shelf? shelf = map.shelves[cell.shelfId];
          if (shelf != null) {
            final Color? aisleColor = highlightAisles && shelf.aisleId != null
                ? aisleColors[shelf.aisleId]
                : null;
            final Color? sectorColor =
                highlightSectors && shelf.sectorId != null
                ? sectorColors[shelf.sectorId]
                : null;

            if (aisleColor != null && sectorColor != null) {
              highlightPaint.color = aisleColor;
              canvas.drawRect(
                Rect.fromLTWH(rect.left, rect.top, tileSize / 2, tileSize),
                highlightPaint,
              );
              highlightPaint.color = sectorColor;
              canvas.drawRect(
                Rect.fromLTWH(
                  rect.left + tileSize / 2,
                  rect.top,
                  tileSize / 2,
                  tileSize,
                ),
                highlightPaint,
              );
            } else if (aisleColor != null) {
              highlightPaint.color = aisleColor;
              canvas.drawRect(rect, highlightPaint);
            } else if (sectorColor != null) {
              highlightPaint.color = sectorColor;
              canvas.drawRect(rect, highlightPaint);
            }
          }
        }

        if (cell.shelfId != null && selectedShelfIds.contains(cell.shelfId)) {
          final Paint selPaint = Paint()
            ..color = const Color(0xAA2196F3)
            ..style = PaintingStyle.fill;
          canvas.drawRect(rect, selPaint);
          final Paint selBorder = Paint()
            ..color = const Color(0xFF1565C0)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5;
          canvas.drawRect(rect.deflate(1), selBorder);
        }

        if (previewCells.contains(math.Point<int>(c, r))) {
          canvas.drawRect(rect, previewPaint);
        }

        final math.Point<int> point = math.Point<int>(c, r);
        if (moveFrom == point) {
          final Paint dimPaint = Paint()
            ..color = const Color(0x88000000)
            ..style = PaintingStyle.fill;
          canvas.drawRect(rect, dimPaint);
          final Paint borderPaint = Paint()
            ..color = const Color(0xFFFFEB3B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2;
          canvas.drawRect(rect.deflate(1), borderPaint);
        }

        if (moveHover == point && moveFrom != point) {
          final bool occupied = cell.objectType != 0;
          final Paint hoverPaint = Paint()
            ..color = occupied
                ? const Color(0x80FF9800)
                : const Color(0x804CAF50)
            ..style = PaintingStyle.fill;
          canvas.drawRect(rect, hoverPaint);
        }

        canvas.drawRect(rect, gridPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant MapPainter oldDelegate) {
    return revision != oldDelegate.revision ||
        map != oldDelegate.map ||
        tileSize != oldDelegate.tileSize ||
        images != oldDelegate.images ||
        previewCells != oldDelegate.previewCells ||
        highlightAisles != oldDelegate.highlightAisles ||
        highlightSectors != oldDelegate.highlightSectors ||
        aisleColors != oldDelegate.aisleColors ||
        sectorColors != oldDelegate.sectorColors ||
        selectedShelfIds != oldDelegate.selectedShelfIds ||
        moveFrom != oldDelegate.moveFrom ||
        moveHover != oldDelegate.moveHover;
  }
}
