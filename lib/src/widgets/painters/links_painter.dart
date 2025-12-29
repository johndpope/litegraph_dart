import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/types/types.dart';
import '../../core/graph/graph.dart';
import '../../state/canvas_state.dart';

/// Painter for graph links/connections
class LGLinksPainter extends CustomPainter {
  final LGGraph graph;
  final LGCanvasState canvasState;
  final Animation<double>? animation;

  // Type colors
  static const Map<String, Color> defaultTypeColors = {
    'number': Color(0xFF00BFFF),
    'string': Color(0xFF7CFC00),
    'boolean': Color(0xFFBA55D3),
    'object': Color(0xFFFF69B4),
    'array': Color(0xFFFFD700),
    'vec2': Color(0xFF00CED1),
    'vec3': Color(0xFF00CED1),
    'vec4': Color(0xFF00CED1),
    '*': Color(0xFFAAAAAA),
  };

  static const Color eventColor = Color(0xFFFF8C00);

  LGLinksPainter({
    required this.graph,
    required this.canvasState,
    this.animation,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    for (final link in graph.links.values) {
      _drawLink(canvas, link);
    }
  }

  void _drawLink(Canvas canvas, LGLink link) {
    final originNode = graph.getNodeById(link.originId);
    final targetNode = graph.getNodeById(link.targetId);
    if (originNode == null || targetNode == null) return;

    final startPos = _getSlotPosition(originNode, link.originSlot, true);
    final endPos = _getSlotPosition(targetNode, link.targetSlot, false);

    final isSelected = canvasState.selectedLinkIds.contains(link.id);
    final isEvent = link.isEvent;

    // Get color based on type
    Color color;
    if (isEvent) {
      color = eventColor;
    } else if (link.type is String) {
      color = defaultTypeColors[link.type] ?? defaultTypeColors['*']!;
    } else {
      color = defaultTypeColors['*']!;
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = isSelected ? 3.0 : 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Compute path
    final path = _computePath(startPos, endPos);

    // Draw shadow
    if (canvasState.showNodeShadows) {
      final shadowPaint = Paint()
        ..color = Colors.black26
        ..strokeWidth = paint.strokeWidth + 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      canvas.save();
      canvas.translate(1, 1);
      canvas.drawPath(path, shadowPaint);
      canvas.restore();
    }

    // Draw main link
    canvas.drawPath(path, paint);

    // Draw animated flow (if enabled)
    if (canvasState.animateLinks && animation != null) {
      _drawFlowAnimation(canvas, path, paint.color, animation!.value);
    }

    // Draw selected highlight
    if (isSelected) {
      final highlightPaint = Paint()
        ..color = color.withOpacity(0.3)
        ..strokeWidth = 8.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(path, highlightPaint);
    }
  }

  Path _computePath(LGPosition start, LGPosition end) {
    final path = Path();
    path.moveTo(start.x, start.y);

    switch (canvasState.linkRenderMode) {
      case LGLinkRenderMode.straight:
        path.lineTo(end.x, end.y);
        break;

      case LGLinkRenderMode.linear:
        final midX = (start.x + end.x) / 2;
        path.lineTo(midX, start.y);
        path.lineTo(midX, end.y);
        path.lineTo(end.x, end.y);
        break;

      case LGLinkRenderMode.spline:
      default:
        final curvature = canvasState.linkCurvature;
        final dx = (end.x - start.x).abs() * curvature;

        path.cubicTo(
          start.x + dx,
          start.y,
          end.x - dx,
          end.y,
          end.x,
          end.y,
        );
        break;
    }

    return path;
  }

  void _drawFlowAnimation(
    Canvas canvas,
    Path path,
    Color color,
    double animValue,
  ) {
    final metrics = path.computeMetrics().first;
    final length = metrics.length;

    // Draw animated dots along the path
    const dotCount = 3;
    const dotSize = 4.0;
    const spacing = 30.0;

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (int i = 0; i < dotCount; i++) {
      final offset = ((animValue * length) + (i * spacing)) % length;
      final tangent = metrics.getTangentForOffset(offset);
      if (tangent != null) {
        canvas.drawCircle(tangent.position, dotSize, dotPaint);
      }
    }
  }

  LGPosition _getSlotPosition(LGNode node, int slotIndex, bool isOutput) {
    final x = isOutput ? node.position.x + node.size.width : node.position.x;
    final y = node.position.y + 30 + slotIndex * 20 + 10;
    return LGPosition(x: x, y: y);
  }

  @override
  bool shouldRepaint(LGLinksPainter oldDelegate) {
    return graph.version != oldDelegate.graph.version ||
        canvasState.dirtyCanvas ||
        animation?.value != oldDelegate.animation?.value;
  }
}

/// Painter for connection preview (while creating a connection)
class LGConnectionPreviewPainter extends CustomPainter {
  final LGConnectionState state;

  LGConnectionPreviewPainter({required this.state});

  @override
  void paint(Canvas canvas, Size size) {
    if (state.endPosition == null) return;

    final start = state.startPosition;
    final end = state.endPosition!;

    final path = Path();
    path.moveTo(start.x, start.y);

    // Spline curve
    final dx = (end.x - start.x).abs() * 0.5;
    if (state.direction == SlotDirection.output) {
      path.cubicTo(start.x + dx, start.y, end.x - dx, end.y, end.x, end.y);
    } else {
      path.cubicTo(start.x - dx, start.y, end.x + dx, end.y, end.x, end.y);
    }

    // Draw dashed line
    final paint = Paint()
      ..color = state.isValid ? Colors.green : Colors.grey
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    _drawDashedPath(canvas, path, paint, 5, 5);

    // Draw end point
    final endPaint = Paint()
      ..color = state.isValid ? Colors.green : Colors.grey
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(end.x, end.y), 6, endPaint);
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    double dashLength,
    double gapLength,
  ) {
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final extractPath = metric.extractPath(
          distance,
          math.min(distance + dashLength, metric.length),
        );
        canvas.drawPath(extractPath, paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(LGConnectionPreviewPainter oldDelegate) {
    return state != oldDelegate.state;
  }
}
