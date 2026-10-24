class Product {
  final String id;
  final String? sku;
  final String name;
  final String? brand;
  final String? category;
  final String? barcode;

  const Product({
    required this.id,
    required this.name,
    this.sku,
    this.brand,
    this.category,
    this.barcode,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      sku: json['sku'] as String?,
      name: json['name'] as String,
      brand: json['brand'] as String?,
      category: json['category'] as String?,
      barcode: json['barcode'] as String?,
    );
  }
}

class ProductLocation {
  final String id;
  final String productId;
  final String shelfId;
  final int level;
  final int position;

  const ProductLocation({
    required this.id,
    required this.productId,
    required this.shelfId,
    required this.level,
    required this.position,
  });

  factory ProductLocation.fromJson(Map<String, dynamic> json) {
    return ProductLocation(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      shelfId: json['shelf_id'] as String,
      level: (json['level'] as num?)?.toInt() ?? 1,
      position: (json['position'] as num?)?.toInt() ?? 1,
    );
  }
}

class InventoryRecord {
  final String productId;
  final String shelfId;
  final double quantity;
  final String unit;
  final bool available;

  const InventoryRecord({
    required this.productId,
    required this.shelfId,
    required this.quantity,
    required this.unit,
    required this.available,
  });

  factory InventoryRecord.fromJson(Map<String, dynamic> json) {
    return InventoryRecord(
      productId: json['product_id'] as String,
      shelfId: json['shelf_id'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String,
      available: json['available'] as bool,
    );
  }
}

class PriceCondition {
  final String type;
  final double? minQuantity;
  final String? validUntil;

  const PriceCondition({required this.type, this.minQuantity, this.validUntil});

  factory PriceCondition.fromJson(Map<String, dynamic> json) {
    return PriceCondition(
      type: json['type'] as String,
      minQuantity: (json['min_quantity'] as num?)?.toDouble(),
      validUntil: json['valid_until'] as String?,
    );
  }
}

class PriceRecord {
  final String productId;
  final double amount;
  final String currency;
  final String unit;
  final PriceCondition? condition;

  const PriceRecord({
    required this.productId,
    required this.amount,
    required this.currency,
    required this.unit,
    this.condition,
  });

  factory PriceRecord.fromJson(Map<String, dynamic> json) {
    final dynamic rawCondition = json['condition'];
    return PriceRecord(
      productId: json['product_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      unit: json['unit'] as String,
      condition: rawCondition == null
          ? null
          : PriceCondition.fromJson(rawCondition as Map<String, dynamic>),
    );
  }
}

class PriceHistoryEntry {
  final String productId;
  final double amount;
  final String currency;
  final String unit;
  final String changedAt;

  const PriceHistoryEntry({
    required this.productId,
    required this.amount,
    required this.currency,
    required this.unit,
    required this.changedAt,
  });

  factory PriceHistoryEntry.fromJson(Map<String, dynamic> json) {
    return PriceHistoryEntry(
      productId: json['product_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      unit: json['unit'] as String,
      changedAt: json['changed_at'] as String,
    );
  }
}
