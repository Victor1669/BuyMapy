import 'dart:convert';
import 'dart:io';

import '../models/store_map.dart';

/// Salva o mapa em `lib/content/` com data/hora no nome do arquivo.
///
/// Retorna o caminho do arquivo criado.
/// Funciona melhor ao rodar o app a partir da raiz do projeto (ex.: desktop).
Future<String> saveMapToContent(StoreMap map) async {
  final Directory dir = Directory('lib/content');
  await dir.create(recursive: true);

  final String stamp = DateTime.now()
      .toIso8601String()
      .replaceAll(':', '-')
      .replaceAll('.', '-');

  final String fileName = 'map_${map.id}_$stamp.json';
  final File file = File('${dir.path}/$fileName');

  final String json = const JsonEncoder.withIndent('  ').convert(map.toJson());
  await file.writeAsString(json);

  return file.path;
}

/// Lista os arquivos `.json` em `lib/content/`, ordenados do mais recente.
Future<List<File>> listSavedMaps() async {
  final Directory dir = Directory('lib/content');
  if (!await dir.exists()) return [];

  final List<File> files = dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList();

  files.sort((a, b) => b.path.compareTo(a.path));
  return files;
}

/// Carrega um mapa a partir de um arquivo JSON.
Future<StoreMap> loadMapFromFile(File file) async {
  final String content = await file.readAsString();
  final Map<String, dynamic> json = jsonDecode(content) as Map<String, dynamic>;
  return StoreMap.fromJson(json);
}
