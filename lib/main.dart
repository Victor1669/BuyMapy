import 'package:flutter/material.dart';

import 'repositories/store_repository.dart';
import 'screens/store_map/store_map_screen.dart';
import 'services/mock_store_api.dart';

void main() {
  runApp(MapEditorApp(repository: StoreRepository(MockStoreApi())));
}

class MapEditorApp extends StatelessWidget {
  final StoreRepository repository;

  const MapEditorApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BuyMapy',
      home: StoreMapScreen(repository: repository),
    );
  }
}
