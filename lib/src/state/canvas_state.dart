import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../core/types/types.dart';
import '../core/graph/graph.dart';

/// Link rendering modes
enum LGLinkRenderMode {
  straight,
  linear,
  spline,
}

/// Connection state during link creation
class LGConnectionState {
  final LGNode originNode;
  final int originSlot;
  final SlotDirection direction;
  final LGPosition? endPosition;
  final bool isValid;
  final LGNode? targetNode;
  final int? targetSlot;

  const LGConnectionState({
    required this.originNode,
    required this.originSlot,
    required this.direction,
    this.endPosition,
    this.isValid = false,
    this.targetNode,
    this.targetSlot,
  });

  LGPosition get startPosition {
    // Calculate slot position on node
    final node = originNode;
    final slotIndex = originSlot;
    final isOutput = direction == SlotDirection.output;

    final x = isOutput ? node.position.x + node.size.width : node.position.x;
    final y = node.position.y + 30 + slotIndex * 20 + 10;

    return LGPosition(x: x, y: y);
  }

  LGConnectionState copyWith({
    LGNode? originNode,
    int? originSlot,
    SlotDirection? direction,
    LGPosition? endPosition,
    bool? isValid,
    LGNode? targetNode,
    int? targetSlot,
  }) =>
      LGConnectionState(
        originNode: originNode ?? this.originNode,
        originSlot: originSlot ?? this.originSlot,
        direction: direction ?? this.direction,
        endPosition: endPosition ?? this.endPosition,
        isValid: isValid ?? this.isValid,
        targetNode: targetNode ?? this.targetNode,
        targetSlot: targetSlot ?? this.targetSlot,
      );
}

/// Canvas state for rendering and interaction
class LGCanvasState extends ChangeNotifier {
  // Graph reference
  LGGraph graph;

  // Viewport
  LGViewport _viewport = const LGViewport();
  double minZoom = 0.1;
  double maxZoom = 10.0;

  // Selection
  final Set<int> _selectedNodeIds = {};
  final Set<int> _selectedLinkIds = {};
  int? _selectedGroupId;

  // Interaction state
  bool _isDragging = false;
  bool _isPanning = false;
  bool _isConnecting = false;
  LGConnectionState? _connectionState;
  LGRect? _selectionRect;
  LGPosition? _lastMousePosition;
  Map<int, LGPosition> _dragStartPositions = {};

  // Dirty flags for rendering optimization
  bool _dirtyCanvas = true;
  bool _dirtyBackground = true;
  LGRect? _dirtyArea;

  // Configuration
  bool readOnly = false;
  bool allowMultipleSelection = true;
  bool allowZoom = true;
  bool allowPan = true;
  bool showGrid = true;
  bool snapToGrid = false;
  double gridSize = 20;

  // Rendering options
  bool showNodeShadows = true;
  bool showLinkLabels = false;
  bool showExecutionOrder = false;
  LGLinkRenderMode linkRenderMode = LGLinkRenderMode.spline;
  double linkCurvature = 0.5;

  // Animation
  bool animateLinks = false;

  // Container size
  Size? containerSize;

  // Callbacks
  void Function(LGNode node)? onNodeSelected;
  void Function(List<LGNode> nodes)? onSelectionChange;
  void Function(LGNode node, LGPosition position)? onNodeMoved;
  void Function(LGNode node)? onNodeDoubleClick;
  void Function(LGLink link)? onLinkCreated;
  void Function(LGLink link)? onLinkRemoved;
  void Function(LGConnectionState state)? onConnectionStart;
  void Function(LGConnectionState state)? onConnectionEnd;
  void Function(LGNode node, int slot, SlotDirection direction)? onSlotClick;
  void Function(LGPosition position)? onBackgroundClick;
  void Function(LGPosition position)? onBackgroundDoubleClick;

  LGCanvasState({required this.graph}) {
    graph.addListener(_onGraphChanged);
  }

  // ============ Getters ============

  LGViewport get viewport => _viewport;
  bool get isDragging => _isDragging;
  bool get isPanning => _isPanning;
  bool get isConnecting => _isConnecting;
  LGConnectionState? get connectionState => _connectionState;
  LGRect? get selectionRect => _selectionRect;
  bool get dirtyCanvas => _dirtyCanvas;
  bool get dirtyBackground => _dirtyBackground;

  Set<int> get selectedNodeIds => Set.unmodifiable(_selectedNodeIds);
  Set<int> get selectedLinkIds => Set.unmodifiable(_selectedLinkIds);

  List<LGNode> get selectedNodes =>
      _selectedNodeIds.map((id) => graph.getNodeById(id)).whereType<LGNode>().toList();

  // ============ Viewport ============

  set viewport(LGViewport value) {
    _viewport = value;
    _markDirty();
  }

  void pan(double dx, double dy) {
    if (!allowPan) return;
    _viewport = _viewport.pan(dx, dy);
    _markDirty();
  }

  void zoom(double factor, [LGPosition? center]) {
    if (!allowZoom) return;
    final newZoom = (_viewport.zoom * factor).clamp(minZoom, maxZoom);
    _viewport = _viewport.zoomTo(newZoom, center);
    _markDirty();
  }

  void setZoom(double zoom, [LGPosition? center]) {
    if (!allowZoom) return;
    final clampedZoom = zoom.clamp(minZoom, maxZoom);
    _viewport = _viewport.zoomTo(clampedZoom, center);
    _markDirty();
  }

  void fitToNodes([List<LGNode>? nodes]) {
    if (containerSize == null) return;

    final targetNodes = nodes ?? graph.nodes;
    if (targetNodes.isEmpty) return;

    final bounds = _computeBounds(targetNodes);
    _viewport = _viewport.fitTo(bounds, containerSize!, padding: 50);
    _markDirty();
  }

  void centerOnNode(LGNode node) {
    if (containerSize == null) return;

    final centerX = node.position.x + node.size.width / 2;
    final centerY = node.position.y + node.size.height / 2;

    _viewport = LGViewport(
      x: containerSize!.width / 2 - centerX * _viewport.zoom,
      y: containerSize!.height / 2 - centerY * _viewport.zoom,
      zoom: _viewport.zoom,
    );
    _markDirty();
  }

  LGRect _computeBounds(List<LGNode> nodes) {
    if (nodes.isEmpty) return LGRect.zero;

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (final node in nodes) {
      minX = minX < node.position.x ? minX : node.position.x;
      minY = minY < node.position.y ? minY : node.position.y;
      maxX = maxX > (node.position.x + node.size.width)
          ? maxX
          : node.position.x + node.size.width;
      maxY = maxY > (node.position.y + node.size.height)
          ? maxY
          : node.position.y + node.size.height;
    }

    return LGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY);
  }

  // ============ Coordinate Conversion ============

  LGPosition screenToCanvas(Offset screenPos) => _viewport.screenToCanvas(screenPos);
  Offset canvasToScreen(LGPosition canvasPos) => _viewport.canvasToScreen(canvasPos);

  // ============ Selection ============

  void selectNode(int nodeId, {bool addToSelection = false}) {
    if (readOnly) return;

    if (!addToSelection || !allowMultipleSelection) {
      _selectedNodeIds.clear();
      _selectedLinkIds.clear();
    }

    _selectedNodeIds.add(nodeId);
    _markDirty();

    final node = graph.getNodeById(nodeId);
    if (node != null) {
      node.isSelected = true;
      onNodeSelected?.call(node);
    }

    onSelectionChange?.call(selectedNodes);
  }

  void selectNodes(List<int> nodeIds, {bool addToSelection = false}) {
    if (readOnly) return;

    if (!addToSelection) {
      _selectedNodeIds.clear();
      _selectedLinkIds.clear();
    }

    for (final id in nodeIds) {
      _selectedNodeIds.add(id);
      graph.getNodeById(id)?.isSelected = true;
    }

    _markDirty();
    onSelectionChange?.call(selectedNodes);
  }

  void selectLink(int linkId, {bool addToSelection = false}) {
    if (readOnly) return;

    if (!addToSelection) {
      _selectedNodeIds.clear();
      _selectedLinkIds.clear();
    }

    _selectedLinkIds.add(linkId);
    _markDirty();
  }

  void deselectNode(int nodeId) {
    _selectedNodeIds.remove(nodeId);
    graph.getNodeById(nodeId)?.isSelected = false;
    _markDirty();
    onSelectionChange?.call(selectedNodes);
  }

  void deselectAll() {
    for (final id in _selectedNodeIds) {
      graph.getNodeById(id)?.isSelected = false;
    }
    _selectedNodeIds.clear();
    _selectedLinkIds.clear();
    _selectedGroupId = null;
    _markDirty();
    onSelectionChange?.call([]);
  }

  void selectAll() {
    if (readOnly) return;

    for (final node in graph.nodes) {
      _selectedNodeIds.add(node.id);
      node.isSelected = true;
    }
    _markDirty();
    onSelectionChange?.call(selectedNodes);
  }

  bool isNodeSelected(int nodeId) => _selectedNodeIds.contains(nodeId);
  bool isLinkSelected(int linkId) => _selectedLinkIds.contains(linkId);

  // ============ Selection Rectangle ============

  void startSelectionRect(LGPosition start) {
    if (readOnly) return;
    _selectionRect = LGRect(x: start.x, y: start.y, width: 0, height: 0);
    _markDirty();
  }

  void updateSelectionRect(LGPosition end) {
    if (_selectionRect == null) return;

    final start = _selectionRect!.topLeft;
    _selectionRect = LGRect.fromPoints(
      LGPosition(
        x: start.x < end.x ? start.x : end.x,
        y: start.y < end.y ? start.y : end.y,
      ),
      LGPosition(
        x: start.x > end.x ? start.x : end.x,
        y: start.y > end.y ? start.y : end.y,
      ),
    );
    _markDirty();
  }

  void endSelectionRect({bool addToSelection = false}) {
    if (_selectionRect == null) return;

    // Select nodes within rectangle
    final nodesInRect = <int>[];
    for (final node in graph.nodes) {
      final nodeRect = LGRect.fromPositionAndSize(node.position, node.size);
      if (_selectionRect!.intersects(nodeRect)) {
        nodesInRect.add(node.id);
      }
    }

    if (nodesInRect.isNotEmpty) {
      selectNodes(nodesInRect, addToSelection: addToSelection);
    }

    _selectionRect = null;
    _markDirty();
  }

  // ============ Connection Creation ============

  void startConnection(LGNode node, int slotIndex, SlotDirection direction) {
    if (readOnly) return;

    _isConnecting = true;
    _connectionState = LGConnectionState(
      originNode: node,
      originSlot: slotIndex,
      direction: direction,
    );
    _markDirty();

    onConnectionStart?.call(_connectionState!);
  }

  void updateConnection(LGPosition mousePos) {
    if (_connectionState == null) return;

    // Find potential target
    LGNode? targetNode;
    int? targetSlot;
    bool isValid = false;

    for (final node in graph.nodes) {
      if (node.id == _connectionState!.originNode.id) continue;

      final nodeRect = LGRect.fromPositionAndSize(node.position, node.size);
      if (nodeRect.containsPoint(mousePos)) {
        // Check slots
        final slots = _connectionState!.direction == SlotDirection.output
            ? node.inputs
            : node.outputs;

        for (int i = 0; i < slots.length; i++) {
          final slotPos = _getSlotPosition(node, i,
              _connectionState!.direction == SlotDirection.output
                  ? SlotDirection.input
                  : SlotDirection.output);
          if ((slotPos - mousePos).magnitude < 15) {
            targetNode = node;
            targetSlot = i;

            // Check type compatibility
            final originType = _connectionState!.direction == SlotDirection.output
                ? _connectionState!.originNode.outputs[_connectionState!.originSlot].type
                : _connectionState!.originNode.inputs[_connectionState!.originSlot].type;
            final targetType = _connectionState!.direction == SlotDirection.output
                ? node.inputs[i].type
                : node.outputs[i].type;

            isValid = LGSlotTypes.isCompatible(originType, targetType);
            break;
          }
        }
      }
    }

    _connectionState = _connectionState!.copyWith(
      endPosition: mousePos,
      targetNode: targetNode,
      targetSlot: targetSlot,
      isValid: isValid,
    );
    _markDirty();
  }

  void endConnection() {
    if (_connectionState == null) return;

    if (_connectionState!.isValid &&
        _connectionState!.targetNode != null &&
        _connectionState!.targetSlot != null) {
      // Create link
      final origin = _connectionState!;
      LGLink? link;

      if (origin.direction == SlotDirection.output) {
        link = graph.connect(
          origin.originNode.id,
          origin.originSlot,
          origin.targetNode!.id,
          origin.targetSlot!,
        );
      } else {
        link = graph.connect(
          origin.targetNode!.id,
          origin.targetSlot!,
          origin.originNode.id,
          origin.originSlot,
        );
      }

      if (link != null) {
        onLinkCreated?.call(link);
      }
    }

    onConnectionEnd?.call(_connectionState!);
    _connectionState = null;
    _isConnecting = false;
    _markDirty();
  }

  void cancelConnection() {
    if (_connectionState != null) {
      onConnectionEnd?.call(_connectionState!);
    }
    _connectionState = null;
    _isConnecting = false;
    _markDirty();
  }

  LGPosition _getSlotPosition(LGNode node, int slotIndex, SlotDirection direction) {
    final isOutput = direction == SlotDirection.output;
    final x = isOutput ? node.position.x + node.size.width : node.position.x;
    final y = node.position.y + 30 + slotIndex * 20 + 10;
    return LGPosition(x: x, y: y);
  }

  // ============ Node Dragging ============

  void startDrag(List<int> nodeIds, LGPosition startPos) {
    if (readOnly) return;

    _isDragging = true;
    _dragStartPositions = {};
    _lastMousePosition = startPos;

    for (final id in nodeIds) {
      final node = graph.getNodeById(id);
      if (node != null) {
        _dragStartPositions[id] = node.position;
      }
    }
  }

  void updateDrag(LGPosition delta) {
    if (!_isDragging) return;

    for (final id in _selectedNodeIds) {
      final node = graph.getNodeById(id);
      if (node != null) {
        var newPos = node.position + delta;

        if (snapToGrid) {
          newPos = _snapToGrid(newPos);
        }

        node.position = newPos;
      }
    }
    _markDirty();
  }

  void endDrag() {
    if (!_isDragging) return;

    _isDragging = false;

    for (final id in _selectedNodeIds) {
      final node = graph.getNodeById(id);
      if (node != null) {
        onNodeMoved?.call(node, node.position);
      }
    }

    _dragStartPositions.clear();
  }

  LGPosition _snapToGrid(LGPosition pos) => LGPosition(
        x: (pos.x / gridSize).round() * gridSize,
        y: (pos.y / gridSize).round() * gridSize,
      );

  // ============ Panning ============

  void startPan(LGPosition startPos) {
    _isPanning = true;
    _lastMousePosition = startPos;
  }

  void updatePan(LGPosition delta) {
    if (!_isPanning) return;
    pan(delta.x, delta.y);
  }

  void endPan() {
    _isPanning = false;
  }

  // ============ Hit Testing ============

  LGNode? getNodeAtPosition(LGPosition canvasPos) {
    // Iterate in reverse to get topmost node first
    for (int i = graph.nodes.length - 1; i >= 0; i--) {
      final node = graph.nodes[i];
      final nodeRect = LGRect.fromPositionAndSize(node.position, node.size);
      if (nodeRect.containsPoint(canvasPos)) {
        return node;
      }
    }
    return null;
  }

  (LGNode, int, SlotDirection)? getSlotAtPosition(LGPosition canvasPos) {
    for (final node in graph.nodes) {
      // Check inputs
      for (int i = 0; i < node.inputs.length; i++) {
        final slotPos = _getSlotPosition(node, i, SlotDirection.input);
        if ((slotPos - canvasPos).magnitude < 10) {
          return (node, i, SlotDirection.input);
        }
      }

      // Check outputs
      for (int i = 0; i < node.outputs.length; i++) {
        final slotPos = _getSlotPosition(node, i, SlotDirection.output);
        if ((slotPos - canvasPos).magnitude < 10) {
          return (node, i, SlotDirection.output);
        }
      }
    }
    return null;
  }

  LGLink? getLinkAtPosition(LGPosition canvasPos) {
    // Simple distance check to link center
    for (final link in graph.links.values) {
      final originNode = graph.getNodeById(link.originId);
      final targetNode = graph.getNodeById(link.targetId);
      if (originNode == null || targetNode == null) continue;

      final startPos = _getSlotPosition(originNode, link.originSlot, SlotDirection.output);
      final endPos = _getSlotPosition(targetNode, link.targetSlot, SlotDirection.input);
      final center = startPos.lerp(endPos, 0.5);

      if ((center - canvasPos).magnitude < 15) {
        return link;
      }
    }
    return null;
  }

  // ============ Actions ============

  void deleteSelected() {
    if (readOnly) return;

    // Delete selected links
    for (final linkId in [..._selectedLinkIds]) {
      graph.disconnect(linkId);
    }

    // Delete selected nodes
    for (final nodeId in [..._selectedNodeIds]) {
      final node = graph.getNodeById(nodeId);
      if (node != null) graph.remove(node);
    }

    _selectedNodeIds.clear();
    _selectedLinkIds.clear();
    _markDirty();
  }

  void duplicateSelected() {
    if (readOnly) return;

    final newNodes = <LGNode>[];
    final idMap = <int, int>{};

    // Clone nodes
    for (final nodeId in _selectedNodeIds) {
      final node = graph.getNodeById(nodeId);
      if (node == null) continue;

      final clone = node.clone();
      clone.position = node.position + const LGPosition(x: 20, y: 20);
      graph.add(clone);

      idMap[node.id] = clone.id;
      newNodes.add(clone);
    }

    // Clone internal links
    for (final link in graph.links.values) {
      if (idMap.containsKey(link.originId) && idMap.containsKey(link.targetId)) {
        graph.connect(
          idMap[link.originId]!,
          link.originSlot,
          idMap[link.targetId]!,
          link.targetSlot,
        );
      }
    }

    // Select new nodes
    deselectAll();
    selectNodes(newNodes.map((n) => n.id).toList());
  }

  // ============ Dirty State ============

  void _markDirty({bool background = false}) {
    _dirtyCanvas = true;
    if (background) _dirtyBackground = true;
    notifyListeners();
  }

  void clearDirty() {
    _dirtyCanvas = false;
    _dirtyBackground = false;
  }

  void _onGraphChanged() {
    _markDirty(background: true);
  }

  @override
  void dispose() {
    graph.removeListener(_onGraphChanged);
    super.dispose();
  }
}
