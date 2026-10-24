import 'package:flutter/material.dart';

import '../../models/store_map.dart';

class ShelfCreateResult {
  final String id;
  final String? aisleId;
  final String? sectorId;

  const ShelfCreateResult({required this.id, this.aisleId, this.sectorId});
}

Future<ShelfCreateResult?> showShelfIdDialog(
  BuildContext context, {
  required bool Function(String id) exists,
  required List<Aisle> aisles,
  required List<Sector> sectors,
  String? initialId,
}) {
  return showDialog<ShelfCreateResult>(
    context: context,
    builder: (_) => _ShelfIdDialog(
      exists: exists,
      aisles: aisles,
      sectors: sectors,
      initialId: initialId,
    ),
  );
}

class _ShelfIdDialog extends StatefulWidget {
  final bool Function(String id) exists;
  final List<Aisle> aisles;
  final List<Sector> sectors;
  final String? initialId;

  const _ShelfIdDialog({
    required this.exists,
    required this.aisles,
    required this.sectors,
    this.initialId,
  });

  @override
  State<_ShelfIdDialog> createState() => _ShelfIdDialogState();
}

class _ShelfIdDialogState extends State<_ShelfIdDialog> {
  late final TextEditingController _controller;
  String? _error;
  String? _aisleId;
  String? _sectorId;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialId ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final String id = _controller.text.trim();

    if (id.isEmpty) {
      setState(() => _error = 'Informe uma identificação.');
      return;
    }

    if (widget.exists(id)) {
      setState(() => _error = 'Essa identificação já está em uso.');
      return;
    }

    Navigator.of(context)
        .pop(ShelfCreateResult(id: id, aisleId: _aisleId, sectorId: _sectorId));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nova prateleira'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Identificação da prateleira',
                hintText: 'Ex.: SH-A1-06',
                errorText: _error,
              ),
              onSubmitted: (_) => _confirm(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _aisleId,
              decoration: const InputDecoration(labelText: 'Corredor'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Nenhum'),
                ),
                ...widget.aisles.map(
                  (a) => DropdownMenuItem<String?>(
                    value: a.id,
                    child: Text(a.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _aisleId = value),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _sectorId,
              decoration: const InputDecoration(labelText: 'Setor'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Nenhum'),
                ),
                ...widget.sectors.map(
                  (s) => DropdownMenuItem<String?>(
                    value: s.id,
                    child: Text(s.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _sectorId = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _confirm, child: const Text('Criar')),
      ],
    );
  }
}
