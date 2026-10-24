import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../models/tile_catalog.dart';

Future<Map<int, ui.Image>> loadTileImages(Map<int, TileDef> tiles) async {
  final Map<int, ui.Image> loaded = {};

  for (final MapEntry<int, TileDef> entry in tiles.entries) {
    final String? path = entry.value.assetPath;
    if (path == null) continue;

    try {
      final ByteData data = await rootBundle.load(path);
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      loaded[entry.key] = frame.image;
    } catch (_) {}
  }

  return loaded;
}
