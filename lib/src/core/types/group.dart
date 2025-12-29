import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'rect.dart';
import 'position.dart';

/// Visual grouping container for nodes
@immutable
class LGGroup {
  final int id;
  final String title;
  final LGRect bounding;
  final Color color;
  final double fontSize;
  final bool locked;

  const LGGroup({
    required this.id,
    required this.title,
    required this.bounding,
    this.color = const Color(0xFF555555),
    this.fontSize = 24,
    this.locked = false,
  });

  LGPosition get position => bounding.topLeft;

  bool containsPoint(LGPosition point) => bounding.containsPoint(point);

  bool containsNode(LGPosition nodePos) => bounding.containsPoint(nodePos);

  LGGroup move(double dx, double dy) => copyWith(
        bounding: bounding.translate(dx, dy),
      );

  LGGroup resize(double newWidth, double newHeight) => copyWith(
        bounding: bounding.copyWith(width: newWidth, height: newHeight),
      );

  LGGroup copyWith({
    int? id,
    String? title,
    LGRect? bounding,
    Color? color,
    double? fontSize,
    bool? locked,
  }) =>
      LGGroup(
        id: id ?? this.id,
        title: title ?? this.title,
        bounding: bounding ?? this.bounding,
        color: color ?? this.color,
        fontSize: fontSize ?? this.fontSize,
        locked: locked ?? this.locked,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'bounding': bounding.toList(),
        'color': '#${color.value.toRadixString(16).padLeft(8, '0')}',
        'font_size': fontSize,
        if (locked) 'locked': locked,
      };

  factory LGGroup.fromJson(Map<String, dynamic> json) {
    Color parseColor(dynamic colorValue) {
      if (colorValue is String) {
        if (colorValue.startsWith('#')) {
          final hex = colorValue.substring(1);
          if (hex.length == 6) {
            return Color(int.parse('FF$hex', radix: 16));
          } else if (hex.length == 8) {
            return Color(int.parse(hex, radix: 16));
          }
        }
      }
      return const Color(0xFF555555);
    }

    return LGGroup(
      id: json['id'] as int,
      title: json['title'] as String,
      bounding: LGRect.fromList(json['bounding'] as List<dynamic>),
      color: parseColor(json['color']),
      fontSize: (json['font_size'] as num?)?.toDouble() ?? 24,
      locked: json['locked'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGGroup && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'LGGroup($id: $title)';
}
