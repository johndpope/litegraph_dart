// ComfyUI-style example using XYFlow for polished node graph UI
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xyflow_flutter/xyflow_flutter.dart' hide Transform;

/// ComfyUI-style dark node graph for Stable Diffusion workflows.
///
/// Features a dark theme with colored node headers, dot grid background,
/// context menus, execution visualization, and various SD node types.
class ComfyXYFlowExample extends StatefulWidget {
  const ComfyXYFlowExample({super.key});

  @override
  State<ComfyXYFlowExample> createState() => _ComfyXYFlowExampleState();
}

class _ComfyXYFlowExampleState extends State<ComfyXYFlowExample>
    with TickerProviderStateMixin {
  late List<Node<ComfyNodeData>> _nodes;
  late List<Edge<void>> _edges;
  XYFlowController<ComfyNodeData, void>? _controller;

  // Animation state for execution visualization
  AnimationController? _playController;
  String? _activeNodeId;
  String? _activeEdgeId;
  bool _isExecuting = false;
  List<String> _executionPath = [];
  int _currentPathIndex = 0;

  // Context menu state
  OverlayEntry? _contextMenuOverlay;

  @override
  void initState() {
    super.initState();
    _initializeWorkflow();
    if (kIsWeb) {
      BrowserContextMenu.disableContextMenu();
    }
  }

  @override
  void dispose() {
    _playController?.dispose();
    _hideContextMenu();
    if (kIsWeb) {
      BrowserContextMenu.enableContextMenu();
    }
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Context Menu
  // ══════════════════════════════════════════════════════════════════════════

  void _hideContextMenu() {
    _contextMenuOverlay?.remove();
    _contextMenuOverlay = null;
  }

  void _showCanvasContextMenu(Offset globalPosition, Offset flowPosition) {
    _hideContextMenu();

    _contextMenuOverlay = OverlayEntry(
      builder: (context) => _ContextMenuOverlay(
        position: globalPosition,
        onDismiss: _hideContextMenu,
        items: [
          _ContextMenuItem(
            icon: Icons.download,
            label: 'Load Checkpoint',
            color: ComfyStyle.loadersColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.checkpoint, flowPosition);
            },
          ),
          _ContextMenuItem(
            icon: Icons.text_fields,
            label: 'CLIP Text Encode',
            color: ComfyStyle.conditioningColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.clipEncode, flowPosition);
            },
          ),
          _ContextMenuItem(
            icon: Icons.grid_4x4,
            label: 'Empty Latent',
            color: ComfyStyle.latentColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.emptyLatent, flowPosition);
            },
          ),
          _ContextMenuDivider(),
          _ContextMenuItem(
            icon: Icons.shuffle,
            label: 'KSampler',
            color: ComfyStyle.samplingColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.ksampler, flowPosition);
            },
          ),
          _ContextMenuItem(
            icon: Icons.transform,
            label: 'VAE Decode',
            color: ComfyStyle.latentColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.vaeDecode, flowPosition);
            },
          ),
          _ContextMenuDivider(),
          _ContextMenuItem(
            icon: Icons.save_alt,
            label: 'Save Image',
            color: ComfyStyle.imageColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.saveImage, flowPosition);
            },
          ),
          _ContextMenuItem(
            icon: Icons.image,
            label: 'Preview Image',
            color: ComfyStyle.imageColor,
            onTap: () {
              _hideContextMenu();
              _addNode(ComfyNodeType.previewImage, flowPosition);
            },
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_contextMenuOverlay!);
  }

  void _showNodeContextMenu(Offset globalPosition, String nodeId) {
    _hideContextMenu();

    _contextMenuOverlay = OverlayEntry(
      builder: (context) => _ContextMenuOverlay(
        position: globalPosition,
        onDismiss: _hideContextMenu,
        items: [
          _ContextMenuItem(
            icon: Icons.edit,
            label: 'Edit Properties',
            color: const Color(0xFF5B9BD5),
            onTap: () {
              _hideContextMenu();
              _showNodeEditDialog(nodeId);
            },
          ),
          _ContextMenuItem(
            icon: Icons.copy,
            label: 'Duplicate',
            color: const Color(0xFF9E9E9E),
            onTap: () {
              _hideContextMenu();
              _duplicateNode(nodeId);
            },
          ),
          _ContextMenuDivider(),
          _ContextMenuItem(
            icon: Icons.visibility_off,
            label: 'Bypass',
            color: const Color(0xFFFF9800),
            onTap: () {
              _hideContextMenu();
              _toggleBypass(nodeId);
            },
          ),
          _ContextMenuItem(
            icon: Icons.delete_outline,
            label: 'Delete',
            color: const Color(0xFFF44336),
            onTap: () {
              _hideContextMenu();
              _deleteNode(nodeId);
            },
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_contextMenuOverlay!);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Node Operations
  // ══════════════════════════════════════════════════════════════════════════

  void _addNode(ComfyNodeType type, Offset position) {
    final id = '${type.name}-${DateTime.now().millisecondsSinceEpoch}';
    final newNode = Node<ComfyNodeData>(
      id: id,
      type: type.name,
      position: XYPosition(x: position.dx, y: position.dy),
      data: ComfyNodeData.forType(type),
      sourcePosition: Position.right,
      targetPosition: Position.left,
    );

    setState(() {
      _nodes = [..._nodes, newNode];
    });
  }

  void _duplicateNode(String nodeId) {
    final node = _nodes.firstWhere((n) => n.id == nodeId);
    final newId = '${node.id}-copy-${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _nodes = [
        ..._nodes,
        Node<ComfyNodeData>(
          id: newId,
          type: node.type,
          position: XYPosition(
            x: node.position.x + 50,
            y: node.position.y + 50,
          ),
          data: node.data.copyWith(title: '${node.data.title} (copy)'),
          sourcePosition: node.sourcePosition,
          targetPosition: node.targetPosition,
        ),
      ];
    });
  }

  void _toggleBypass(String nodeId) {
    final index = _nodes.indexWhere((n) => n.id == nodeId);
    if (index == -1) return;

    setState(() {
      final node = _nodes[index];
      _nodes[index] = node.copyWith(
        data: node.data.copyWith(bypassed: !node.data.bypassed),
      );
    });
  }

  void _deleteNode(String nodeId) {
    setState(() {
      _nodes = _nodes.where((n) => n.id != nodeId).toList();
      _edges = _edges
          .where((e) => e.source != nodeId && e.target != nodeId)
          .toList();
    });
  }

  void _showNodeEditDialog(String nodeId) {
    final node = _nodes.firstWhere((n) => n.id == nodeId);

    showDialog(
      context: context,
      builder: (ctx) => _NodeEditDialog(
        node: node,
        onSave: (newData) {
          final index = _nodes.indexWhere((n) => n.id == nodeId);
          if (index != -1) {
            setState(() {
              _nodes[index] = node.copyWith(data: newData);
            });
          }
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Execution Visualization
  // ══════════════════════════════════════════════════════════════════════════

  void _queuePrompt() {
    if (_isExecuting) {
      _stopExecution();
      return;
    }

    // Build execution path based on the graph topology
    _executionPath = _buildExecutionPath();
    if (_executionPath.isEmpty) return;

    _currentPathIndex = 0;
    _isExecuting = true;

    _playController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _playController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _advanceExecution();
      }
    });

    final firstItem = _executionPath[0];
    setState(() {
      _activeNodeId = firstItem.startsWith('e-') ? null : firstItem;
      _activeEdgeId = firstItem.startsWith('e-') ? firstItem : null;
    });

    if (!firstItem.startsWith('e-')) {
      _focusOnNode(firstItem);
    }

    _playController!.forward();
  }

  List<String> _buildExecutionPath() {
    // Simple execution order based on node positions (left to right)
    final sortedNodes = List<Node<ComfyNodeData>>.from(_nodes)
      ..sort((a, b) => a.position.x.compareTo(b.position.x));

    final path = <String>[];
    for (int i = 0; i < sortedNodes.length; i++) {
      final node = sortedNodes[i];
      if (node.data.bypassed) continue;

      path.add(node.id);

      // Find outgoing edges
      final outgoingEdges =
          _edges.where((e) => e.source == node.id).toList();
      for (final edge in outgoingEdges) {
        path.add(edge.id);
      }
    }
    return path;
  }

  void _advanceExecution() {
    if (!_isExecuting) return;

    _currentPathIndex++;
    if (_currentPathIndex >= _executionPath.length) {
      _stopExecution();
      return;
    }

    final currentItem = _executionPath[_currentPathIndex];
    setState(() {
      if (currentItem.startsWith('e-')) {
        _activeEdgeId = currentItem;
        _activeNodeId = null;
      } else {
        _activeNodeId = currentItem;
        _activeEdgeId = null;
        _focusOnNode(currentItem);
      }
    });

    _playController!.reset();
    _playController!.forward();
  }

  void _stopExecution() {
    _isExecuting = false;
    _playController?.stop();
    _playController?.dispose();
    _playController = null;
    setState(() {
      _activeNodeId = null;
      _activeEdgeId = null;
    });
  }

  void _focusOnNode(String nodeId) {
    final node = _nodes.firstWhere((n) => n.id == nodeId);
    _controller?.setCenter(
      node.position.x + 100,
      node.position.y + 60,
      zoom: 1.0,
      duration: const Duration(milliseconds: 300),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Workflow Initialization
  // ══════════════════════════════════════════════════════════════════════════

  void _initializeWorkflow() {
    _nodes = [
      // Checkpoint Loader
      Node<ComfyNodeData>(
        id: 'checkpoint',
        type: 'checkpoint',
        position: XYPosition(x: 50, y: 150),
        data: ComfyNodeData(
          title: 'Load Checkpoint',
          nodeType: ComfyNodeType.checkpoint,
          inputs: [],
          outputs: [
            ComfySlot(name: 'MODEL', type: ComfySlotKind.model),
            ComfySlot(name: 'CLIP', type: ComfySlotKind.clip),
            ComfySlot(name: 'VAE', type: ComfySlotKind.vae),
          ],
          properties: {'ckpt_name': 'v1-5-pruned.safetensors'},
        ),
        sourcePosition: Position.right,
      ),

      // Positive Prompt
      Node<ComfyNodeData>(
        id: 'positive',
        type: 'clipEncode',
        position: XYPosition(x: 350, y: 50),
        data: ComfyNodeData(
          title: 'CLIP Text Encode (Positive)',
          nodeType: ComfyNodeType.clipEncode,
          inputs: [ComfySlot(name: 'clip', type: ComfySlotKind.clip)],
          outputs: [
            ComfySlot(name: 'CONDITIONING', type: ComfySlotKind.conditioning)
          ],
          properties: {
            'text': 'beautiful landscape, mountains, sunset, 4k, masterpiece'
          },
        ),
        sourcePosition: Position.right,
        targetPosition: Position.left,
      ),

      // Negative Prompt
      Node<ComfyNodeData>(
        id: 'negative',
        type: 'clipEncode',
        position: XYPosition(x: 350, y: 220),
        data: ComfyNodeData(
          title: 'CLIP Text Encode (Negative)',
          nodeType: ComfyNodeType.clipEncode,
          inputs: [ComfySlot(name: 'clip', type: ComfySlotKind.clip)],
          outputs: [
            ComfySlot(name: 'CONDITIONING', type: ComfySlotKind.conditioning)
          ],
          properties: {'text': 'ugly, blurry, low quality, text, watermark'},
        ),
        sourcePosition: Position.right,
        targetPosition: Position.left,
      ),

      // Empty Latent
      Node<ComfyNodeData>(
        id: 'latent',
        type: 'emptyLatent',
        position: XYPosition(x: 350, y: 390),
        data: ComfyNodeData(
          title: 'Empty Latent Image',
          nodeType: ComfyNodeType.emptyLatent,
          inputs: [],
          outputs: [ComfySlot(name: 'LATENT', type: ComfySlotKind.latent)],
          properties: {'width': 512, 'height': 512, 'batch_size': 1},
        ),
        sourcePosition: Position.right,
      ),

      // KSampler
      Node<ComfyNodeData>(
        id: 'sampler',
        type: 'ksampler',
        position: XYPosition(x: 680, y: 120),
        data: ComfyNodeData(
          title: 'KSampler',
          nodeType: ComfyNodeType.ksampler,
          inputs: [
            ComfySlot(name: 'model', type: ComfySlotKind.model),
            ComfySlot(name: 'positive', type: ComfySlotKind.conditioning),
            ComfySlot(name: 'negative', type: ComfySlotKind.conditioning),
            ComfySlot(name: 'latent_image', type: ComfySlotKind.latent),
          ],
          outputs: [ComfySlot(name: 'LATENT', type: ComfySlotKind.latent)],
          properties: {
            'seed': 42,
            'steps': 20,
            'cfg': 7.5,
            'sampler_name': 'euler',
            'scheduler': 'normal',
            'denoise': 1.0,
          },
        ),
        sourcePosition: Position.right,
        targetPosition: Position.left,
      ),

      // VAE Decode
      Node<ComfyNodeData>(
        id: 'decode',
        type: 'vaeDecode',
        position: XYPosition(x: 980, y: 180),
        data: ComfyNodeData(
          title: 'VAE Decode',
          nodeType: ComfyNodeType.vaeDecode,
          inputs: [
            ComfySlot(name: 'samples', type: ComfySlotKind.latent),
            ComfySlot(name: 'vae', type: ComfySlotKind.vae),
          ],
          outputs: [ComfySlot(name: 'IMAGE', type: ComfySlotKind.image)],
          properties: {},
        ),
        sourcePosition: Position.right,
        targetPosition: Position.left,
      ),

      // Save Image
      Node<ComfyNodeData>(
        id: 'save',
        type: 'saveImage',
        position: XYPosition(x: 1220, y: 180),
        data: ComfyNodeData(
          title: 'Save Image',
          nodeType: ComfyNodeType.saveImage,
          inputs: [ComfySlot(name: 'images', type: ComfySlotKind.image)],
          outputs: [],
          properties: {'filename_prefix': 'ComfyUI'},
        ),
        targetPosition: Position.left,
      ),
    ];

    _edges = [
      // Checkpoint -> CLIP nodes
      Edge<void>(id: 'e-ckpt-pos', source: 'checkpoint', target: 'positive', sourceHandle: '1'),
      Edge<void>(id: 'e-ckpt-neg', source: 'checkpoint', target: 'negative', sourceHandle: '1'),
      // Checkpoint -> VAE Decode
      Edge<void>(id: 'e-ckpt-vae', source: 'checkpoint', target: 'decode', sourceHandle: '2', targetHandle: '1'),
      // Checkpoint -> Sampler
      Edge<void>(id: 'e-ckpt-samp', source: 'checkpoint', target: 'sampler', sourceHandle: '0'),
      // Prompts -> Sampler
      Edge<void>(id: 'e-pos-samp', source: 'positive', target: 'sampler', targetHandle: '1'),
      Edge<void>(id: 'e-neg-samp', source: 'negative', target: 'sampler', targetHandle: '2'),
      // Latent -> Sampler
      Edge<void>(id: 'e-lat-samp', source: 'latent', target: 'sampler', targetHandle: '3'),
      // Sampler -> Decode
      Edge<void>(id: 'e-samp-dec', source: 'sampler', target: 'decode'),
      // Decode -> Save
      Edge<void>(id: 'e-dec-save', source: 'decode', target: 'save'),
    ];
  }

  void _resetWorkflow() {
    _stopExecution();
    setState(() {
      _initializeWorkflow();
    });
  }

  void _onNodesChange(List<NodeChange> changes) {
    setState(() {
      _nodes = applyNodeChanges(changes, _nodes);
    });
  }

  void _onEdgesChange(List<EdgeChange> changes) {
    setState(() {
      _edges = applyEdgeChanges(changes, _edges);
    });
  }

  void _onConnect(Connection connection) {
    final exists = _edges.any((e) =>
        e.source == connection.source &&
        e.target == connection.target &&
        e.sourceHandle == connection.sourceHandle &&
        e.targetHandle == connection.targetHandle);
    if (exists) return;
    if (connection.source == connection.target) return;

    setState(() {
      _edges = [
        ..._edges,
        Edge<void>(
          id: 'e-${connection.source}-${connection.target}-${DateTime.now().millisecondsSinceEpoch}',
          source: connection.source,
          target: connection.target,
          sourceHandle: connection.sourceHandle,
          targetHandle: connection.targetHandle,
        ),
      ];
    });
  }

  List<Edge<void>> _getStyledEdges() {
    return _edges.map((edge) {
      final isActive = _activeEdgeId == edge.id;
      if (isActive) {
        return Edge<void>(
          id: edge.id,
          source: edge.source,
          target: edge.target,
          sourceHandle: edge.sourceHandle,
          targetHandle: edge.targetHandle,
          animated: true,
          style: {'stroke': 0xFF4CAF50, 'strokeWidth': 3.0},
        );
      }
      return edge;
    }).toList();
  }

  void _onCanvasSecondaryTap(TapDownDetails details) {
    final flowPos =
        _controller?.screenToFlow(details.localPosition) ?? details.localPosition;
    _showCanvasContextMenu(details.globalPosition, flowPos);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      appBar: _buildAppBar(),
      body: Listener(
        onPointerDown: (event) {
          if (_contextMenuOverlay != null) {
            _hideContextMenu();
          }
          if (event.buttons == kSecondaryMouseButton) {
            _onCanvasSecondaryTap(
                TapDownDetails(globalPosition: event.position));
          }
        },
        child: XYFlow<ComfyNodeData, void>(
          nodes: _nodes,
          edges: _getStyledEdges(),
          onNodesChange: _onNodesChange,
          onEdgesChange: _onEdgesChange,
          onConnect: _onConnect,
          onInit: (controller) => _controller = controller,
          connectionLineType: ConnectionLineType.smoothStep,
          nodeTypes: {
            'checkpoint': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
            'clipEncode': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
            'emptyLatent': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
            'ksampler': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
            'vaeDecode': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
            'saveImage': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
            'previewImage': (props) => _ComfyNode(
                  props: props,
                  isActive: _activeNodeId == props.id,
                  onSecondaryTap: (pos) => _showNodeContextMenu(pos, props.id),
                  onDoubleTap: () => _showNodeEditDialog(props.id),
                ),
          },
          fitView: true,
          fitViewOnResize: true,
          fitViewOptions: const FitViewOptions(padding: EdgeInsets.all(80)),
          minZoom: 0.2,
          maxZoom: 2.0,
          panOnDrag: false,
          panOnScroll: true,
          zoomOnScroll: false,
          children: const [
            _ComfyBackground(),
            Controls(
              backgroundColor: Color(0xFF2D2D2D),
              iconColor: Color(0xFFAAAAAA),
              disabledIconColor: Color(0xFF555555),
              dividerColor: Color(0xFF404040),
              borderColor: Color(0xFF404040),
            ),
            MiniMap(
              backgroundColor: Color(0xFF252525),
              maskColor: Color(0x40FFFFFF),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'ComfyUI',
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontWeight: FontWeight.w600,
          color: Color(0xFFE0E0E0),
        ),
      ),
      backgroundColor: const Color(0xFF2D2D2D),
      elevation: 0,
      iconTheme: const IconThemeData(color: Color(0xFFE0E0E0)),
      actions: [
        // Queue Prompt button
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: _isExecuting
                ? const Color(0xFFFF5722).withValues(alpha: 0.2)
                : const Color(0xFF4CAF50).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: IconButton(
            icon: Icon(
              _isExecuting ? Icons.stop : Icons.play_arrow,
              size: 22,
              color: _isExecuting
                  ? const Color(0xFFFF5722)
                  : const Color(0xFF4CAF50),
            ),
            onPressed: _queuePrompt,
            tooltip: _isExecuting ? 'Stop' : 'Queue Prompt',
          ),
        ),
        const SizedBox(width: 8),
        _ToolbarButton(
          icon: Icons.add_box_outlined,
          tooltip: 'Add Node',
          onPressed: () {
            // Get viewport and calculate a good position for new node
            final viewport = _controller?.getViewport();
            final centerX = viewport != null ? -viewport.x / viewport.zoom + 200 : 200.0;
            final centerY = viewport != null ? -viewport.y / viewport.zoom + 200 : 200.0;
            _showCanvasContextMenu(
              Offset(MediaQuery.of(context).size.width / 2, 100),
              Offset(centerX, centerY),
            );
          },
        ),
        _ToolbarButton(
          icon: Icons.refresh,
          tooltip: 'Reset Workflow',
          onPressed: _resetWorkflow,
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

// ============================================================================
// Data Models
// ============================================================================

enum ComfyNodeType {
  checkpoint,
  clipEncode,
  emptyLatent,
  ksampler,
  vaeDecode,
  saveImage,
  previewImage,
  loraLoader,
  vaeLoader,
}

enum ComfySlotKind {
  model(Color(0xFFB39DDB)),
  clip(Color(0xFFFFD54F)),
  vae(Color(0xFFFF8A80)),
  conditioning(Color(0xFFFFAB40)),
  latent(Color(0xFFFF80AB)),
  image(Color(0xFF64B5F6)),
  mask(Color(0xFFFFFFFF)),
  any(Color(0xFF666666));

  const ComfySlotKind(this.color);
  final Color color;
}

class ComfySlot {
  final String name;
  final ComfySlotKind type;

  const ComfySlot({required this.name, required this.type});
}

class ComfyNodeData {
  final String title;
  final ComfyNodeType nodeType;
  final List<ComfySlot> inputs;
  final List<ComfySlot> outputs;
  final Map<String, dynamic> properties;
  final bool bypassed;

  const ComfyNodeData({
    required this.title,
    required this.nodeType,
    required this.inputs,
    required this.outputs,
    this.properties = const {},
    this.bypassed = false,
  });

  ComfyNodeData copyWith({
    String? title,
    ComfyNodeType? nodeType,
    List<ComfySlot>? inputs,
    List<ComfySlot>? outputs,
    Map<String, dynamic>? properties,
    bool? bypassed,
  }) {
    return ComfyNodeData(
      title: title ?? this.title,
      nodeType: nodeType ?? this.nodeType,
      inputs: inputs ?? this.inputs,
      outputs: outputs ?? this.outputs,
      properties: properties ?? this.properties,
      bypassed: bypassed ?? this.bypassed,
    );
  }

  static ComfyNodeData forType(ComfyNodeType type) {
    switch (type) {
      case ComfyNodeType.checkpoint:
        return ComfyNodeData(
          title: 'Load Checkpoint',
          nodeType: type,
          inputs: [],
          outputs: [
            ComfySlot(name: 'MODEL', type: ComfySlotKind.model),
            ComfySlot(name: 'CLIP', type: ComfySlotKind.clip),
            ComfySlot(name: 'VAE', type: ComfySlotKind.vae),
          ],
          properties: {'ckpt_name': 'v1-5-pruned.safetensors'},
        );
      case ComfyNodeType.clipEncode:
        return ComfyNodeData(
          title: 'CLIP Text Encode',
          nodeType: type,
          inputs: [ComfySlot(name: 'clip', type: ComfySlotKind.clip)],
          outputs: [
            ComfySlot(name: 'CONDITIONING', type: ComfySlotKind.conditioning)
          ],
          properties: {'text': 'Enter prompt here...'},
        );
      case ComfyNodeType.emptyLatent:
        return ComfyNodeData(
          title: 'Empty Latent Image',
          nodeType: type,
          inputs: [],
          outputs: [ComfySlot(name: 'LATENT', type: ComfySlotKind.latent)],
          properties: {'width': 512, 'height': 512, 'batch_size': 1},
        );
      case ComfyNodeType.ksampler:
        return ComfyNodeData(
          title: 'KSampler',
          nodeType: type,
          inputs: [
            ComfySlot(name: 'model', type: ComfySlotKind.model),
            ComfySlot(name: 'positive', type: ComfySlotKind.conditioning),
            ComfySlot(name: 'negative', type: ComfySlotKind.conditioning),
            ComfySlot(name: 'latent_image', type: ComfySlotKind.latent),
          ],
          outputs: [ComfySlot(name: 'LATENT', type: ComfySlotKind.latent)],
          properties: {
            'seed': 0,
            'steps': 20,
            'cfg': 7.5,
            'sampler_name': 'euler',
            'scheduler': 'normal',
            'denoise': 1.0,
          },
        );
      case ComfyNodeType.vaeDecode:
        return ComfyNodeData(
          title: 'VAE Decode',
          nodeType: type,
          inputs: [
            ComfySlot(name: 'samples', type: ComfySlotKind.latent),
            ComfySlot(name: 'vae', type: ComfySlotKind.vae),
          ],
          outputs: [ComfySlot(name: 'IMAGE', type: ComfySlotKind.image)],
        );
      case ComfyNodeType.saveImage:
        return ComfyNodeData(
          title: 'Save Image',
          nodeType: type,
          inputs: [ComfySlot(name: 'images', type: ComfySlotKind.image)],
          outputs: [],
          properties: {'filename_prefix': 'ComfyUI'},
        );
      case ComfyNodeType.previewImage:
        return ComfyNodeData(
          title: 'Preview Image',
          nodeType: type,
          inputs: [ComfySlot(name: 'images', type: ComfySlotKind.image)],
          outputs: [],
        );
      default:
        return ComfyNodeData(
          title: 'Unknown',
          nodeType: type,
          inputs: [],
          outputs: [],
        );
    }
  }
}

// ============================================================================
// Style Constants
// ============================================================================

class ComfyStyle {
  ComfyStyle._();

  static const nodeBackground = Color(0xFF2D2D2D);
  static const nodeBorder = Color(0xFF3D3D3D);
  static const nodeSelectedBorder = Color(0xFF5B9BD5);
  static const textPrimary = Color(0xFFE0E0E0);
  static const textSecondary = Color(0xFF9E9E9E);
  static const handleSize = 12.0;
  static const borderRadius = 8.0;

  // Category colors
  static const loadersColor = Color(0xFF4E6F4E);
  static const samplingColor = Color(0xFF7D5A3C);
  static const conditioningColor = Color(0xFF8B5A8B);
  static const latentColor = Color(0xFF5A5A8B);
  static const imageColor = Color(0xFF5A8B8B);
  static const activeColor = Color(0xFF4CAF50);

  static Color colorForType(ComfyNodeType type) {
    switch (type) {
      case ComfyNodeType.checkpoint:
      case ComfyNodeType.loraLoader:
      case ComfyNodeType.vaeLoader:
        return loadersColor;
      case ComfyNodeType.ksampler:
        return samplingColor;
      case ComfyNodeType.clipEncode:
        return conditioningColor;
      case ComfyNodeType.emptyLatent:
      case ComfyNodeType.vaeDecode:
        return latentColor;
      case ComfyNodeType.saveImage:
      case ComfyNodeType.previewImage:
        return imageColor;
    }
  }

  static IconData iconForType(ComfyNodeType type) {
    switch (type) {
      case ComfyNodeType.checkpoint:
        return Icons.download;
      case ComfyNodeType.clipEncode:
        return Icons.text_fields;
      case ComfyNodeType.emptyLatent:
        return Icons.grid_4x4;
      case ComfyNodeType.ksampler:
        return Icons.shuffle;
      case ComfyNodeType.vaeDecode:
        return Icons.transform;
      case ComfyNodeType.saveImage:
        return Icons.save_alt;
      case ComfyNodeType.previewImage:
        return Icons.image;
      case ComfyNodeType.loraLoader:
        return Icons.extension;
      case ComfyNodeType.vaeLoader:
        return Icons.memory;
    }
  }
}

// ============================================================================
// ComfyUI Background
// ============================================================================

class _ComfyBackground extends Background {
  const _ComfyBackground()
      : super(
          variant: BackgroundVariant.dots,
          gap: 20,
          size: 1.5,
          color: const Color(0xFF3A3A3A),
        );
}

// ============================================================================
// ComfyUI Node Widget
// ============================================================================

class _ComfyNode extends StatelessWidget {
  const _ComfyNode({
    required this.props,
    this.isActive = false,
    this.onSecondaryTap,
    this.onDoubleTap,
  });

  final NodeProps<ComfyNodeData> props;
  final bool isActive;
  final void Function(Offset globalPosition)? onSecondaryTap;
  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final data = props.data;
    final headerColor = ComfyStyle.colorForType(data.nodeType);
    final isBypassed = data.bypassed;

    return GestureDetector(
      onDoubleTap: onDoubleTap,
      onSecondaryTapDown: (details) =>
          onSecondaryTap?.call(details.globalPosition),
      child: Opacity(
        opacity: isBypassed ? 0.5 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: _calculateWidth(data),
          decoration: BoxDecoration(
            color: ComfyStyle.nodeBackground,
            borderRadius: BorderRadius.circular(ComfyStyle.borderRadius),
            border: Border.all(
              color: isActive
                  ? ComfyStyle.activeColor
                  : props.selected
                      ? ComfyStyle.nodeSelectedBorder
                      : ComfyStyle.nodeBorder,
              width: (isActive || props.selected) ? 2.0 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
              if (isActive)
                BoxShadow(
                  color: ComfyStyle.activeColor.withValues(alpha:0.6),
                  blurRadius: 20,
                  spreadRadius: 3,
                ),
              if (props.selected && !isActive)
                BoxShadow(
                  color: headerColor.withValues(alpha:0.3),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              _buildHeader(data, headerColor),
              // Slots
              _buildSlots(data),
              // Properties preview
              if (data.properties.isNotEmpty) _buildProperties(data),
              // Handle bar
              _buildHandleBar(data, headerColor),
            ],
          ),
        ),
      ),
    );
  }

  double _calculateWidth(ComfyNodeData data) {
    // Base width on content
    if (data.nodeType == ComfyNodeType.ksampler) return 220;
    if (data.nodeType == ComfyNodeType.clipEncode) return 240;
    if (data.nodeType == ComfyNodeType.checkpoint) return 200;
    return 180;
  }

  Widget _buildHeader(ComfyNodeData data, Color headerColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: headerColor.withValues(alpha:0.15),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ComfyStyle.borderRadius - 1),
        ),
        border: Border(
          bottom: BorderSide(
            color: headerColor.withValues(alpha:0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Color indicator dot
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: headerColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: headerColor.withValues(alpha:0.5),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              data.title,
              style: const TextStyle(
                color: ComfyStyle.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFamily: 'JetBrains Mono',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            ComfyStyle.iconForType(data.nodeType),
            color: headerColor.withValues(alpha:0.6),
            size: 14,
          ),
        ],
      ),
    );
  }

  Widget _buildSlots(ComfyNodeData data) {
    if (data.inputs.isEmpty && data.outputs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Inputs
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.inputs.asMap().entries.map((entry) {
                final slot = entry.value;
                final index = entry.key;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HandleWidget(
                        type: HandleType.target,
                        position: Position.left,
                        id: index.toString(),
                        style: HandleStyle(
                          size: 10,
                          color: slot.type.color,
                          hoverColor: slot.type.color,
                          activeColor: ComfyStyle.activeColor,
                          borderColor: const Color(0xFF1A1A1A),
                          borderWidth: 2,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        slot.name,
                        style: TextStyle(
                          color: slot.type.color,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          // Outputs
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.outputs.asMap().entries.map((entry) {
                final slot = entry.value;
                final index = entry.key;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        slot.name,
                        style: TextStyle(
                          color: slot.type.color,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      HandleWidget(
                        type: HandleType.source,
                        position: Position.right,
                        id: index.toString(),
                        style: HandleStyle(
                          size: 10,
                          color: slot.type.color,
                          hoverColor: slot.type.color,
                          activeColor: ComfyStyle.activeColor,
                          borderColor: const Color(0xFF1A1A1A),
                          borderWidth: 2,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProperties(ComfyNodeData data) {
    // Show a compact preview of key properties
    final previewProps = <String, dynamic>{};
    if (data.properties.containsKey('text')) {
      previewProps['text'] = data.properties['text'];
    }
    if (data.properties.containsKey('steps')) {
      previewProps['steps'] = data.properties['steps'];
    }
    if (data.properties.containsKey('cfg')) {
      previewProps['cfg'] = data.properties['cfg'];
    }
    if (data.properties.containsKey('ckpt_name')) {
      previewProps['ckpt'] = data.properties['ckpt_name'];
    }
    if (data.properties.containsKey('width') &&
        data.properties.containsKey('height')) {
      previewProps['size'] =
          '${data.properties['width']}x${data.properties['height']}';
    }

    if (previewProps.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(
        children: previewProps.entries.take(3).map((e) {
          String value = e.value.toString();
          if (value.length > 25) {
            value = '${value.substring(0, 25)}...';
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    e.key,
                    style: const TextStyle(
                      color: ComfyStyle.textSecondary,
                      fontSize: 9,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      value,
                      style: const TextStyle(
                        color: ComfyStyle.textPrimary,
                        fontSize: 9,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHandleBar(ComfyNodeData data, Color headerColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xFF252525),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(ComfyStyle.borderRadius - 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (data.inputs.isNotEmpty)
            Text(
              'IN',
              style: TextStyle(
                color: ComfyStyle.textSecondary.withValues(alpha:0.6),
                fontSize: 9,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            )
          else
            const SizedBox(width: 20),
          if (data.outputs.isNotEmpty)
            Text(
              'OUT',
              style: TextStyle(
                color: ComfyStyle.textSecondary.withValues(alpha:0.6),
                fontSize: 9,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            )
          else
            const SizedBox(width: 20),
        ],
      ),
    );
  }
}

// ============================================================================
// Toolbar Button
// ============================================================================

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        icon: Icon(icon, size: 20),
        onPressed: onPressed,
        color: const Color(0xFF9E9E9E),
        hoverColor: const Color(0xFF3D3D3D),
      ),
    );
  }
}

// ============================================================================
// Node Edit Dialog
// ============================================================================

class _NodeEditDialog extends StatefulWidget {
  const _NodeEditDialog({
    required this.node,
    required this.onSave,
  });

  final Node<ComfyNodeData> node;
  final void Function(ComfyNodeData) onSave;

  @override
  State<_NodeEditDialog> createState() => _NodeEditDialogState();
}

class _NodeEditDialogState extends State<_NodeEditDialog> {
  late Map<String, dynamic> _properties;
  late TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _properties = Map<String, dynamic>.from(widget.node.data.properties);
    _titleController = TextEditingController(text: widget.node.data.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF2D2D2D),
      title: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: ComfyStyle.colorForType(widget.node.data.nodeType),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Edit ${widget.node.data.title}',
            style: const TextStyle(
              color: Color(0xFFE0E0E0),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildField('Title', _titleController),
              const SizedBox(height: 16),
              ..._properties.entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildPropertyField(e.key, e.value),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel',
              style: TextStyle(color: Color(0xFF9E9E9E))),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final newData = widget.node.data.copyWith(
              title: _titleController.text,
              properties: _properties,
            );
            widget.onSave(newData);
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _buildField(String label, TextEditingController controller,
      {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF9E9E9E),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: Color(0xFFE0E0E0), fontSize: 13),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF1E1E1E),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF3D3D3D)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF3D3D3D)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF5B9BD5)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildPropertyField(String key, dynamic value) {
    if (value is String) {
      final isMultiline = key == 'text';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            key,
            style: const TextStyle(
              color: Color(0xFF9E9E9E),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: TextEditingController(text: value),
            maxLines: isMultiline ? 3 : 1,
            style: const TextStyle(color: Color(0xFFE0E0E0), fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Color(0xFF3D3D3D)),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (v) => _properties[key] = v,
          ),
        ],
      );
    } else if (value is num) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            key,
            style: const TextStyle(
              color: Color(0xFF9E9E9E),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: TextEditingController(text: value.toString()),
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Color(0xFFE0E0E0), fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: const BorderSide(color: Color(0xFF3D3D3D)),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (v) {
              final parsed = num.tryParse(v);
              if (parsed != null) _properties[key] = parsed;
            },
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

// ============================================================================
// Context Menu Widgets
// ============================================================================

abstract class _ContextMenuItemBase {
  const _ContextMenuItemBase();
}

class _ContextMenuItem extends _ContextMenuItemBase {
  const _ContextMenuItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

class _ContextMenuDivider extends _ContextMenuItemBase {
  const _ContextMenuDivider();
}

class _ContextMenuOverlay extends StatefulWidget {
  const _ContextMenuOverlay({
    required this.position,
    required this.items,
    required this.onDismiss,
  });

  final Offset position;
  final List<_ContextMenuItemBase> items;
  final VoidCallback onDismiss;

  @override
  State<_ContextMenuOverlay> createState() => _ContextMenuOverlayState();
}

class _ContextMenuOverlayState extends State<_ContextMenuOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnim = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _opacityAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    const menuWidth = 200.0;
    const menuMaxHeight = 400.0;

    double left = widget.position.dx;
    double top = widget.position.dy;

    if (left + menuWidth > screenSize.width) {
      left = screenSize.width - menuWidth - 8;
    }
    if (top + menuMaxHeight > screenSize.height) {
      top = screenSize.height - menuMaxHeight - 8;
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onDismiss,
            behavior: HitTestBehavior.opaque,
            child: Container(color: Colors.transparent),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: AnimatedBuilder(
            animation: _animController,
            builder: (context, child) => Opacity(
              opacity: _opacityAnim.value,
              child: Transform.scale(
                scale: _scaleAnim.value,
                alignment: Alignment.topLeft,
                child: child,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: menuWidth,
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D2D),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF404040)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha:0.5),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF252525),
                          border: Border(
                            bottom: BorderSide(color: Color(0xFF404040)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.menu, size: 14, color: Colors.grey[500]),
                            const SizedBox(width: 8),
                            Text(
                              'Add Node',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...widget.items.map((item) {
                        if (item is _ContextMenuDivider) {
                          return Container(
                            height: 1,
                            color: const Color(0xFF404040),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                          );
                        }
                        if (item is _ContextMenuItem) {
                          return _ContextMenuItemWidget(
                            icon: item.icon,
                            label: item.label,
                            color: item.color,
                            onTap: item.onTap,
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ContextMenuItemWidget extends StatefulWidget {
  const _ContextMenuItemWidget({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ContextMenuItemWidget> createState() => _ContextMenuItemWidgetState();
}

class _ContextMenuItemWidgetState extends State<_ContextMenuItemWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: _isHovered
              ? widget.color.withValues(alpha:0.15)
              : Colors.transparent,
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: _isHovered ? widget.color : Colors.grey[400],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: _isHovered ? Colors.white : Colors.grey[300],
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
