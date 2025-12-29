import 'package:flutter/foundation.dart';

/// Size with width and height
@immutable
class LGSize {
  final double width;
  final double height;

  const LGSize({required this.width, required this.height});

  static const zero = LGSize(width: 0, height: 0);

  /// Default node size
  static const defaultNode = LGSize(width: 140, height: 30);

  LGSize operator *(double scale) =>
      LGSize(width: width * scale, height: height * scale);

  LGSize operator /(double scale) =>
      LGSize(width: width / scale, height: height / scale);

  LGSize operator +(LGSize other) =>
      LGSize(width: width + other.width, height: height + other.height);

  LGSize operator -(LGSize other) =>
      LGSize(width: width - other.width, height: height - other.height);

  double get area => width * height;

  double get aspectRatio => width / height;

  LGSize copyWith({double? width, double? height}) =>
      LGSize(width: width ?? this.width, height: height ?? this.height);

  Map<String, dynamic> toJson() => {'width': width, 'height': height};

  factory LGSize.fromJson(Map<String, dynamic> json) => LGSize(
        width: (json['width'] as num).toDouble(),
        height: (json['height'] as num).toDouble(),
      );

  factory LGSize.fromList(List<dynamic> list) => LGSize(
        width: (list[0] as num).toDouble(),
        height: (list[1] as num).toDouble(),
      );

  List<double> toList() => [width, height];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGSize &&
          runtimeType == other.runtimeType &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => 'LGSize($width x $height)';
}
