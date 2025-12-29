import 'package:flutter/foundation.dart';
import 'position.dart';
import 'slot_types.dart';

/// Input slot definition
@immutable
class LGInputSlot {
  final String name;
  final dynamic type; // String or int (-1 for events)
  final int? linkId; // Connected link (null if not connected)
  final LGPosition? position; // Calculated render position
  final dynamic defaultValue;
  final Map<String, dynamic> options;
  final SlotShape shape;
  final String? label; // Optional display label

  LGInputSlot({
    required this.name,
    required this.type,
    this.linkId,
    this.position,
    this.defaultValue,
    this.options = const {},
    SlotShape? shape,
    this.label,
  }) : shape = shape ?? (LGSlotTypes.isEventType(type) ? SlotShape.square : SlotShape.circle);

  bool get isEvent => LGSlotTypes.isEventType(type);
  bool get isConnected => linkId != null;
  String get displayName => label ?? name;

  LGInputSlot copyWith({
    String? name,
    dynamic type,
    int? linkId,
    bool clearLink = false,
    LGPosition? position,
    dynamic defaultValue,
    Map<String, dynamic>? options,
    SlotShape? shape,
    String? label,
  }) =>
      LGInputSlot(
        name: name ?? this.name,
        type: type ?? this.type,
        linkId: clearLink ? null : (linkId ?? this.linkId),
        position: position ?? this.position,
        defaultValue: defaultValue ?? this.defaultValue,
        options: options ?? this.options,
        shape: shape ?? this.shape,
        label: label ?? this.label,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        if (linkId != null) 'link': linkId,
        if (defaultValue != null) 'defaultValue': defaultValue,
        if (options.isNotEmpty) 'options': options,
        if (label != null) 'label': label,
      };

  factory LGInputSlot.fromJson(Map<String, dynamic> json) => LGInputSlot(
        name: json['name'] as String,
        type: json['type'],
        linkId: json['link'] as int?,
        defaultValue: json['defaultValue'],
        options: (json['options'] as Map<String, dynamic>?) ?? const {},
        label: json['label'] as String?,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGInputSlot &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          type == other.type &&
          linkId == other.linkId;

  @override
  int get hashCode => Object.hash(name, type, linkId);

  @override
  String toString() => 'LGInputSlot($name: $type${isConnected ? " [connected]" : ""})';
}

/// Output slot definition
@immutable
class LGOutputSlot {
  final String name;
  final dynamic type;
  final List<int> linkIds; // Can have multiple connections
  final LGPosition? position;
  final Map<String, dynamic> options;
  final SlotShape shape;
  final String? label;

  LGOutputSlot({
    required this.name,
    required this.type,
    this.linkIds = const [],
    this.position,
    this.options = const {},
    SlotShape? shape,
    this.label,
  }) : shape = shape ?? (LGSlotTypes.isEventType(type) ? SlotShape.square : SlotShape.circle);

  bool get isEvent => LGSlotTypes.isEventType(type);
  bool get hasConnections => linkIds.isNotEmpty;
  String get displayName => label ?? name;

  LGOutputSlot copyWith({
    String? name,
    dynamic type,
    List<int>? linkIds,
    LGPosition? position,
    Map<String, dynamic>? options,
    SlotShape? shape,
    String? label,
  }) =>
      LGOutputSlot(
        name: name ?? this.name,
        type: type ?? this.type,
        linkIds: linkIds ?? this.linkIds,
        position: position ?? this.position,
        options: options ?? this.options,
        shape: shape ?? this.shape,
        label: label ?? this.label,
      );

  LGOutputSlot addLink(int linkId) =>
      copyWith(linkIds: [...linkIds, linkId]);

  LGOutputSlot removeLink(int linkId) =>
      copyWith(linkIds: linkIds.where((id) => id != linkId).toList());

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        if (linkIds.isNotEmpty) 'links': linkIds,
        if (options.isNotEmpty) 'options': options,
        if (label != null) 'label': label,
      };

  factory LGOutputSlot.fromJson(Map<String, dynamic> json) => LGOutputSlot(
        name: json['name'] as String,
        type: json['type'],
        linkIds: (json['links'] as List<dynamic>?)?.cast<int>() ?? const [],
        options: (json['options'] as Map<String, dynamic>?) ?? const {},
        label: json['label'] as String?,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGOutputSlot &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          type == other.type;

  @override
  int get hashCode => Object.hash(name, type);

  @override
  String toString() =>
      'LGOutputSlot($name: $type${hasConnections ? " [${linkIds.length} links]" : ""})';
}
