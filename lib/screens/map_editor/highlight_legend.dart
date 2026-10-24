import 'package:flutter/material.dart';

class HighlightLegend extends StatelessWidget {
  final Map<String, Color> aisleColors;
  final Map<String, String> aisleNames;
  final Map<String, Color> sectorColors;
  final Map<String, String> sectorNames;
  final bool showAisles;
  final bool showSectors;

  const HighlightLegend({
    super.key,
    required this.aisleColors,
    required this.aisleNames,
    required this.sectorColors,
    required this.sectorNames,
    required this.showAisles,
    required this.showSectors,
  });

  @override
  Widget build(BuildContext context) {
    if (!showAisles && !showSectors) return const SizedBox.shrink();

    return Material(
      color: Colors.black.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showAisles) ...[
              const Text(
                'Corredores',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              ...aisleColors.entries.map(
                (e) => _LegendRow(
                  color: e.value,
                  label: aisleNames[e.key] ?? e.key,
                ),
              ),
            ],
            if (showAisles && showSectors) const SizedBox(height: 8),
            if (showSectors) ...[
              const Text(
                'Setores',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              ...sectorColors.entries.map(
                (e) => _LegendRow(
                  color: e.value,
                  label: sectorNames[e.key] ?? e.key,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendRow({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 1),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: Colors.white54),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
