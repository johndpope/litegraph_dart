import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'position.dart';
import 'rect.dart';

/// Viewport for pan/zoom transformations
@immutable
class LGViewport {
  final double x;
  final double y;
  final double zoom;

  const LGViewport({
    this.x = 0,
    this.y = 0,
    this.zoom = 1.0,
  });

  static const identity = LGViewport();

  LGPosition get offset => LGPosition(x: x, y: y);

  /// Convert screen coordinates to canvas coordinates
  LGPosition screenToCanvas(Offset screenPos) => LGPosition(
        x: (screenPos.dx - x) / zoom,
        y: (screenPos.dy - y) / zoom,
      );

  /// Convert canvas coordinates to screen coordinates
  Offset canvasToScreen(LGPosition canvasPos) => Offset(
        canvasPos.x * zoom + x,
        canvasPos.y * zoom + y,
      );

  /// Get visible area in canvas coordinates
  LGRect getVisibleArea(Size containerSize) {
    final topLeft = screenToCanvas(Offset.zero);
    final bottomRight = screenToCanvas(
      Offset(containerSize.width, containerSize.height),
    );
    return LGRect.fromPoints(topLeft, bottomRight);
  }

  /// Pan the viewport by delta
  LGViewport pan(double dx, double dy) => LGViewport(
        x: x + dx,
        y: y + dy,
        zoom: zoom,
      );

  /// Zoom toward a point
  LGViewport zoomTo(double newZoom, [LGPosition? center]) {
    if (center == null) {
      return LGViewport(x: x, y: y, zoom: newZoom);
    }

    // Zoom toward the center point
    final screenCenter = canvasToScreen(center);
    final newX = screenCenter.dx - center.x * newZoom;
    final newY = screenCenter.dy - center.y * newZoom;

    return LGViewport(x: newX, y: newY, zoom: newZoom);
  }

  /// Fit viewport to show a rectangle with padding
  LGViewport fitTo(LGRect bounds, Size containerSize, {double padding = 50}) {
    if (bounds.width == 0 || bounds.height == 0) return this;

    final availableWidth = containerSize.width - padding * 2;
    final availableHeight = containerSize.height - padding * 2;

    final scaleX = availableWidth / bounds.width;
    final scaleY = availableHeight / bounds.height;
    final newZoom = (scaleX < scaleY ? scaleX : scaleY).clamp(0.1, 2.0);

    final centerX = bounds.x + bounds.width / 2;
    final centerY = bounds.y + bounds.height / 2;

    final newX = containerSize.width / 2 - centerX * newZoom;
    final newY = containerSize.height / 2 - centerY * newZoom;

    return LGViewport(x: newX, y: newY, zoom: newZoom);
  }

  /// Convert to transformation matrix
  Matrix4 toMatrix4() {
    return Matrix4.identity()
      ..translate(x, y)
      ..scale(zoom, zoom);
  }

  LGViewport copyWith({double? x, double? y, double? zoom}) => LGViewport(
        x: x ?? this.x,
        y: y ?? this.y,
        zoom: zoom ?? this.zoom,
      );

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'zoom': zoom};

  factory LGViewport.fromJson(Map<String, dynamic> json) => LGViewport(
        x: (json['x'] as num?)?.toDouble() ?? 0,
        y: (json['y'] as num?)?.toDouble() ?? 0,
        zoom: (json['zoom'] as num?)?.toDouble() ?? 1.0,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGViewport &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          zoom == other.zoom;

  @override
  int get hashCode => Object.hash(x, y, zoom);

  @override
  String toString() => 'LGViewport(x: $x, y: $y, zoom: $zoom)';
}
