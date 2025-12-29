import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../state/canvas_state.dart';

/// Widget for rendering a node slot (input or output)
class LGSlotWidget extends StatelessWidget {
  final dynamic slot; // LGInputSlot or LGOutputSlot
  final SlotDirection direction;
  final VoidCallback? onTap;
  final VoidCallback? onDragStart;
  final bool isConnecting;
  final bool isValidTarget;
  final bool showLabel;

  const LGSlotWidget({
    super.key,
    required this.slot,
    required this.direction,
    this.onTap,
    this.onDragStart,
    this.isConnecting = false,
    this.isValidTarget = false,
    this.showLabel = true,
  });

  bool get isInput => direction == SlotDirection.input;
  bool get isOutput => direction == SlotDirection.output;

  bool get isEvent {
    if (slot is LGInputSlot) return (slot as LGInputSlot).isEvent;
    if (slot is LGOutputSlot) return (slot as LGOutputSlot).isEvent;
    return false;
  }

  bool get isConnected {
    if (slot is LGInputSlot) return (slot as LGInputSlot).isConnected;
    if (slot is LGOutputSlot) return (slot as LGOutputSlot).hasConnections;
    return false;
  }

  String get name {
    if (slot is LGInputSlot) return (slot as LGInputSlot).displayName;
    if (slot is LGOutputSlot) return (slot as LGOutputSlot).displayName;
    return '';
  }

  dynamic get type {
    if (slot is LGInputSlot) return (slot as LGInputSlot).type;
    if (slot is LGOutputSlot) return (slot as LGOutputSlot).type;
    return LGSlotTypes.wildcard;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPressStart: (_) => onDragStart?.call(),
      child: Container(
        height: 20,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: isInput ? _buildInputSlot() : _buildOutputSlot(),
        ),
      ),
    );
  }

  List<Widget> _buildInputSlot() {
    return [
      _buildConnector(),
      if (showLabel) ...[
        const SizedBox(width: 4),
        Text(
          name,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white70,
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildOutputSlot() {
    return [
      if (showLabel) ...[
        Text(
          name,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white70,
          ),
        ),
        const SizedBox(width: 4),
      ],
      _buildConnector(),
    ];
  }

  Widget _buildConnector() {
    final color = _getTypeColor(type);
    final isHighlighted = isConnecting && isValidTarget;

    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: isEvent ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: isEvent ? BorderRadius.circular(2) : null,
        color: isConnected ? color : Colors.transparent,
        border: Border.all(
          color: isHighlighted ? Colors.green : color,
          width: isHighlighted ? 3 : 2,
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: Colors.green.withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
    );
  }

  Color _getTypeColor(dynamic type) {
    if (type == LGSlotTypes.event || type == LGSlotTypes.action) {
      return const Color(0xFFFF8C00);
    }
    if (type == LGSlotTypes.number) return const Color(0xFF00BFFF);
    if (type == LGSlotTypes.string) return const Color(0xFF7CFC00);
    if (type == LGSlotTypes.boolean) return const Color(0xFFBA55D3);
    if (type == LGSlotTypes.object) return const Color(0xFFFF69B4);
    if (type == LGSlotTypes.array) return const Color(0xFFFFD700);
    if (type == LGSlotTypes.wildcard) return const Color(0xFFAAAAAA);

    // Handle string types
    if (type is String) {
      switch (type) {
        case 'number':
          return const Color(0xFF00BFFF);
        case 'string':
          return const Color(0xFF7CFC00);
        case 'boolean':
          return const Color(0xFFBA55D3);
        case 'object':
          return const Color(0xFFFF69B4);
        case 'array':
          return const Color(0xFFFFD700);
        case 'vec2':
        case 'vec3':
        case 'vec4':
          return const Color(0xFF00CED1);
        case 'color':
          return const Color(0xFFFF1493);
        case 'texture':
          return const Color(0xFF9370DB);
      }
    }

    return const Color(0xFFAAAAAA);
  }
}
