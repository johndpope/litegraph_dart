// ComfyUI-style node widget for LiteGraph.dart
import 'package:flutter/material.dart';
import 'package:litegraph_dart/litegraph_dart.dart';
import 'comfy_slot_types.dart';

/// Widget for rendering a ComfyUI-style node
class ComfyNodeWidget extends StatelessWidget {
  const ComfyNodeWidget({
    super.key,
    required this.node,
    this.selected = false,
    this.onSlotTap,
  });

  final LGNode node;
  final bool selected;
  final void Function(int slotIndex, bool isInput)? onSlotTap;

  Color get _headerColor {
    // Get category from node type
    final category = node.type.split('/').first;
    return ComfyCategoryColors.forCategory(category);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = node.bgcolor ?? const Color(0xFF353535);
    final isMuted = node.mode == LGNodeMode.never;
    final isCollapsed = node.isCollapsed;

    return Opacity(
      opacity: isMuted ? 0.5 : 1.0,
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 140,
          maxWidth: 320,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? Colors.white : Colors.black54,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.5),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(2, 2),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            _buildHeader(isCollapsed),
            // Body - hidden when collapsed
            if (!isCollapsed) _buildBody(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isCollapsed) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _headerColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(7),
          topRight: Radius.circular(7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Collapse indicator
          if (isCollapsed)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.chevron_right, size: 16, color: Colors.white70),
            ),
          // Title
          Flexible(
            child: Text(
              node.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Mode badge
          if (node.mode == LGNodeMode.never)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.volume_off, size: 12, color: Colors.grey),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Inputs and outputs in a row
          if (node.inputs.isNotEmpty || node.outputs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Input slots
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < node.inputs.length; i++)
                          _SlotRow(
                            name: node.inputs[i].name,
                            type: node.inputs[i].type,
                            isInput: true,
                            isConnected: node.inputs[i].isConnected,
                            onTap: onSlotTap != null
                                ? () => onSlotTap!(i, true)
                                : null,
                          ),
                      ],
                    ),
                  ),
                  // Output slots
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (int i = 0; i < node.outputs.length; i++)
                          _SlotRow(
                            name: node.outputs[i].name,
                            type: node.outputs[i].type,
                            isInput: false,
                            isConnected: node.outputs[i].hasConnections,
                            onTap: onSlotTap != null
                                ? () => onSlotTap!(i, false)
                                : null,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          // Widget inputs
          if (node.widgets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Column(
                children: [
                  for (final widget in node.widgets)
                    _WidgetRow(node: node, widget: widget),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Single slot row (input or output)
class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.name,
    required this.type,
    required this.isInput,
    required this.isConnected,
    this.onTap,
  });

  final String name;
  final dynamic type;
  final bool isInput;
  final bool isConnected;
  final VoidCallback? onTap;

  Color get _slotColor {
    if (type is String) {
      return ComfySlotType.fromTypeName(type).color;
    }
    return ComfySlotType.any.color;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isInput) ...[
              // Connection dot
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isConnected ? _slotColor : Colors.transparent,
                  border: Border.all(color: _slotColor, width: 2),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
            ],
            // Label
            Text(
              name,
              style: TextStyle(
                color: _slotColor,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (!isInput) ...[
              const SizedBox(width: 4),
              // Connection dot
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isConnected ? _slotColor : Colors.transparent,
                  border: Border.all(color: _slotColor, width: 2),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Widget row for node widgets
class _WidgetRow extends StatelessWidget {
  const _WidgetRow({
    required this.node,
    required this.widget,
  });

  final LGNode node;
  final LGWidget widget;

  @override
  Widget build(BuildContext context) {
    final value = node.properties[widget.name] ?? widget.value;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          // Label
          SizedBox(
            width: 60,
            child: Text(
              widget.name,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          // Value display
          Expanded(
            child: Container(
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatValue(value),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatValue(dynamic value) {
    if (value == null) return '...';
    if (value is double) return value.toStringAsFixed(2);
    return value.toString();
  }
}
