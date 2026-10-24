import 'dart:math' as math;

import 'package:flutter/material.dart';

class CellMenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool keepOpen;

  const CellMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.keepOpen = false,
  });
}

void showCellContextMenu({
  required BuildContext context,
  required Offset position,
  required List<CellMenuItem> items,
}) {
  final OverlayState overlay = Overlay.of(context);
  final Size screen = MediaQuery.of(context).size;

  const double menuWidth = 230;
  final double menuHeight = items.length * 44.0 + 16;

  final double left = position.dx
      .clamp(8.0, math.max(8.0, screen.width - menuWidth - 8))
      .toDouble();
  final double top = position.dy
      .clamp(8.0, math.max(8.0, screen.height - menuHeight - 8))
      .toDouble();

  late OverlayEntry entry;

  void close() {
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) {
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              onSecondaryTap: close,
            ),
          ),
          Positioned(
            left: left,
            top: top,
            width: menuWidth,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: items.map((item) {
                    return InkWell(
                      onTap: () {
                        if (!item.keepOpen) {
                          close();
                        }
                        item.onTap();
                      },
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            Icon(item.icon, size: 20),
                            const SizedBox(width: 12),
                            Expanded(child: Text(item.label)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  overlay.insert(entry);
}
