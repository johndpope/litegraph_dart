import 'package:flutter/material.dart';
import '../../core/types/types.dart';
import '../../state/canvas_state.dart';

/// Context menu item
class LGContextMenuItem {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool enabled;
  final bool isDivider;
  final List<LGContextMenuItem>? submenu;

  const LGContextMenuItem({
    required this.label,
    this.icon,
    this.onTap,
    this.enabled = true,
    this.isDivider = false,
    this.submenu,
  });

  const LGContextMenuItem.divider()
      : label = '',
        icon = null,
        onTap = null,
        enabled = true,
        isDivider = true,
        submenu = null;
}

/// Context menu widget
class LGContextMenu extends StatelessWidget {
  final List<LGContextMenuItem> items;
  final VoidCallback? onClose;

  const LGContextMenu({
    super.key,
    required this.items,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF303030),
      borderRadius: BorderRadius.circular(4),
      elevation: 8,
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 150,
          maxWidth: 250,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: items.map((item) => _buildItem(context, item)).toList(),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, LGContextMenuItem item) {
    if (item.isDivider) {
      return Divider(
        height: 1,
        color: Colors.grey.shade700,
      );
    }

    return InkWell(
      onTap: item.enabled
          ? () {
              onClose?.call();
              item.onTap?.call();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            if (item.icon != null) ...[
              Icon(
                item.icon,
                size: 16,
                color: item.enabled ? Colors.white70 : Colors.grey.shade600,
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  fontSize: 13,
                  color: item.enabled ? Colors.white : Colors.grey.shade600,
                ),
              ),
            ),
            if (item.submenu != null)
              Icon(
                Icons.chevron_right,
                size: 16,
                color: Colors.grey.shade500,
              ),
          ],
        ),
      ),
    );
  }
}

/// Show context menu for canvas background
void showCanvasContextMenu(
  BuildContext context,
  Offset position,
  LGCanvasState canvasState, {
  void Function(String nodeType)? onAddNode,
  VoidCallback? onPaste,
}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        // Backdrop
        Positioned.fill(
          child: GestureDetector(
            onTap: () => entry.remove(),
            child: Container(color: Colors.transparent),
          ),
        ),

        // Menu
        Positioned(
          left: position.dx,
          top: position.dy,
          child: LGContextMenu(
            onClose: () => entry.remove(),
            items: [
              LGContextMenuItem(
                label: 'Add Node...',
                icon: Icons.add,
                onTap: () {
                  // Show search dialog
                },
              ),
              const LGContextMenuItem.divider(),
              LGContextMenuItem(
                label: 'Paste',
                icon: Icons.paste,
                onTap: onPaste,
              ),
              const LGContextMenuItem.divider(),
              LGContextMenuItem(
                label: 'Fit View',
                icon: Icons.fit_screen,
                onTap: () => canvasState.fitToNodes(),
              ),
              LGContextMenuItem(
                label: 'Reset Zoom',
                icon: Icons.zoom_out_map,
                onTap: () => canvasState.setZoom(1.0),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  overlay.insert(entry);
}

/// Show context menu for a node
void showNodeContextMenu(
  BuildContext context,
  Offset position,
  LGNode node,
  LGCanvasState canvasState, {
  VoidCallback? onClone,
  VoidCallback? onDelete,
  VoidCallback? onCopy,
}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        // Backdrop
        Positioned.fill(
          child: GestureDetector(
            onTap: () => entry.remove(),
            child: Container(color: Colors.transparent),
          ),
        ),

        // Menu
        Positioned(
          left: position.dx,
          top: position.dy,
          child: LGContextMenu(
            onClose: () => entry.remove(),
            items: [
              LGContextMenuItem(
                label: 'Clone',
                icon: Icons.copy,
                onTap: onClone,
              ),
              LGContextMenuItem(
                label: 'Copy',
                icon: Icons.content_copy,
                onTap: onCopy,
              ),
              const LGContextMenuItem.divider(),
              LGContextMenuItem(
                label: node.isCollapsed ? 'Expand' : 'Collapse',
                icon: node.isCollapsed ? Icons.expand_more : Icons.expand_less,
                onTap: () {
                  node.isCollapsed = !node.isCollapsed;
                },
              ),
              LGContextMenuItem(
                label: node.isPinned ? 'Unpin' : 'Pin',
                icon: Icons.push_pin,
                onTap: () {
                  node.isPinned = !node.isPinned;
                },
              ),
              const LGContextMenuItem.divider(),
              LGContextMenuItem(
                label: 'Delete',
                icon: Icons.delete,
                onTap: onDelete,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  overlay.insert(entry);
}

/// Show context menu for a link
void showLinkContextMenu(
  BuildContext context,
  Offset position,
  LGLink link,
  LGCanvasState canvasState, {
  VoidCallback? onDelete,
}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;

  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        // Backdrop
        Positioned.fill(
          child: GestureDetector(
            onTap: () => entry.remove(),
            child: Container(color: Colors.transparent),
          ),
        ),

        // Menu
        Positioned(
          left: position.dx,
          top: position.dy,
          child: LGContextMenu(
            onClose: () => entry.remove(),
            items: [
              LGContextMenuItem(
                label: 'Delete Link',
                icon: Icons.delete,
                onTap: onDelete,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  overlay.insert(entry);
}
