/// Slot type constants matching litegraph.js
class LGSlotTypes {
  LGSlotTypes._();

  static const String number = 'number';
  static const String string = 'string';
  static const String boolean = 'boolean';
  static const String object = 'object';
  static const String array = 'array';
  static const String vec2 = 'vec2';
  static const String vec3 = 'vec3';
  static const String vec4 = 'vec4';
  static const String color = 'color';
  static const String texture = 'texture';

  /// Special event type (for triggering actions)
  static const int event = -1;

  /// Special action type (for receiving events)
  static const int action = -2;

  /// Accepts any type
  static const String wildcard = '*';

  /// Check if a type is an event or action
  static bool isEventType(dynamic type) =>
      type == event || type == action;

  /// Check if types are compatible
  static bool isCompatible(dynamic typeA, dynamic typeB) {
    if (typeA == typeB) return true;
    if (typeA == wildcard || typeB == wildcard) return true;
    if (typeA == event && typeB == action) return true;
    if (typeA == action && typeB == event) return true;

    // Handle comma-separated alternatives
    if (typeA is String && typeA.contains(',')) {
      return typeA.split(',').any((t) => isCompatible(t.trim(), typeB));
    }
    if (typeB is String && typeB.contains(',')) {
      return typeB.split(',').any((t) => isCompatible(typeA, t.trim()));
    }

    return false;
  }
}

/// Slot direction
enum SlotDirection { input, output }

/// Slot shape for rendering
enum SlotShape {
  circle, // Default for data
  square, // For events/actions
  arrow, // For directional connections
}
