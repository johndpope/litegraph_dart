import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../state/canvas_state.dart';
import 'slot_widget.dart';
import 'node_widgets/node_widgets.dart';

/// Builder function for custom node rendering
typedef LGNodeBuilder = Widget Function(
  BuildContext context,
  LGNode node,
  LGNodeRenderProps props,
);

/// Properties passed to custom node builders
class LGNodeRenderProps {
  final bool selected;
  final bool executing;
  final bool collapsed;
  final LGCanvasState canvasState;

  const LGNodeRenderProps({
    required this.selected,
    required this.executing,
    required this.collapsed,
    required this.canvasState,
  });
}

/// Widget for rendering a single node
class LGNodeWidget extends StatefulWidget {
  final LGNode node;
  final LGNodeBuilder? customBuilder;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final void Function(Offset)? onDragStart;
  final void Function(Offset)? onDragUpdate;
  final VoidCallback? onDragEnd;
  final void Function(int slot, SlotDirection direction)? onSlotTap;
  final void Function(int slot, SlotDirection direction)? onSlotDragStart;
  final LGCanvasState canvasState;

  const LGNodeWidget({
    super.key,
    required this.node,
    required this.canvasState,
    this.customBuilder,
    this.selected = false,
    this.onTap,
    this.onDoubleTap,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.onSlotTap,
    this.onSlotDragStart,
  });

  @override
  State<LGNodeWidget> createState() => _LGNodeWidgetState();
}

class _LGNodeWidgetState extends State<LGNodeWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final node = widget.node;

    return Positioned(
      left: node.position.x,
      top: node.position.y,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onDoubleTap: widget.onDoubleTap,
          onPanStart: (d) => widget.onDragStart?.call(d.localPosition),
          onPanUpdate: (d) => widget.onDragUpdate?.call(d.delta),
          onPanEnd: (_) => widget.onDragEnd?.call(),
          child: widget.customBuilder != null
              ? widget.customBuilder!(
                  context,
                  node,
                  LGNodeRenderProps(
                    selected: widget.selected,
                    executing: node.isExecuting,
                    collapsed: node.isCollapsed,
                    canvasState: widget.canvasState,
                  ),
                )
              : _buildDefaultNode(context),
        ),
      ),
    );
  }

  Widget _buildDefaultNode(BuildContext context) {
    final node = widget.node;
    final isCollapsed = node.isCollapsed;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: node.size.width,
      constraints: BoxConstraints(
        minHeight: isCollapsed ? 30 : node.size.height,
      ),
      decoration: BoxDecoration(
        color: node.bgcolor ?? const Color(0xFF353535),
        borderRadius: _getBorderRadius(node.shape),
        border: Border.all(
          color: widget.selected
              ? Colors.blue
              : (_isHovered ? Colors.white54 : Colors.grey.shade700),
          width: widget.selected ? 2 : 1,
        ),
        boxShadow: widget.canvasState.showNodeShadows
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(2, 2),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: _getBorderRadius(node.shape),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTitleBar(node),
            if (!isCollapsed) _buildContent(node),
          ],
        ),
      ),
    );
  }

  BorderRadius _getBorderRadius(LGNodeShape shape) {
    switch (shape) {
      case LGNodeShape.box:
        return BorderRadius.circular(4);
      case LGNodeShape.round:
        return BorderRadius.circular(10);
      case LGNodeShape.circle:
        return BorderRadius.circular(50);
      case LGNodeShape.card:
        return BorderRadius.circular(8);
      case LGNodeShape.custom:
        return BorderRadius.circular(4);
    }
  }

  Widget _buildTitleBar(LGNode node) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: node.color ?? const Color(0xFF2196F3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
      child: Row(
        children: [
          // Collapse button
          GestureDetector(
            onTap: () {
              setState(() {
                node.isCollapsed = !node.isCollapsed;
              });
            },
            child: Icon(
              node.isCollapsed ? Icons.chevron_right : Icons.expand_more,
              size: 16,
              color: Colors.white70,
            ),
          ),
          const SizedBox(width: 4),
          // Title
          Expanded(
            child: Text(
              node.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Mode indicator
          if (node.mode != LGNodeMode.always) _buildModeIndicator(node),
        ],
      ),
    );
  }

  Widget _buildModeIndicator(LGNode node) {
    IconData icon;
    Color color;

    switch (node.mode) {
      case LGNodeMode.onEvent:
        icon = Icons.bolt;
        color = Colors.orange;
        break;
      case LGNodeMode.never:
        icon = Icons.pause_circle;
        color = Colors.grey;
        break;
      case LGNodeMode.onTrigger:
        icon = Icons.play_arrow;
        color = Colors.green;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Icon(icon, size: 14, color: color);
  }

  Widget _buildContent(LGNode node) {
    final maxSlots = node.inputs.length > node.outputs.length
        ? node.inputs.length
        : node.outputs.length;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Slots
          for (int i = 0; i < maxSlots; i++) _buildSlotRow(node, i),

          // Widgets
          if (node.widgets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                children: node.widgets
                    .map((w) => _buildNodeWidget(node, w))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSlotRow(LGNode node, int index) {
    final hasInput = index < node.inputs.length;
    final hasOutput = index < node.outputs.length;

    return SizedBox(
      height: 20,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Input slot
          if (hasInput)
            Padding(
              padding: const EdgeInsets.only(left: 0),
              child: LGSlotWidget(
                slot: node.inputs[index],
                direction: SlotDirection.input,
                onTap: () =>
                    widget.onSlotTap?.call(index, SlotDirection.input),
                onDragStart: () =>
                    widget.onSlotDragStart?.call(index, SlotDirection.input),
                isConnecting: widget.canvasState.isConnecting,
              ),
            )
          else
            const SizedBox(width: 20),

          // Output slot
          if (hasOutput)
            Padding(
              padding: const EdgeInsets.only(right: 0),
              child: LGSlotWidget(
                slot: node.outputs[index],
                direction: SlotDirection.output,
                onTap: () =>
                    widget.onSlotTap?.call(index, SlotDirection.output),
                onDragStart: () =>
                    widget.onSlotDragStart?.call(index, SlotDirection.output),
                isConnecting: widget.canvasState.isConnecting,
              ),
            )
          else
            const SizedBox(width: 20),
        ],
      ),
    );
  }

  Widget _buildNodeWidget(LGNode node, LGWidget widget) {
    switch (widget.type) {
      case LGWidgetType.number:
        return LGNumberWidgetRenderer(
          widget: widget,
          onChanged: (value) {
            node.setWidgetValue(widget.name, value);
          },
        );

      case LGWidgetType.slider:
        return LGSliderWidgetRenderer(
          widget: widget,
          onChanged: (value) {
            node.setWidgetValue(widget.name, value);
          },
        );

      case LGWidgetType.combo:
        return LGComboWidgetRenderer(
          widget: widget,
          onChanged: (value) {
            node.setWidgetValue(widget.name, value);
          },
        );

      case LGWidgetType.toggle:
        return LGToggleWidgetRenderer(
          widget: widget,
          onChanged: (value) {
            node.setWidgetValue(widget.name, value);
          },
        );

      case LGWidgetType.button:
        return LGButtonWidgetRenderer(
          widget: widget,
          onPressed: () {
            widget.callback?.call(null);
          },
        );

      case LGWidgetType.string:
        return LGStringWidgetRenderer(
          widget: widget,
          onChanged: (value) {
            node.setWidgetValue(widget.name, value);
          },
        );

      case LGWidgetType.text:
        return LGTextWidgetRenderer(
          widget: widget,
          onChanged: (value) {
            node.setWidgetValue(widget.name, value);
          },
        );

      default:
        return const SizedBox.shrink();
    }
  }
}
