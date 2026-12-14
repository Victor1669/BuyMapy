import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import '../../models/tile_catalog.dart';
import '../../repositories/store_repository.dart';
import '../../utils/map_saver.dart';
import '../../utils/tile_image_loader.dart';

const List<Color> highlightPalette = [
  Color(0xB0E53935),
  Color(0xB043A047),
  Color(0xB01E88E5),
  Color(0xB0FB8C00),
  Color(0xB08E24AA),
  Color(0xB000ACC1),
  Color(0xB0FDD835),
  Color(0xB06D4C41),
  Color(0xB0EC407A),
  Color(0xB03949AB),
];

/// Estado e ações do editor de mapa (sem UI / sem BuildContext).
class MapEditorController extends ChangeNotifier {
  MapEditorController(this.repository);

  final StoreRepository repository;

  bool loading = true;
  bool saving = false;
  String? error;

  EditLayer editLayer = EditLayer.object;
  int selectedTileType = TileCatalog.shelf;
  int revision = 0;
  Map<int, ui.Image> images = {};

  final Set<math.Point<int>> paintPreview = {};
  bool isPainting = false;

  bool highlightAisles = false;
  bool highlightSectors = false;

  /// Modo de edição visual de corredores (selecionar prateleiras).
  bool aisleEditMode = false;
  final Set<String> selectedShelfIds = {};

  bool isMoving = false;
  math.Point<int>? moveFrom;
  math.Point<int>? moveHover;

  /// Modo "posicionar prateleira faltante" (após produtos sem prateleira).
  String? pendingShelfId;
  String? pendingShelfSectorId;

  StoreMap get map => repository.map;

  bool get selectedIsContainer =>
      editLayer == EditLayer.object &&
      (TileCatalog.tiles[selectedTileType]?.isContainer ?? false);

  Map<int, TileDef> get paletteTiles => TileCatalog.tilesForLayer(editLayer);

  bool get isPlacingShelf => pendingShelfId != null;

  /// Cor estável por id (usa o número final: A3 → sempre a mesma cor).
  Color colorForId(String id, {int offset = 0}) {
    final Match? match = RegExp(r'(\d+)$').firstMatch(id);
    final int index = match != null
        ? int.parse(match.group(1)!) - 1
        : id.hashCode;
    return highlightPalette[(index.abs() + offset) % highlightPalette.length];
  }

  Map<String, Color> colorsFor(List<String> ids, {int offset = 0}) {
    return {for (final String id in ids) id: colorForId(id, offset: offset)};
  }

  Future<void> bootstrap({String? storeId}) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final Map<int, ui.Image> loaded = await loadTileImages(TileCatalog.tiles);
      await repository.load(storeId: storeId);
      images = loaded;
      loading = false;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      loading = false;
      notifyListeners();
    }
  }

  void selectTileType(int type) {
    selectedTileType = type;
    notifyListeners();
  }

  void setEditLayer(EditLayer layer) {
    if (editLayer == layer) return;
    editLayer = layer;
    // Escolhe um tile válido da nova camada.
    final Map<int, TileDef> available = paletteTiles;
    if (!available.containsKey(selectedTileType)) {
      selectedTileType = layer == EditLayer.floor
          ? TileCatalog.floor
          : TileCatalog.shelf;
    }
    paintPreview.clear();
    isPainting = false;
    notifyListeners();
  }

  void setHighlightAisles(bool value) {
    highlightAisles = value;
    notifyListeners();
  }

  void setHighlightSectors(bool value) {
    highlightSectors = value;
    notifyListeners();
  }

  void setAisleEditMode(bool value) {
    if (aisleEditMode == value) return;
    aisleEditMode = value;
    selectedShelfIds.clear();
    if (value) {
      highlightAisles = true;
      // Evita conflito com outros modos.
      isPainting = false;
      paintPreview.clear();
      isMoving = false;
      moveFrom = null;
      moveHover = null;
      pendingShelfId = null;
      pendingShelfSectorId = null;
    }
    notifyListeners();
  }

  void toggleShelfSelection(String shelfId) {
    if (selectedShelfIds.contains(shelfId)) {
      selectedShelfIds.remove(shelfId);
    } else {
      selectedShelfIds.add(shelfId);
    }
    notifyListeners();
  }

  void clearShelfSelection() {
    if (selectedShelfIds.isEmpty) return;
    selectedShelfIds.clear();
    notifyListeners();
  }

  /// Atribui as prateleiras selecionadas ao primeiro corredor livre.
  String? assignSelectedToFirstFreeAisle() {
    if (selectedShelfIds.isEmpty) return null;
    final String aisleId = repository.assignShelvesToFirstFreeAisle(
      selectedShelfIds,
    );
    selectedShelfIds.clear();
    revision++;
    notifyListeners();
    return aisleId;
  }

  /// Atribui as prateleiras selecionadas a um corredor existente.
  void assignSelectedToAisle(String aisleId) {
    if (selectedShelfIds.isEmpty) return;
    repository.assignShelvesToAisle(selectedShelfIds, aisleId);
    selectedShelfIds.clear();
    revision++;
    notifyListeners();
  }

  /// Remove as prateleiras selecionadas de qualquer corredor.
  void removeSelectedFromAisle() {
    if (selectedShelfIds.isEmpty) return;
    repository.assignShelvesToAisle(selectedShelfIds, null);
    selectedShelfIds.clear();
    revision++;
    notifyListeners();
  }

  void placeTile(
    int x,
    int y,
    int tileType, {
    String? shelfId,
    String? aisleId,
    String? sectorId,
  }) {
    if (editLayer == EditLayer.floor) {
      repository.applyFloor(x, y, tileType);
    } else {
      repository.applyObject(
        x,
        y,
        tileType,
        shelfId,
        aisleId: aisleId,
        sectorId: sectorId,
      );
    }
    revision++;
    notifyListeners();
  }

  void rotateCell(MapCell cell) {
    if (cell.objectType == 0) return;
    cell.rotation = (cell.rotation + 1) % 4;
    revision++;
    notifyListeners();
  }

  void toggleFlipH(MapCell cell) {
    if (cell.objectType == 0) return;
    cell.flipH = !cell.flipH;
    revision++;
    notifyListeners();
  }

  void toggleFlipV(MapCell cell) {
    if (cell.objectType == 0) return;
    cell.flipV = !cell.flipV;
    revision++;
    notifyListeners();
  }

  // --- paint (múltiplos tiles) ---

  void beginPaint(math.Point<int> point) {
    isPainting = true;
    paintPreview.clear();
    addPaintCell(point);
  }

  void addPaintCell(math.Point<int> point) {
    final MapCell cell = map.cells[point.y][point.x];
    final int current = editLayer == EditLayer.floor
        ? cell.floorType
        : cell.objectType;
    if (current == selectedTileType) return;
    if (paintPreview.add(point)) {
      notifyListeners();
    }
  }

  void cancelPaint() {
    if (!isPainting && paintPreview.isEmpty) return;
    isPainting = false;
    paintPreview.clear();
    notifyListeners();
  }

  void endPaintSession() {
    isPainting = false;
  }

  void applyPaintPreview() {
    for (final math.Point<int> point in paintPreview) {
      if (editLayer == EditLayer.floor) {
        repository.applyFloor(point.x, point.y, selectedTileType);
      } else {
        repository.applyObject(point.x, point.y, selectedTileType, null);
      }
    }
    paintPreview.clear();
    revision++;
    notifyListeners();
  }

  void clearPaintPreview() {
    paintPreview.clear();
    notifyListeners();
  }

  // --- move tile (sempre a camada de objeto) ---

  void beginMove(math.Point<int> point) {
    isMoving = true;
    moveFrom = point;
    moveHover = point;
    notifyListeners();
  }

  void updateMoveHover(math.Point<int>? point) {
    if (point == moveHover) return;
    moveHover = point;
    notifyListeners();
  }

  void cancelMove() {
    isMoving = false;
    moveFrom = null;
    moveHover = null;
    notifyListeners();
  }

  void deleteMoveSource() {
    final math.Point<int>? from = moveFrom;
    if (from == null) return;
    repository.applyObject(from.x, from.y, TileCatalog.empty, null);
    isMoving = false;
    moveFrom = null;
    moveHover = null;
    revision++;
    notifyListeners();
  }

  void completeMoveTo(math.Point<int> target) {
    final math.Point<int>? from = moveFrom;
    if (from == null) return;
    repository.moveTile(from.x, from.y, target.x, target.y);
    isMoving = false;
    moveFrom = null;
    moveHover = null;
    revision++;
    notifyListeners();
  }

  // --- persistência ---

  Future<String> saveMap() async {
    saving = true;
    notifyListeners();
    try {
      return await saveMapToContent(map);
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  void replaceMap(StoreMap newMap) {
    repository.setMap(newMap);
    revision++;
    notifyListeners();
  }

  // --- posicionar prateleira faltante ---

  void beginShelfPlacement({required String id, String? sectorId}) {
    pendingShelfId = id;
    pendingShelfSectorId = sectorId;
    // Evita conflito com outros modos.
    isPainting = false;
    paintPreview.clear();
    isMoving = false;
    moveFrom = null;
    moveHover = null;
    aisleEditMode = false;
    selectedShelfIds.clear();
    notifyListeners();
  }

  void cancelShelfPlacement() {
    if (pendingShelfId == null) return;
    pendingShelfId = null;
    pendingShelfSectorId = null;
    notifyListeners();
  }

  void completeShelfPlacement(int x, int y) {
    final String? id = pendingShelfId;
    if (id == null) return;

    repository.applyObject(
      x,
      y,
      TileCatalog.shelf,
      id,
      sectorId: pendingShelfSectorId,
    );

    pendingShelfId = null;
    pendingShelfSectorId = null;
    revision++;
    notifyListeners();
  }
}
