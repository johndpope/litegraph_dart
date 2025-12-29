import 'package:flutter/material.dart';
import '../../core/types/viewport.dart';
import '../../core/types/position.dart';

/// Painter for the background grid
class LGGridPainter extends CustomPainter {
  final LGViewport viewport;
  final double gridSize;
  final Color gridColor;
  final Color subGridColor;
  final bool showSubGrid;

  LGGridPainter({
    required this.viewport,
    this.gridSize = 20,
    this.gridColor = const Color(0xFF333333),
    this.subGridColor = const Color(0xFF2A2A2A),
    this.showSubGrid = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Calculate visible area in canvas coordinates
    final topLeft = viewport.screenToCanvas(Offset.zero);
    final bottomRight = viewport.screenToCanvas(Offset(size.width, size.height));

    // Grid spacing adjusted for zoom
    final spacing = gridSize;
    final subSpacing = spacing / 4;

    // Start positions (aligned to grid)
    final startX = (topLeft.x / spacing).floor() * spacing;
    final startY = (topLeft.y / spacing).floor() * spacing;

    // Draw sub-grid first (behind main grid)
    if (showSubGrid && viewport.zoom > 0.5) {
      paint.color = subGridColor.withOpacity(viewport.zoom.clamp(0.5, 1.0) - 0.5);

      final subStartX = (topLeft.x / subSpacing).floor() * subSpacing;
      final subStartY = (topLeft.y / subSpacing).floor() * subSpacing;

      // Vertical sub-grid lines
      for (double x = subStartX; x <= bottomRight.x; x += subSpacing) {
        if ((x % spacing).abs() < 0.01) continue; // Skip main grid lines
        final screenX = viewport.canvasToScreen(
          LGPosition(x: x, y: 0),
        ).dx;
        canvas.drawLine(
          Offset(screenX, 0),
          Offset(screenX, size.height),
          paint,
        );
      }

      // Horizontal sub-grid lines
      for (double y = subStartY; y <= bottomRight.y; y += subSpacing) {
        if ((y % spacing).abs() < 0.01) continue;
        final screenY = viewport.canvasToScreen(
          LGPosition(x: 0, y: y),
        ).dy;
        canvas.drawLine(
          Offset(0, screenY),
          Offset(size.width, screenY),
          paint,
        );
      }
    }

    // Draw main grid
    paint.color = gridColor;

    // Vertical lines
    for (double x = startX; x <= bottomRight.x; x += spacing) {
      final screenX = viewport.canvasToScreen(
        LGPosition(x: x, y: 0),
      ).dx;
      canvas.drawLine(
        Offset(screenX, 0),
        Offset(screenX, size.height),
        paint,
      );
    }

    // Horizontal lines
    for (double y = startY; y <= bottomRight.y; y += spacing) {
      final screenY = viewport.canvasToScreen(
        LGPosition(x: 0, y: y),
      ).dy;
      canvas.drawLine(
        Offset(0, screenY),
        Offset(size.width, screenY),
        paint,
      );
    }

    // Draw origin lines (thicker)
    if (topLeft.x <= 0 && bottomRight.x >= 0) {
      paint.color = gridColor.withOpacity(0.8);
      paint.strokeWidth = 2;
      final originX = viewport.canvasToScreen(LGPosition.zero).dx;
      canvas.drawLine(
        Offset(originX, 0),
        Offset(originX, size.height),
        paint,
      );
    }

    if (topLeft.y <= 0 && bottomRight.y >= 0) {
      paint.color = gridColor.withOpacity(0.8);
      paint.strokeWidth = 2;
      final originY = viewport.canvasToScreen(LGPosition.zero).dy;
      canvas.drawLine(
        Offset(0, originY),
        Offset(size.width, originY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(LGGridPainter oldDelegate) {
    return viewport != oldDelegate.viewport ||
        gridSize != oldDelegate.gridSize ||
        gridColor != oldDelegate.gridColor;
  }
}
