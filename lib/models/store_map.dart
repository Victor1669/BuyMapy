class Aisle {
  final String id;
  final String name;

  const Aisle({required this.id, required this.name});

  factory Aisle.fromJson(Map<String, dynamic> json) {
    return Aisle(id: json['id'] as String, name: json['name'] as String);
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Sector {
  final String id;
  final String name;

  const Sector({required this.id, required this.name});

  factory Sector.fromJson(Map<String, dynamic> json) {
    return Sector(id: json['id'] as String, name: json['name'] as String);
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Shelf {
  final String id;
  final int x;
  final int y;
  final String? aisleId;
  final String? sectorId;

  const Shelf({
    required this.id,
    required this.x,
    required this.y,
    this.aisleId,
    this.sectorId,
  });

  factory Shelf.fromJson(Map<String, dynamic> json) {
    return Shelf(
      id: json['id'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      aisleId: json['aisle_id'] as String?,
      sectorId: json['sector_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'x': x,
    'y': y,
    'aisle_id': aisleId,
    'sector_id': sectorId,
  };
}

class MapCell {
  /// Camada de chão (0 = vazio, 1 = floor, ...).
  int floorType;

  /// Camada de objeto (0 = vazio, 2 = shelf, 3 = checkout, ...).
  int objectType;

  /// Rotação do objeto (0–3).
  int rotation;

  /// Espelhamento horizontal do objeto.
  bool flipH;

  /// Espelhamento vertical do objeto.
  bool flipV;

  String? shelfId;

  MapCell({
    this.floorType = 0,
    this.objectType = 0,
    this.rotation = 0,
    this.flipH = false,
    this.flipV = false,
    this.shelfId,
  });

  bool get isEmpty => floorType == 0 && objectType == 0;
}

class StoreMap {
  final String id;
  final String name;
  final int width;
  final int height;
  final List<Aisle> aisles;
  final List<Sector> sectors;
  final Map<String, Shelf> shelves;
  final List<List<MapCell>> cells;

  StoreMap({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.aisles,
    required this.sectors,
    required this.shelves,
    required this.cells,
  });

  factory StoreMap.fromJson(Map<String, dynamic> json) {
    final int width = json['width'] as int;
    final int height = json['height'] as int;

    final List<List<MapCell>> cells = List.generate(
      height,
      (_) => List.generate(width, (_) => MapCell()),
    );

    bool inside(int x, int y) => x >= 0 && x < width && y >= 0 && y < height;

    for (final dynamic raw in json['tiles'] as List<dynamic>) {
      final Map<String, dynamic> tile = raw as Map<String, dynamic>;
      final int x = tile['x'] as int;
      final int y = tile['y'] as int;
      if (!inside(x, y)) continue;

      final int? floor = tile['floor'] as int?;
      final int? type = tile['type'] as int?;
      final int rotation = (tile['rotation'] as int?) ?? 0;
      final bool flipH = tile['flip_h'] as bool? ?? false;
      final bool flipV = tile['flip_v'] as bool? ?? false;

      int floorType = floor ?? 0;
      int objectType = 0;

      if (type != null) {
        // Legado: type 1 era chão; type >= 2 era objeto.
        // Também aceita floor explícito + type como objeto.
        if (floor != null) {
          objectType = type;
        } else if (type == 1) {
          floorType = 1;
          objectType = 0;
        } else if (type == 0) {
          floorType = 0;
          objectType = 0;
        } else {
          // Objeto sem floor explícito → assume chão embaixo.
          floorType = 1;
          objectType = type;
        }
      }

      cells[y][x] = MapCell(
        floorType: floorType,
        objectType: objectType,
        rotation: rotation,
        flipH: flipH,
        flipV: flipV,
      );
    }

    final Map<String, Shelf> shelves = {};
    for (final dynamic raw in json['shelves'] as List<dynamic>) {
      final Shelf shelf = Shelf.fromJson(raw as Map<String, dynamic>);
      shelves[shelf.id] = shelf;
      if (inside(shelf.x, shelf.y)) {
        cells[shelf.y][shelf.x].shelfId = shelf.id;
      }
    }

    return StoreMap(
      id: json['id'] as String,
      name: json['name'] as String,
      width: width,
      height: height,
      aisles: (json['aisles'] as List<dynamic>)
          .map((e) => Aisle.fromJson(e as Map<String, dynamic>))
          .toList(),
      sectors: (json['sectors'] as List<dynamic>)
          .map((e) => Sector.fromJson(e as Map<String, dynamic>))
          .toList(),
      shelves: shelves,
      cells: cells,
    );
  }

  Map<String, dynamic> toJson() {
    final List<Map<String, dynamic>> tiles = [];
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final MapCell cell = cells[y][x];
        if (cell.isEmpty) continue;

        final Map<String, dynamic> entry = {'x': x, 'y': y};
        if (cell.floorType != 0) {
          entry['floor'] = cell.floorType;
        }
        if (cell.objectType != 0) {
          entry['type'] = cell.objectType;
        }
        if (cell.rotation != 0) {
          entry['rotation'] = cell.rotation;
        }
        if (cell.flipH) {
          entry['flip_h'] = true;
        }
        if (cell.flipV) {
          entry['flip_v'] = true;
        }
        tiles.add(entry);
      }
    }

    return {
      'id': id,
      'name': name,
      'width': width,
      'height': height,
      'aisles': aisles.map((e) => e.toJson()).toList(),
      'sectors': sectors.map((e) => e.toJson()).toList(),
      'tiles': tiles,
      'shelves': shelves.values.map((e) => e.toJson()).toList(),
    };
  }
}
