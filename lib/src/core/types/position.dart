import 'dart:math';
import 'package:flutter/foundation.dart';

/// 2D position with arithmetic operators
@immutable
class LGPosition {
  final double x;
  final double y;

  const LGPosition({required this.x, required this.y});

  static const zero = LGPosition(x: 0, y: 0);

  LGPosition operator +(LGPosition other) =>
      LGPosition(x: x + other.x, y: y + other.y);

  LGPosition operator -(LGPosition other) =>
      LGPosition(x: x - other.x, y: y - other.y);

  LGPosition operator *(double scale) =>
      LGPosition(x: x * scale, y: y * scale);

  LGPosition operator /(double scale) =>
      LGPosition(x: x / scale, y: y / scale);

  LGPosition operator -() => LGPosition(x: -x, y: -y);

  double distanceTo(LGPosition other) =>
      sqrt(pow(x - other.x, 2) + pow(y - other.y, 2));

  double get magnitude => sqrt(x * x + y * y);

  LGPosition get normalized {
    final mag = magnitude;
    if (mag == 0) return LGPosition.zero;
    return this / mag;
  }

  LGPosition lerp(LGPosition other, double t) => LGPosition(
        x: x + (other.x - x) * t,
        y: y + (other.y - y) * t,
      );

  LGPosition clamp(LGPosition min, LGPosition max) => LGPosition(
        x: x.clamp(min.x, max.x),
        y: y.clamp(min.y, max.y),
      );

  LGPosition copyWith({double? x, double? y}) =>
      LGPosition(x: x ?? this.x, y: y ?? this.y);

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory LGPosition.fromJson(Map<String, dynamic> json) => LGPosition(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
      );

  factory LGPosition.fromList(List<dynamic> list) => LGPosition(
        x: (list[0] as num).toDouble(),
        y: (list[1] as num).toDouble(),
      );

  List<double> toList() => [x, y];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGPosition &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'LGPosition($x, $y)';
}
