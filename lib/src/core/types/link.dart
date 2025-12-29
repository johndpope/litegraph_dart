import 'package:flutter/foundation.dart';
import 'position.dart';
import 'slot_types.dart';

/// Represents a connection between two nodes
@immutable
class LGLink {
  final int id;
  final dynamic type; // String type or -1/-2 for events
  final int originId; // Source node ID
  final int originSlot; // Source output slot index
  final int targetId; // Target node ID
  final int targetSlot; // Target input slot index

  const LGLink({
    required this.id,
    required this.type,
    required this.originId,
    required this.originSlot,
    required this.targetId,
    required this.targetSlot,
  });

  bool get isEvent => LGSlotTypes.isEventType(type);

  /// Calculate center position for rendering (requires node positions)
  LGPosition getCenter(LGPosition originPos, LGPosition targetPos) =>
      LGPosition(
        x: (originPos.x + targetPos.x) / 2,
        y: (originPos.y + targetPos.y) / 2,
      );

  LGLink copyWith({
    int? id,
    dynamic type,
    int? originId,
    int? originSlot,
    int? targetId,
    int? targetSlot,
  }) =>
      LGLink(
        id: id ?? this.id,
        type: type ?? this.type,
        originId: originId ?? this.originId,
        originSlot: originSlot ?? this.originSlot,
        targetId: targetId ?? this.targetId,
        targetSlot: targetSlot ?? this.targetSlot,
      );

  /// Serialization (compact array format like litegraph.js)
  List<dynamic> toArray() =>
      [id, originId, originSlot, targetId, targetSlot, type];

  factory LGLink.fromArray(List<dynamic> arr) => LGLink(
        id: arr[0] as int,
        originId: arr[1] as int,
        originSlot: arr[2] as int,
        targetId: arr[3] as int,
        targetSlot: arr[4] as int,
        type: arr[5],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'origin_id': originId,
        'origin_slot': originSlot,
        'target_id': targetId,
        'target_slot': targetSlot,
      };

  factory LGLink.fromJson(Map<String, dynamic> json) => LGLink(
        id: json['id'] as int,
        type: json['type'],
        originId: json['origin_id'] as int,
        originSlot: json['origin_slot'] as int,
        targetId: json['target_id'] as int,
        targetSlot: json['target_slot'] as int,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LGLink &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'LGLink($id: $originId[$originSlot] -> $targetId[$targetSlot])';
}

/// Represents link data flowing through a connection
class LGLinkData {
  final int linkId;
  dynamic data;
  DateTime? lastUpdate;

  LGLinkData({
    required this.linkId,
    this.data,
    this.lastUpdate,
  });

  void update(dynamic newData) {
    data = newData;
    lastUpdate = DateTime.now();
  }
}
