import 'package:flutter/material.dart';
import '../../core/types/types.dart';
import '../../core/graph/graph.dart';
import '../../state/canvas_state.dart';

/// Minimap widget for graph overview
class LGMinimap extends StatelessWidget {
  final LGGraph graph;
  final LGCanvasState canvasState;
  final double width;
  final double height;
  final Color backgroundColor;
  final Color nodeColor;
  final Color viewportColor;

  const LGMinimap({
    super.key,
    required this.graph,
    required this.canvasState,
    this.width = 200,
    this.height = 150,
    this.backgroundColor = const Color(0xFF1A1A1A),
    this.nodeColor = const Color(0xFF4A4A4A),
    this.viewportColor = const Color(0x44FFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: Colors.grey.shade700),
        borderRadius: BorderRadius.circular(4),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: GestureDetector(
          onPanUpdate: _onPanUpdate,
          onTapDown: _onTapDown,
          child: CustomPaint(
            size: Size(width, height),
            painter: _MinimapPainter(
              graph: graph,
              canvasState: canvasState,
              nodeColor: nodeColor,
              viewportColor: viewportColor,
            ),
          ),
        ),
      ),
    );
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _navigateToPosition(details.localPosition);
  }

  void _onTapDown(TapDownDetails details) {
    _navigateToPosition(details.localPosition);
  }

  void _navigateToPosition(Offset localPosition) {
    final bounds = graph.computeBounds();
    if (bounds == null) return;

    // Add padding to bounds
    final padding = 50.0;
    final paddedBounds = bounds.expand(padding);

    // Calculate scale
    final scaleX = width / paddedBounds.width;
    final scaleY = height / paddedBounds.height;
    final scale = scaleX < scaleY ? scaleX : scaleY;

    // Convert minimap position to canvas position
    final offsetX = (width - paddedBounds.width * scale) / 2;
    final offsetY = (height - paddedBounds.height * scale) / 2;

    final canvasX = (localPosition.dx - offsetX) / scale + paddedBounds.x;
    final canvasY = (localPosition.dy - offsetY) / scale + paddedBounds.y;

    // Center viewport on this position
    final containerSize = canvasState.containerSize;
    if (containerSize != null) {
      final viewport = canvasState.viewport;
      canvasState.viewport = LGViewport(
        x: containerSize.width / 2 - canvasX * viewport.zoom,
        y: containerSize.height / 2 - canvasY * viewport.zoom,
        zoom: viewport.zoom,
      );
    }
  }
}

class _MinimapPainter extends CustomPainter {
  final LGGraph graph;
  final LGCanvasState canvasState;
  final Color nodeColor;
  final Color viewportColor;

  _MinimapPainter({
    required this.graph,
    required this.canvasState,
    required this.nodeColor,
    required this.viewportColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = graph.computeBounds();
    if (bounds == null) return;

    // Add padding to bounds
    const padding = 50.0;
    final paddedBounds = bounds.expand(padding);

    // Calculate scale to fit
    final scaleX = size.width / paddedBounds.width;
    final scaleY = size.height / paddedBounds.height;
    final scale = scaleX < scaleY ? scaleX : scaleY;

    // Center offset
    final offsetX = (size.width - paddedBounds.width * scale) / 2;
    final offsetY = (size.height - paddedBounds.height * scale) / 2;

    // Draw links
    final linkPaint = Paint()
      ..color = nodeColor.withOpacity(0.3)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final link in graph.links.values) {
      final originNode = graph.getNodeById(link.originId);
      final targetNode = graph.getNodeById(link.targetId);
      if (originNode == null || targetNode == null) continue;

      final startX =
          offsetX + (originNode.position.x + originNode.size.width - paddedBounds.x) * scale;
      final startY =
          offsetY + (originNode.position.y + originNode.size.height / 2 - paddedBounds.y) * scale;
      final endX = offsetX + (targetNode.position.x - paddedBounds.x) * scale;
      final endY =
          offsetY + (targetNode.position.y + targetNode.size.height / 2 - paddedBounds.y) * scale;

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), linkPaint);
    }

    // Draw nodes
    final nodePaint = Paint()
      ..color = nodeColor
      ..style = PaintingStyle.fill;

    final selectedPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.fill;

    for (final node in graph.nodes) {
      final x = offsetX + (node.position.x - paddedBounds.x) * scale;
      final y = offsetY + (node.position.y - paddedBounds.y) * scale;
      final w = node.size.width * scale;
      final h = node.size.height * scale;

      final paint = canvasState.isNodeSelected(node.id) ? selectedPaint : nodePaint;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          const Radius.circular(2),
        ),
        paint,
      );
    }

    // Draw viewport rectangle
    final containerSize = canvasState.containerSize;
    if (containerSize != null) {
      final viewport = canvasState.viewport;
      final visibleArea = viewport.getVisibleArea(containerSize);

      final viewX = offsetX + (visibleArea.x - paddedBounds.x) * scale;
      final viewY = offsetY + (visibleArea.y - paddedBounds.y) * scale;
      final viewW = visibleArea.width * scale;
      final viewH = visibleArea.height * scale;

      final viewportPaint = Paint()
        ..color = viewportColor
        ..style = PaintingStyle.fill;

      canvas.drawRect(
        Rect.fromLTWH(viewX, viewY, viewW, viewH),
        viewportPaint,
      );

      final viewportBorderPaint = Paint()
        ..color = Colors.white.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;

      canvas.drawRect(
        Rect.fromLTWH(viewX, viewY, viewW, viewH),
        viewportBorderPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_MinimapPainter oldDelegate) {
    return graph.version != oldDelegate.graph.version ||
        canvasState.dirtyCanvas;
  }
}
