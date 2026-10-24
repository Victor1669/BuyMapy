import 'package:flutter/material.dart';

enum EditLayer { floor, object }

class TileDef {
  final Color color;
  final String? assetPath;
  final bool isContainer;

  /// true = pertence à camada de chão; false = camada de objeto.
  final bool isFloor;

  const TileDef({
    required this.color,
    this.assetPath,
    this.isContainer = false,
    this.isFloor = false,
  });
}

class TileCatalog {
  static const int empty = 0;
  static const int floor = 1;
  static const int shelf = 2;
  static const int checkout = 3;
  static const int wall = 4;

  static final Map<int, TileDef> tiles = {
    empty: TileDef(color: Colors.grey.shade900),
    floor: const TileDef(
      color: Colors.grey,
      assetPath: 'assets/tiles/def-tile.png',
      isFloor: true,
    ),
    shelf: const TileDef(
      color: Colors.grey,
      assetPath: 'assets/tiles/shelf.png',
      isContainer: true,
    ),
    checkout: const TileDef(
      color: Colors.cyan,
      assetPath: 'assets/tiles/checkout.png',
    ),
    wall: const TileDef(
      color: Colors.green,
      assetPath: 'assets/tiles/wall.png',
    ),
  };

  /// Tiles da palette para a camada de chão (empty + isFloor).
  static Map<int, TileDef> tilesForLayer(EditLayer layer) {
    if (layer == EditLayer.floor) {
      return Map.fromEntries(
        tiles.entries.where((e) => e.key == empty || e.value.isFloor),
      );
    }
    return Map.fromEntries(
      tiles.entries.where((e) => e.key == empty || !e.value.isFloor),
    );
  }

  static bool isFloorType(int type) => tiles[type]?.isFloor ?? false;

  static bool isContainerType(int type) => tiles[type]?.isContainer ?? false;
}
