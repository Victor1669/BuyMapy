import 'package:flutter/material.dart';

import '../../models/store.dart';
import '../../repositories/store_repository.dart';
import '../map_editor/map_editor_screen.dart';

class StoreMapScreen extends StatefulWidget {
  final StoreRepository repository;

  const StoreMapScreen({super.key, required this.repository});

  @override
  State<StoreMapScreen> createState() => _StoreMapScreenState();
}

class _StoreMapScreenState extends State<StoreMapScreen> {
  List<Store> _stores = [];
  bool _loading = true;
  String? _error;
  Store? _selected;

  // Bounding box da região (SP — Paulista / Pinheiros / Vila Madalena)
  static const double _minLat = -23.575;
  static const double _maxLat = -23.545;
  static const double _minLng = -46.705;
  static const double _maxLng = -46.645;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<Store> stores = await widget.repository.fetchStores();
      setState(() {
        _stores = stores;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Offset _toOffset(Store store, Size size) {
    final double x =
        (store.longitude - _minLng) / (_maxLng - _minLng) * size.width;
    final double y =
        (1 - (store.latitude - _minLat) / (_maxLat - _minLat)) * size.height;
    return Offset(x, y);
  }

  void _openStore(Store store) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MapEditorScreen(repository: widget.repository, storeId: store.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escolher mercado'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _buildBody(),
      bottomSheet: _selected == null
          ? null
          : _StoreBottomSheet(
              store: _selected!,
              onOpen: () => _openStore(_selected!),
              onClose: () => setState(() => _selected = null),
            ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Tentar de novo')),
          ],
        ),
      );
    }
    if (_stores.isEmpty) {
      return const Center(child: Text('Nenhum mercado cadastrado.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            // Fundo estilo mapa
            CustomPaint(size: size, painter: _MapBackgroundPainter()),
            // Marcadores
            ..._stores.map((store) {
              final Offset pos = _toOffset(store, size);
              final bool selected = _selected?.id == store.id;
              return Positioned(
                left: pos.dx - 20,
                top: pos.dy - 40,
                child: GestureDetector(
                  onTap: () => setState(() => _selected = store),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: selected ? 44 : 36,
                        color: selected
                            ? Theme.of(context).colorScheme.primary
                            : Colors.red.shade700,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Text(
                          store.name,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _StoreBottomSheet extends StatelessWidget {
  final Store store;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  const _StoreBottomSheet({
    required this.store,
    required this.onOpen,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      store.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: onClose),
                ],
              ),
              if (store.address.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  store.address,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Abrir mapa digital'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint bg = Paint()..color = const Color(0xFFE8F0E8);
    canvas.drawRect(Offset.zero & size, bg);

    final Paint road = Paint()
      ..color = const Color(0xFFD0D5D0)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke;

    final Paint roadThin = Paint()
      ..color = const Color(0xFFDCE0DC)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // Ruas horizontais
    for (int i = 1; i < 6; i++) {
      final double y = size.height * i / 6;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), roadThin);
    }
    // Ruas verticais
    for (int i = 1; i < 5; i++) {
      final double x = size.width * i / 5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), roadThin);
    }

    // Avenidas principais
    canvas.drawLine(
      Offset(0, size.height * 0.45),
      Offset(size.width, size.height * 0.55),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, 0),
      Offset(size.width * 0.4, size.height),
      road,
    );

    // Blocos de quarteirão
    final Paint block = Paint()..color = const Color(0xFFF5F7F5);
    for (int row = 0; row < 5; row++) {
      for (int col = 0; col < 4; col++) {
        final double left = size.width * (col + 0.12) / 5;
        final double top = size.height * (row + 0.15) / 6;
        final double w = size.width * 0.7 / 5;
        final double h = size.height * 0.65 / 6;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, top, w, h),
            const Radius.circular(4),
          ),
          block,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
