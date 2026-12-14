import '../models/product.dart';
import '../models/store.dart';
import '../models/store_map.dart';
import '../services/store_api.dart';

class ShelfEntry {
  final ProductLocation location;
  final Product product;
  final InventoryRecord? inventory;
  final PriceRecord? price;
  final List<PriceHistoryEntry> history;

  const ShelfEntry({
    required this.location,
    required this.product,
    required this.inventory,
    required this.price,
    required this.history,
  });
}

T? _firstOrNull<T>(Iterable<T> items) {
  final Iterator<T> iterator = items.iterator;
  return iterator.moveNext() ? iterator.current : null;
}

List<Map<String, dynamic>> _asList(dynamic value) {
  return (value as List).cast<Map<String, dynamic>>();
}

class StoreRepository {
  final StoreApi api;

  StoreRepository(this.api);

  StoreMap? _map;
  final Map<String, Product> _products = {};
  final List<ProductLocation> _locations = [];
  final List<InventoryRecord> _inventory = [];
  final List<PriceRecord> _prices = [];
  final List<PriceHistoryEntry> _history = [];
  int _sequence = 0;

  StoreMap get map => _map!;

  Future<List<Store>> fetchStores() async {
    final List<Map<String, dynamic>> raw = await api.fetchStores();
    return raw.map(Store.fromJson).toList();
  }

  Future<void> load({String? storeId}) async {
    final List<dynamic> results = await Future.wait<dynamic>([
      api.fetchStoreMap(storeId: storeId),
      api.fetchProducts(),
      api.fetchProductLocations(),
      api.fetchInventory(),
      api.fetchPrices(),
      api.fetchPriceHistory(),
    ]);

    _map = StoreMap.fromJson(results[0] as Map<String, dynamic>);

    _products
      ..clear()
      ..addEntries(
        _asList(results[1]).map((json) {
          final Product product = Product.fromJson(json);
          return MapEntry(product.id, product);
        }),
      );

    _locations
      ..clear()
      ..addAll(_asList(results[2]).map(ProductLocation.fromJson));

    _inventory
      ..clear()
      ..addAll(_asList(results[3]).map(InventoryRecord.fromJson));

    _prices
      ..clear()
      ..addAll(_asList(results[4]).map(PriceRecord.fromJson));

    _history
      ..clear()
      ..addAll(_asList(results[5]).map(PriceHistoryEntry.fromJson));
  }

  bool shelfExists(String shelfId) => map.shelves.containsKey(shelfId);

  List<ShelfEntry> entriesFor(String shelfId) {
    final List<ShelfEntry> entries = [];

    for (final ProductLocation location in _locations) {
      if (location.shelfId != shelfId) continue;

      final Product? product = _products[location.productId];
      if (product == null) continue;

      final InventoryRecord? inventory = _firstOrNull(
        _inventory.where(
          (i) => i.productId == product.id && i.shelfId == shelfId,
        ),
      );

      final PriceRecord? price = _firstOrNull(
        _prices.where((p) => p.productId == product.id),
      );

      final List<PriceHistoryEntry> history =
          _history.where((h) => h.productId == product.id).toList()
            ..sort((a, b) => b.changedAt.compareTo(a.changedAt));

      entries.add(
        ShelfEntry(
          location: location,
          product: product,
          inventory: inventory,
          price: price,
          history: history,
        ),
      );
    }

    return entries;
  }

  /// Aplica tile na camada de chão (não mexe no objeto / prateleira).
  void applyFloor(int x, int y, int floorType) {
    map.cells[y][x].floorType = floorType;
  }

  /// Aplica tile na camada de objeto. Pode criar/remover prateleira.
  void applyObject(
    int x,
    int y,
    int objectType,
    String? shelfId, {
    String? aisleId,
    String? sectorId,
  }) {
    final MapCell cell = map.cells[y][x];

    final String? previousShelf = cell.shelfId;
    if (previousShelf != null) {
      map.shelves.remove(previousShelf);
      _removeShelfData(previousShelf);
    }

    cell.objectType = objectType;
    cell.rotation = 0;
    cell.flipH = false;
    cell.flipV = false;
    cell.shelfId = shelfId;

    // Garante chão sob objetos, se ainda não houver.
    if (objectType != 0 && cell.floorType == 0) {
      cell.floorType = 1;
    }

    if (shelfId != null) {
      map.shelves[shelfId] = Shelf(
        id: shelfId,
        x: x,
        y: y,
        aisleId: aisleId,
        sectorId: sectorId,
      );
    }
  }

  /// Move o objeto (e prateleira) de (fromX, fromY) para (toX, toY).
  /// O chão da origem permanece; o chão do destino não é alterado
  /// (exceto se destino não tiver chão e o objeto exigir).
  void moveTile(int fromX, int fromY, int toX, int toY) {
    if (fromX == toX && fromY == toY) return;

    final MapCell from = map.cells[fromY][fromX];
    final MapCell to = map.cells[toY][toX];

    final int objectType = from.objectType;
    final int rotation = from.rotation;
    final bool flipH = from.flipH;
    final bool flipV = from.flipV;
    final String? shelfId = from.shelfId;
    final Shelf? shelf = shelfId != null ? map.shelves[shelfId] : null;

    final String? targetShelf = to.shelfId;
    if (targetShelf != null) {
      map.shelves.remove(targetShelf);
      _removeShelfData(targetShelf);
    }

    to.objectType = objectType;
    to.rotation = rotation;
    to.flipH = flipH;
    to.flipV = flipV;
    to.shelfId = shelfId;
    if (objectType != 0 && to.floorType == 0) {
      to.floorType = 1;
    }

    if (shelf != null && shelfId != null) {
      map.shelves[shelfId] = Shelf(
        id: shelf.id,
        x: toX,
        y: toY,
        aisleId: shelf.aisleId,
        sectorId: shelf.sectorId,
      );
    }

    from.objectType = 0;
    from.rotation = 0;
    from.flipH = false;
    from.flipV = false;
    from.shelfId = null;
  }

  void addManualEntry({
    required String shelfId,
    required String name,
    required double quantity,
    required double price,
    required String unit,
  }) {
    _sequence++;
    final String productId = 'manual-$_sequence';

    _products[productId] = Product(id: productId, name: name);

    _locations.add(
      ProductLocation(
        id: 'loc-manual-$_sequence',
        productId: productId,
        shelfId: shelfId,
        level: 1,
        position: 1,
      ),
    );

    _inventory.add(
      InventoryRecord(
        productId: productId,
        shelfId: shelfId,
        quantity: quantity,
        unit: unit,
        available: quantity > 0,
      ),
    );

    _prices.add(
      PriceRecord(
        productId: productId,
        amount: price,
        currency: 'BRL',
        unit: unit,
      ),
    );

    _history.add(
      PriceHistoryEntry(
        productId: productId,
        amount: price,
        currency: 'BRL',
        unit: unit,
        changedAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  void removeEntry(ShelfEntry entry) {
    _locations.removeWhere((l) => l.id == entry.location.id);
    _inventory.removeWhere(
      (i) =>
          i.productId == entry.product.id &&
          i.shelfId == entry.location.shelfId,
    );
  }

  void _removeShelfData(String shelfId) {
    _locations.removeWhere((l) => l.shelfId == shelfId);
    _inventory.removeWhere((i) => i.shelfId == shelfId);
  }

  /// Índices de corredor que têm ao menos uma prateleira.
  Set<int> _occupiedAisleNumbers() {
    final Set<int> used = {};
    for (final Shelf shelf in map.shelves.values) {
      final int? n = _aisleNumber(shelf.aisleId);
      if (n != null) used.add(n);
    }
    return used;
  }

  /// Extrai o número de um id no formato A1, A2, ...
  int? _aisleNumber(String? aisleId) {
    if (aisleId == null || aisleId.isEmpty) return null;
    final Match? match = RegExp(r'^A(\d+)$').firstMatch(aisleId);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  String _aisleIdFor(int number) => 'A$number';

  String _aisleNameFor(int number) => 'Corredor $number';

  /// Garante que o corredor exista na lista do mapa.
  void _ensureAisle(String aisleId) {
    if (map.aisles.any((a) => a.id == aisleId)) return;
    final int? n = _aisleNumber(aisleId);
    map.aisles.add(
      Aisle(id: aisleId, name: n != null ? _aisleNameFor(n) : aisleId),
    );
    map.aisles.sort((a, b) {
      final int? na = _aisleNumber(a.id);
      final int? nb = _aisleNumber(b.id);
      if (na != null && nb != null) return na.compareTo(nb);
      return a.id.compareTo(b.id);
    });
  }

  /// Remove corredores sem prateleiras atreladas.
  void _pruneEmptyAisles() {
    final Set<String> used = {};
    for (final Shelf shelf in map.shelves.values) {
      if (shelf.aisleId != null) used.add(shelf.aisleId!);
    }
    map.aisles.removeWhere((a) => !used.contains(a.id));
  }

  /// Primeiro índice livre (1, 2, 3…): prioriza buracos (ex.: 3 ocupado → 1).
  String firstFreeAisleId() {
    final Set<int> occupied = _occupiedAisleNumbers();
    int n = 1;
    while (occupied.contains(n)) {
      n++;
    }
    return _aisleIdFor(n);
  }

  /// Atribui as prateleiras ao primeiro corredor livre (cria se precisar).
  String assignShelvesToFirstFreeAisle(Iterable<String> shelfIds) {
    final String aisleId = firstFreeAisleId();
    assignShelvesToAisle(shelfIds, aisleId);
    return aisleId;
  }

  /// Atribui (ou remove, se [aisleId] for null) as prateleiras a um corredor.
  void assignShelvesToAisle(Iterable<String> shelfIds, String? aisleId) {
    if (aisleId != null) {
      _ensureAisle(aisleId);
    }

    for (final String id in shelfIds) {
      final Shelf? shelf = map.shelves[id];
      if (shelf == null) continue;
      map.shelves[id] = Shelf(
        id: shelf.id,
        x: shelf.x,
        y: shelf.y,
        aisleId: aisleId,
        sectorId: shelf.sectorId,
      );
    }

    _pruneEmptyAisles();
  }

  /// Serializa o mapa atual (tiles, rotação, prateleiras, corredores, setores).
  Map<String, dynamic> exportMap() => map.toJson();

  /// Substitui o mapa atual (ex.: ao carregar um arquivo salvo).
  void setMap(StoreMap map) {
    _map = map;
  }

  /// Todos os produtos com localização em prateleira existente no mapa.
  List<ShelfEntry> allLocatedProducts() {
    final List<ShelfEntry> entries = [];
    for (final ProductLocation location in _locations) {
      if (!map.shelves.containsKey(location.shelfId)) continue;
      final Product? product = _products[location.productId];
      if (product == null) continue;
      entries.add(_entryFor(location, product));
    }
    entries.sort((a, b) => a.product.name.compareTo(b.product.name));
    return entries;
  }

  /// Produtos com localização apontando para prateleira que não existe no mapa,
  /// ou produtos sem nenhuma localização.
  List<OrphanProduct> productsWithoutShelf() {
    final List<OrphanProduct> result = [];
    final Set<String> locatedIds = {};

    for (final ProductLocation location in _locations) {
      locatedIds.add(location.productId);
      if (map.shelves.containsKey(location.shelfId)) continue;
      final Product? product = _products[location.productId];
      if (product == null) continue;
      result.add(
        OrphanProduct(product: product, expectedShelfId: location.shelfId),
      );
    }

    for (final Product product in _products.values) {
      if (locatedIds.contains(product.id)) continue;
      result.add(OrphanProduct(product: product, expectedShelfId: null));
    }

    result.sort((a, b) => a.product.name.compareTo(b.product.name));
    return result;
  }

  /// Prateleiras do mapa sem nenhum produto.
  List<Shelf> emptyShelves() {
    final Set<String> occupied = _locations.map((l) => l.shelfId).toSet();
    final List<Shelf> empty = map.shelves.values
        .where((s) => !occupied.contains(s.id))
        .toList();
    empty.sort((a, b) => a.id.compareTo(b.id));
    return empty;
  }

  ShelfEntry _entryFor(ProductLocation location, Product product) {
    final String shelfId = location.shelfId;
    final InventoryRecord? inventory = _firstOrNull(
      _inventory.where(
        (i) => i.productId == product.id && i.shelfId == shelfId,
      ),
    );
    final PriceRecord? price = _firstOrNull(
      _prices.where((p) => p.productId == product.id),
    );
    final List<PriceHistoryEntry> history =
        _history.where((h) => h.productId == product.id).toList()
          ..sort((a, b) => b.changedAt.compareTo(a.changedAt));

    return ShelfEntry(
      location: location,
      product: product,
      inventory: inventory,
      price: price,
      history: history,
    );
  }
}

class OrphanProduct {
  final Product product;
  final String? expectedShelfId;

  const OrphanProduct({required this.product, this.expectedShelfId});
}
