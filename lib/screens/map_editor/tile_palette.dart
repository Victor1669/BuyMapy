import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/tile_catalog.dart';

class TilePalette extends StatelessWidget {
  final Map<int, TileDef> tiles;
  final Map<int, ui.Image> images;
  final int selectedTileType;
  final ValueChanged<int> onSelected;

  const TilePalette({
    super.key,
    required this.tiles,
    required this.images,
    required this.selectedTileType,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[700],
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: tiles.keys.map((tileType) {
          final bool isSelected = selectedTileType == tileType;
          final TileDef tile = tiles[tileType]!;
          final ui.Image? image = images[tileType];

          return GestureDetector(
            onTap: () => onSelected(tileType),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tile.color,
                border: Border.all(
                  color: isSelected ? Colors.white : Colors.transparent,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: image != null
                    ? RawImage(
                        image: image,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.none,
                      )
                    : null,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
