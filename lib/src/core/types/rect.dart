import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'position.dart';
import 'size.dart';

/// Bounding rectangle with intersection/containment logic
@immutable
class LGRect {
  final double x;
  final double y;
  final double width;
  final double height;

  const LGRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  static const zero = LGRect(x: 0, y: 0, width: 0, height: 0);

  factory LGRect.fromPositionAndSize(LGPosition position, LGSize size) =>
      LGRect(
        x: position.x,
        y: position.y,
        width: size.width,
        height: size.height,
      );

  factory LGRect.fromPoints(LGPosition topLeft, LGPosition bottomRight) =>
      LGRect(
        x: topLeft.x,
        y: topLeft.y,
        width: bottomRight.x - topLeft.x,
        height: bottomRight.y - topLeft.y,
      );

  double get left => x;
  double get top => y;
  double get right => x + width;
  double get bottom => y + height;

  LGPosition get topLeft => LGPosition(x: x, y: y);
  LGPosition get topRight => LGPosition(x: right, y: y);
  LGPosition get bottomLeft => LGPosition(x: x, y: bottom);
  LGPosition get bottomRight => LGPosition(x: right, y: bottom);
  LGPosition get center => LGPosition(x: x + width / 2, y: y + height / 2);

  LGSize get size => LGSize(width: width, height: height);

  bool containsPoint(LGPosition point) =>
      point.x >= x &&
      point.x <= right &&
      point.y >= y &&
      point.y <= bottom;

  bool containsRect(LGRect other) =>
      other.x >= x &&
      other.right <= right &&
      other.y >= y &&
      other.bottom <= bottom;

  bool intersects(LGRect other) =>
      !(other.right < x ||
          other.x > right ||
          other.bottom < y ||
          other.y > bottom);

  LGRect union(LGRect other) {
    final minX = math.min(x, other.x);
    final minY = math.min(y, other.y);
    final maxX = math.max(right, other.right);
    final maxY = math.max(bottom, other.bottom);
    return LGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY);
  }

  LGRect? intersection(LGRect other) {
    final intersectLeft = math.max(x, other.x);
    final intersectTop = math.max(y, other.y);
    final intersectRight = math.min(right, other.right);
    final intersectBottom = math.min(bottom, other.bottom);

    if (intersectRight <= intersectLeft || intersectBottom <= intersectTop) {
      return null;
    }

    return LGRect(
      x: intersectLeft,
      y: intersectTop,
      width: intersectRight - intersectLeft,
      height: intersectBottom - intersectTop,
    );
  }

  LGRect expand(double amount) => LGRect(
        x: x - amount,
        y: y - amount,
        width: width + amount * 2,
        height: height + amount * 2,
      );

  LGRect translate(double dx, double dy) => LGRect(
        x: x + dx,
        y: y + dy,
        width: width,
        height: height,
      );

  LGRect copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
  }) =>
      LGRect(
        x: x ?? this.x,
        y: y ?? this.y,
        width: width ?? this.width,
        height: height ?? this.height,
      );

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };

  factory LGRect.fromJson(Map<String, dynamic> json) => LGRect(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        width: (json['width'] as num).toDouble(),
        height: (json['height'] as num).toDouble(),
      );

  factory LGRect.fromList(List<dynamic> list) => LGRect(
        x: (list[0] as num).toDouble(),
        y: (list[1] as num).toDouble(),
        width: (list[2] as num).toDouble(),
        height: (list[3] as num).toDouble(),
      );

  List<double> toList() => [x, y, width, height];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGRect &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(x, y, width, height);

  @override
  String toString() => 'LGRect($x, $y, $width, $height)';
}
