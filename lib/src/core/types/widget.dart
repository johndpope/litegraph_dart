import 'package:flutter/foundation.dart';

/// Widget types for node UI elements
enum LGWidgetType {
  number,
  string,
  combo, // Dropdown
  toggle, // Boolean switch
  button,
  text, // Multiline text
  slider,
  color,
  custom,
}

/// Widget definition for node UI elements
@immutable
class LGWidget {
  final LGWidgetType type;
  final String name;
  final dynamic value;
  final void Function(dynamic value)? callback;
  final Map<String, dynamic> options;

  // Computed layout (set during rendering)
  final double? y;
  final double? height;

  const LGWidget({
    required this.type,
    required this.name,
    this.value,
    this.callback,
    this.options = const {},
    this.y,
    this.height,
  });

  // Common option accessors
  double? get min => options['min'] as double?;
  double? get max => options['max'] as double?;
  double? get step => options['step'] as double?;
  int? get precision => options['precision'] as int?;
  String? get property => options['property'] as String?;
  List<String>? get values => (options['values'] as List<dynamic>?)?.cast<String>();
  bool get disabled => options['disabled'] == true;
  String? get placeholder => options['placeholder'] as String?;

  LGWidget copyWith({
    LGWidgetType? type,
    String? name,
    dynamic value,
    void Function(dynamic)? callback,
    Map<String, dynamic>? options,
    double? y,
    double? height,
  }) =>
      LGWidget(
        type: type ?? this.type,
        name: name ?? this.name,
        value: value ?? this.value,
        callback: callback ?? this.callback,
        options: options ?? this.options,
        y: y ?? this.y,
        height: height ?? this.height,
      );

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'name': name,
        if (value != null) 'value': value,
        if (options.isNotEmpty) 'options': options,
      };

  factory LGWidget.fromJson(Map<String, dynamic> json) => LGWidget(
        type: LGWidgetType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => LGWidgetType.custom,
        ),
        name: json['name'] as String,
        value: json['value'],
        options: (json['options'] as Map<String, dynamic>?) ?? const {},
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGWidget &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          name == other.name;

  @override
  int get hashCode => Object.hash(type, name);

  @override
  String toString() => 'LGWidget($type: $name = $value)';
}

/// Widget value wrapper for callbacks
class LGWidgetValue<T> {
  T value;
  final String propertyName;
  final void Function(T)? onChange;

  LGWidgetValue({
    required this.value,
    required this.propertyName,
    this.onChange,
  });

  void update(T newValue) {
    value = newValue;
    onChange?.call(newValue);
  }
}
