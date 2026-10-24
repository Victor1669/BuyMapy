abstract class StoreApi {
  Future<List<Map<String, dynamic>>> fetchStores();
  Future<Map<String, dynamic>> fetchStoreMap({String? storeId});
  Future<List<Map<String, dynamic>>> fetchProducts();
  Future<List<Map<String, dynamic>>> fetchProductLocations();
  Future<List<Map<String, dynamic>>> fetchInventory();
  Future<List<Map<String, dynamic>>> fetchPrices();
  Future<List<Map<String, dynamic>>> fetchPriceHistory();
}
