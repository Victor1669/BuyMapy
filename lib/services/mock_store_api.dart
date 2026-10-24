import 'store_api.dart';

class MockStoreApi implements StoreApi {
  Future<T> _respond<T>(T value) {
    return Future<T>.delayed(const Duration(milliseconds: 300), () => value);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchStores() {
    return _respond(<Map<String, dynamic>>[
      {
        'id': 'store_001',
        'name': 'Loja Centro',
        'address': 'Av. Paulista, 1000 — São Paulo, SP',
        'latitude': -23.5614,
        'longitude': -46.6558,
      },
      {
        'id': 'store_002',
        'name': 'Loja Pinheiros',
        'address': 'Rua dos Pinheiros, 500 — São Paulo, SP',
        'latitude': -23.5672,
        'longitude': -46.6930,
      },
      {
        'id': 'store_003',
        'name': 'Loja Vila Madalena',
        'address': 'Rua Harmonia, 200 — São Paulo, SP',
        'latitude': -23.5525,
        'longitude': -46.6911,
      },
    ]);
  }

  @override
  Future<Map<String, dynamic>> fetchStoreMap({String? storeId}) {
    return _respond(_buildStoreMap(storeId: storeId));
  }

  @override
  Future<List<Map<String, dynamic>>> fetchProducts() {
    return _respond(<Map<String, dynamic>>[
      {
        'id': 'p001',
        'sku': 'MER-0001',
        'name': 'Arroz Branco 5kg',
        'brand': 'Marca Azul',
        'category': 'Mercearia',
        'barcode': '7890000000011',
      },
      {
        'id': 'p002',
        'sku': 'MER-0002',
        'name': 'Feijão Carioca 1kg',
        'brand': 'Marca Azul',
        'category': 'Mercearia',
        'barcode': '7890000000028',
      },
      {
        'id': 'p003',
        'sku': 'BEB-0001',
        'name': 'Refrigerante Cola 2L',
        'brand': 'Marca Vermelha',
        'category': 'Bebidas',
        'barcode': '7890000000035',
      },
      {
        'id': 'p004',
        'sku': 'BEB-0002',
        'name': 'Suco de Laranja 1L',
        'brand': 'Marca Verde',
        'category': 'Bebidas',
        'barcode': '7890000000042',
      },
      {
        'id': 'p005',
        'sku': 'LIM-0001',
        'name': 'Detergente Neutro 500ml',
        'brand': 'Marca Clara',
        'category': 'Limpeza',
        'barcode': '7890000000059',
      },
      {
        'id': 'p006',
        'sku': 'HOR-0001',
        'name': 'Banana Prata',
        'brand': null,
        'category': 'Hortifruti',
        'barcode': null,
      },
      {
        'id': 'p007',
        'sku': 'HOR-0002',
        'name': 'Banana',
        'brand': null,
        'category': 'Hortifruti',
        'barcode': null,
      },
    ]);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchProductLocations() {
    return _respond(<Map<String, dynamic>>[
      {
        'id': 'loc-001',
        'product_id': 'p001',
        'shelf_id': 'SH-A1-01',
        'level': 1,
        'position': 1,
      },
      {
        'id': 'loc-002',
        'product_id': 'p002',
        'shelf_id': 'SH-A1-01',
        'level': 2,
        'position': 1,
      },
      {
        'id': 'loc-003',
        'product_id': 'p006',
        'shelf_id': 'SH-A1-02',
        'level': 1,
        'position': 1,
      },
      {
        'id': 'loc-004',
        'product_id': 'p003',
        'shelf_id': 'SH-A2-01',
        'level': 1,
        'position': 1,
      },
      {
        'id': 'loc-005',
        'product_id': 'p004',
        'shelf_id': 'SH-A2-01',
        'level': 2,
        'position': 1,
      },
      {
        'id': 'loc-006',
        'product_id': 'p005',
        'shelf_id': 'SH-A3-01',
        'level': 1,
        'position': 1,
      },
      {
        'id': 'loc-007',
        'product_id': 'p007',
        'shelf_id': 'SH-EA-67',
        'level': 1,
        'position': 1,
      },
    ]);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchInventory() {
    return _respond(<Map<String, dynamic>>[
      {
        'product_id': 'p001',
        'shelf_id': 'SH-A1-01',
        'quantity': 40,
        'unit': 'un',
        'available': true,
      },
      {
        'product_id': 'p002',
        'shelf_id': 'SH-A1-01',
        'quantity': 0,
        'unit': 'un',
        'available': false,
      },
      {
        'product_id': 'p006',
        'shelf_id': 'SH-A1-02',
        'quantity': 18.5,
        'unit': 'kg',
        'available': true,
      },
      {
        'product_id': 'p003',
        'shelf_id': 'SH-A2-01',
        'quantity': 96,
        'unit': 'un',
        'available': true,
      },
      {
        'product_id': 'p004',
        'shelf_id': 'SH-A2-01',
        'quantity': 32,
        'unit': 'un',
        'available': true,
      },
      {
        'product_id': 'p005',
        'shelf_id': 'SH-A3-01',
        'quantity': 60,
        'unit': 'un',
        'available': true,
      },
    ]);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchPrices() {
    return _respond(<Map<String, dynamic>>[
      {
        'product_id': 'p001',
        'amount': 24.9,
        'currency': 'BRL',
        'unit': 'un',
        'condition': null,
      },
      {
        'product_id': 'p002',
        'amount': 8.49,
        'currency': 'BRL',
        'unit': 'un',
        'condition': null,
      },
      {
        'product_id': 'p003',
        'amount': 9.9,
        'currency': 'BRL',
        'unit': 'un',
        'condition': {
          'type': 'promotion',
          'min_quantity': 2,
          'valid_until': '2026-11-30',
        },
      },
      {
        'product_id': 'p004',
        'amount': 6.5,
        'currency': 'BRL',
        'unit': 'un',
        'condition': null,
      },
      {
        'product_id': 'p005',
        'amount': 2.99,
        'currency': 'BRL',
        'unit': 'un',
        'condition': null,
      },
      {
        'product_id': 'p006',
        'amount': 6.99,
        'currency': 'BRL',
        'unit': 'kg',
        'condition': null,
      },
    ]);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchPriceHistory() {
    return _respond(<Map<String, dynamic>>[
      {
        'product_id': 'p001',
        'amount': 21.9,
        'currency': 'BRL',
        'unit': 'un',
        'changed_at': '2026-06-01T08:00:00Z',
      },
      {
        'product_id': 'p001',
        'amount': 23.5,
        'currency': 'BRL',
        'unit': 'un',
        'changed_at': '2026-08-15T08:00:00Z',
      },
      {
        'product_id': 'p001',
        'amount': 24.9,
        'currency': 'BRL',
        'unit': 'un',
        'changed_at': '2026-10-01T08:00:00Z',
      },
      {
        'product_id': 'p003',
        'amount': 10.9,
        'currency': 'BRL',
        'unit': 'un',
        'changed_at': '2026-07-10T08:00:00Z',
      },
      {
        'product_id': 'p003',
        'amount': 9.9,
        'currency': 'BRL',
        'unit': 'un',
        'changed_at': '2026-10-15T08:00:00Z',
      },
      {
        'product_id': 'p006',
        'amount': 5.99,
        'currency': 'BRL',
        'unit': 'kg',
        'changed_at': '2026-08-01T08:00:00Z',
      },
      {
        'product_id': 'p006',
        'amount': 6.99,
        'currency': 'BRL',
        'unit': 'kg',
        'changed_at': '2026-10-05T08:00:00Z',
      },
    ]);
  }
}

Map<String, dynamic> _buildStoreMap({String? storeId}) {
  const Map<int, String> aisleRows = {4: 'A1', 8: 'A2', 12: 'A3'};
  const Map<String, String> sectorByAisle = {
    'A1': 'S1',
    'A2': 'S2',
    'A3': 'S3',
  };
  const List<int> shelfColumns = [4, 7, 10, 13, 16];

  final List<Map<String, dynamic>> shelves = [];
  final Set<String> shelfCoords = {};

  aisleRows.forEach((int y, String aisle) {
    for (int i = 0; i < shelfColumns.length; i++) {
      final int x = shelfColumns[i];
      shelfCoords.add('$x,$y');
      shelves.add({
        'id': 'SH-$aisle-${(i + 1).toString().padLeft(2, '0')}',
        'x': x,
        'y': y,
        'aisle_id': aisle,
        'sector_id': sectorByAisle[aisle],
      });
    }
  });

  final List<Map<String, dynamic>> tiles = [];
  for (int y = 2; y <= 14; y++) {
    for (int x = 2; x <= 20; x++) {
      final Map<String, dynamic> entry = {'x': x, 'y': y, 'floor': 1};
      if (shelfCoords.contains('$x,$y')) {
        entry['type'] = 2;
      }
      tiles.add(entry);
    }
  }

  const Map<String, String> names = {
    'store_001': 'Loja Centro',
    'store_002': 'Loja Pinheiros',
    'store_003': 'Loja Vila Madalena',
  };

  final String id = storeId ?? 'store_001';

  return {
    'id': id,
    'name': names[id] ?? 'Loja',
    'width': 30,
    'height': 30,
    'aisles': [
      {'id': 'A1', 'name': 'Corredor 1'},
      {'id': 'A2', 'name': 'Corredor 2'},
      {'id': 'A3', 'name': 'Corredor 3'},
    ],
    'sectors': [
      {'id': 'S1', 'name': 'Mercearia'},
      {'id': 'S2', 'name': 'Bebidas'},
      {'id': 'S3', 'name': 'Limpeza'},
    ],
    'tiles': tiles,
    'shelves': shelves,
  };
}
