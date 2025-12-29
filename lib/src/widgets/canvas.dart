import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../core/graph/graph.dart';
import '../state/canvas_state.dart';
import '../state/provider.dart';
import 'painters/grid_painter.dart';
import 'painters/links_painter.dart';
import 'node_widget.dart';

/// Configuration for the LiteGraph canvas
class LGCanvasConfig {
  final bool showGrid;
  final bool showMinimap;
  final bool showControls;
  final double gridSize;
  final Color backgroundColor;
  final Color gridColor;
  final bool snapToGrid;
  final double minZoom;
  final double maxZoom;

  const LGCanvasConfig({
    this.showGrid = true,
    this.showMinimap = false,
    this.showControls = true,
    this.gridSize = 20,
    this.backgroundColor = const Color(0xFF202020),
    this.gridColor = const Color(0xFF333333),
    this.snapToGrid = false,
    this.minZoom = 0.1,
    this.maxZoom = 10.0,
  });
}

/// Main LiteGraph canvas widget
class LiteGraphCanvas extends StatefulWidget {
  final LGGraph graph;
  final Map<String, LGNodeBuilder>? nodeBuilders;
  final LGCanvasConfig config;

  // Callbacks
  final void Function(LGNode node)? onNodeSelected;
  final void Function(List<LGNode> nodes)? onSelectionChange;
  final void Function(LGNode node, LGPosition position)? onNodeMoved;
  final void Function(LGNode node)? onNodeDoubleClick;
  final void Function(LGLink link)? onLinkCreated;
  final void Function(LGLink link)? onLinkRemoved;
  final void Function(LGNode node, int slot, SlotDirection direction)? onSlotClick;
  final void Function(LGPosition position)? onBackgroundClick;
  final void Function(LGPosition position)? onBackgroundDoubleClick;
  final void Function(LGPosition position)? onContextMenu;

  const LiteGraphCanvas({
    super.key,
    required this.graph,
    this.nodeBuilders,
    this.config = const LGCanvasConfig(),
    this.onNodeSelected,
    this.onSelectionChange,
    this.onNodeMoved,
    this.onNodeDoubleClick,
    this.onLinkCreated,
    this.onLinkRemoved,
    this.onSlotClick,
    this.onBackgroundClick,
    this.onBackgroundDoubleClick,
    this.onContextMenu,
  });

  @override
  State<LiteGraphCanvas> createState() => _LiteGraphCanvasState();
}

class _LiteGraphCanvasState extends State<LiteGraphCanvas>
    with TickerProviderStateMixin {
  late LGCanvasState _canvasState;
  late AnimationController _animationController;

  Offset? _lastPanPosition;
  bool _isPanning = false;

  @override
  void initState() {
    super.initState();
    _canvasState = LGCanvasState(graph: widget.graph);
    _setupCallbacks();
    _applyConfig();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  void _setupCallbacks() {
    _canvasState.onNodeSelected = widget.onNodeSelected;
    _canvasState.onSelectionChange = widget.onSelectionChange;
    _canvasState.onNodeMoved = widget.onNodeMoved;
    _canvasState.onNodeDoubleClick = widget.onNodeDoubleClick;
    _canvasState.onLinkCreated = widget.onLinkCreated;
    _canvasState.onLinkRemoved = widget.onLinkRemoved;
    _canvasState.onSlotClick = widget.onSlotClick;
    _canvasState.onBackgroundClick = widget.onBackgroundClick;
    _canvasState.onBackgroundDoubleClick = widget.onBackgroundDoubleClick;
  }

  void _applyConfig() {
    _canvasState.showGrid = widget.config.showGrid;
    _canvasState.snapToGrid = widget.config.snapToGrid;
    _canvasState.gridSize = widget.config.gridSize;
    _canvasState.minZoom = widget.config.minZoom;
    _canvasState.maxZoom = widget.config.maxZoom;
  }

  @override
  void didUpdateWidget(LiteGraphCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.graph != oldWidget.graph) {
      _canvasState.dispose();
      _canvasState = LGCanvasState(graph: widget.graph);
      _setupCallbacks();
      _applyConfig();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _canvasState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LiteGraphProvider(
      state: _canvasState,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _canvasState.containerSize = Size(
            constraints.maxWidth,
            constraints.maxHeight,
          );

          return Listener(
            onPointerSignal: _onPointerSignal,
            child: GestureDetector(
              onTapDown: _onTapDown,
              onDoubleTapDown: _onDoubleTapDown,
              onSecondaryTapDown: _onSecondaryTapDown,
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: AnimatedBuilder(
                animation: _canvasState,
                builder: (context, _) => _buildCanvas(constraints),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCanvas(BoxConstraints constraints) {
    return Container(
      color: widget.config.backgroundColor,
      child: Stack(
        children: [
          // Background grid
          if (_canvasState.showGrid)
            Positioned.fill(
              child: CustomPaint(
                painter: LGGridPainter(
                  viewport: _canvasState.viewport,
                  gridSize: _canvasState.gridSize,
                  gridColor: widget.config.gridColor,
                ),
              ),
            ),

          // Transform layer for pan/zoom
          Positioned.fill(
            child: ClipRect(
              child: Transform(
                transform: _canvasState.viewport.toMatrix4(),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Links layer
                    Positioned.fill(
                      child: CustomPaint(
                        painter: LGLinksPainter(
                          graph: widget.graph,
                          canvasState: _canvasState,
                          animation: _canvasState.animateLinks
                              ? _animationController
                              : null,
                        ),
                      ),
                    ),

                    // Nodes layer
                    ..._buildNodes(),

                    // Connection preview
                    if (_canvasState.isConnecting &&
                        _canvasState.connectionState != null)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: LGConnectionPreviewPainter(
                            state: _canvasState.connectionState!,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Selection rectangle
          if (_canvasState.selectionRect != null) _buildSelectionRect(),

          // Controls overlay
          if (widget.config.showControls) _buildControls(),
        ],
      ),
    );
  }

  List<Widget> _buildNodes() {
    return widget.graph.nodes.map((node) {
      final builder = widget.nodeBuilders?[node.type];
      return LGNodeWidget(
        key: ValueKey(node.id),
        node: node,
        canvasState: _canvasState,
        customBuilder: builder,
        selected: _canvasState.isNodeSelected(node.id),
        onTap: () => _onNodeTap(node),
        onDoubleTap: () => _onNodeDoubleTap(node),
        onDragStart: (pos) => _onNodeDragStart(node, pos),
        onDragUpdate: (delta) => _onNodeDragUpdate(delta),
        onDragEnd: () => _onNodeDragEnd(),
        onSlotTap: (slot, dir) => _onSlotTap(node, slot, dir),
        onSlotDragStart: (slot, dir) => _onSlotDragStart(node, slot, dir),
      );
    }).toList();
  }

  Widget _buildSelectionRect() {
    final rect = _canvasState.selectionRect!;
    final topLeft = _canvasState.canvasToScreen(rect.topLeft);
    final bottomRight = _canvasState.canvasToScreen(rect.bottomRight);

    return Positioned(
      left: topLeft.dx,
      top: topLeft.dy,
      width: bottomRight.dx - topLeft.dx,
      height: bottomRight.dy - topLeft.dy,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.1),
          border: Border.all(color: Colors.blue, width: 1),
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Positioned(
      right: 10,
      bottom: 10,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildControlButton(Icons.add, () => _canvasState.zoom(1.2)),
          const SizedBox(height: 4),
          _buildControlButton(Icons.remove, () => _canvasState.zoom(0.8)),
          const SizedBox(height: 4),
          _buildControlButton(Icons.fit_screen, () => _canvasState.fitToNodes()),
          const SizedBox(height: 4),
          _buildControlButton(
            widget.graph.isRunning ? Icons.stop : Icons.play_arrow,
            () {
              if (widget.graph.isRunning) {
                widget.graph.stop();
              } else {
                widget.graph.start(16); // ~60 FPS
              }
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onPressed) {
    return Material(
      color: Colors.grey.shade800,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 20, color: Colors.white70),
        ),
      ),
    );
  }

  // ============ Event Handlers ============

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final position = _canvasState.screenToCanvas(event.localPosition);
      final delta = event.scrollDelta.dy;
      final factor = delta > 0 ? 0.9 : 1.1;
      _canvasState.zoom(factor, position);
    }
  }

  void _onTapDown(TapDownDetails details) {
    final canvasPos = _canvasState.screenToCanvas(details.localPosition);

    // Check for node hit
    final node = _canvasState.getNodeAtPosition(canvasPos);
    if (node != null) {
      return; // Node handles its own tap
    }

    // Check for link hit
    final link = _canvasState.getLinkAtPosition(canvasPos);
    if (link != null) {
      _canvasState.selectLink(link.id);
      return;
    }

    // Background click
    _canvasState.deselectAll();
    widget.onBackgroundClick?.call(canvasPos);
  }

  void _onDoubleTapDown(TapDownDetails details) {
    final canvasPos = _canvasState.screenToCanvas(details.localPosition);

    // Check for node hit
    final node = _canvasState.getNodeAtPosition(canvasPos);
    if (node != null) {
      widget.onNodeDoubleClick?.call(node);
      return;
    }

    // Background double-click
    widget.onBackgroundDoubleClick?.call(canvasPos);
  }

  void _onSecondaryTapDown(TapDownDetails details) {
    final canvasPos = _canvasState.screenToCanvas(details.localPosition);
    widget.onContextMenu?.call(canvasPos);
  }

  void _onPanStart(DragStartDetails details) {
    _lastPanPosition = details.localPosition;
    final canvasPos = _canvasState.screenToCanvas(details.localPosition);

    // Check if we're starting on a node
    final node = _canvasState.getNodeAtPosition(canvasPos);
    if (node != null) {
      // Will be handled by node widget
      return;
    }

    // Start panning
    _isPanning = true;
    _canvasState.startPan(canvasPos);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isPanning) {
      _canvasState.updatePan(LGPosition(
        x: details.delta.dx,
        y: details.delta.dy,
      ));
    }
    _lastPanPosition = details.localPosition;
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isPanning) {
      _canvasState.endPan();
      _isPanning = false;
    }
  }

  void _onNodeTap(LGNode node) {
    // Check for modifier keys for multi-select
    _canvasState.selectNode(node.id);
  }

  void _onNodeDoubleTap(LGNode node) {
    node.onDblClick(LGPosition.zero);
    widget.onNodeDoubleClick?.call(node);
  }

  void _onNodeDragStart(LGNode node, Offset localPos) {
    if (!_canvasState.isNodeSelected(node.id)) {
      _canvasState.selectNode(node.id);
    }

    final canvasPos = LGPosition(x: localPos.dx, y: localPos.dy);
    _canvasState.startDrag(
      _canvasState.selectedNodeIds.toList(),
      canvasPos,
    );
  }

  void _onNodeDragUpdate(Offset delta) {
    _canvasState.updateDrag(LGPosition(
      x: delta.dx / _canvasState.viewport.zoom,
      y: delta.dy / _canvasState.viewport.zoom,
    ));
  }

  void _onNodeDragEnd() {
    _canvasState.endDrag();
  }

  void _onSlotTap(LGNode node, int slot, SlotDirection direction) {
    if (_canvasState.isConnecting) {
      // End connection
      _canvasState.endConnection();
    } else {
      widget.onSlotClick?.call(node, slot, direction);
    }
  }

  void _onSlotDragStart(LGNode node, int slot, SlotDirection direction) {
    _canvasState.startConnection(node, slot, direction);
  }
}
