import 'package:flutter/material.dart';

import '../../models/store_map.dart';
import 'map_editor_controller.dart';

class AisleEditBar extends StatelessWidget {
  final MapEditorController ctrl;

  const AisleEditBar({super.key, required this.ctrl});

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _aisleName(String id) {
    for (final Aisle aisle in ctrl.map.aisles) {
      if (aisle.id == id) return aisle.name;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final int selectedCount = ctrl.selectedShelfIds.length;
    final bool hasSelection = selectedCount > 0;
    final List<Aisle> existingAisles = ctrl.map.aisles;

    return Material(
      color: Colors.grey.shade900,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                selectedCount == 0
                    ? 'Toque nas prateleiras para selecionar'
                    : '$selectedCount prateleira(s) selecionada(s)',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: hasSelection
                        ? () {
                            final String? id = ctrl
                                .assignSelectedToFirstFreeAisle();
                            if (id == null) return;
                            _snack(
                              context,
                              'Prateleiras atribuídas a ${_aisleName(id)}',
                            );
                          }
                        : null,
                    icon: const Icon(Icons.add_road, size: 18),
                    label: const Text('Novo corredor'),
                  ),
                  if (existingAisles.isNotEmpty)
                    PopupMenuButton<String>(
                      enabled: hasSelection,
                      tooltip: 'Adicionar a corredor existente',
                      onSelected: (aisleId) {
                        ctrl.assignSelectedToAisle(aisleId);
                        _snack(
                          context,
                          'Prateleiras atribuídas a ${_aisleName(aisleId)}',
                        );
                      },
                      itemBuilder: (_) => existingAisles
                          .map(
                            (a) =>
                                PopupMenuItem(value: a.id, child: Text(a.name)),
                          )
                          .toList(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.alt_route,
                              size: 18,
                              color: hasSelection
                                  ? Colors.white
                                  : Colors.white38,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Corredor existente',
                              style: TextStyle(
                                color: hasSelection
                                    ? Colors.white
                                    : Colors.white38,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: hasSelection
                        ? () {
                            ctrl.removeSelectedFromAisle();
                            _snack(
                              context,
                              'Prateleiras removidas do corredor',
                            );
                          }
                        : null,
                    icon: const Icon(Icons.link_off, size: 18),
                    label: const Text('Remover'),
                  ),
                  TextButton(
                    onPressed: hasSelection ? ctrl.clearShelfSelection : null,
                    child: const Text('Limpar'),
                  ),
                  TextButton(
                    onPressed: () => ctrl.setAisleEditMode(false),
                    child: const Text('Sair'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
