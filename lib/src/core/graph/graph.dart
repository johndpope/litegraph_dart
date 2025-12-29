import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../types/types.dart';

/// Graph execution status
enum LGGraphStatus {
  stopped,
  running,
}

/// Main graph container - holds nodes, links, and execution state
class LGGraph extends ChangeNotifier {
  // Identity
  int _lastNodeId = 0;
  int _lastLinkId = 0;
  int _lastGroupId = 0;
  int _version = 0;

  // Collections
  final List<LGNode> _nodes = [];
  final Map<int, LGNode> _nodesById = {};
  final Map<int, LGLink> links = {};
  final List<LGGroup> _groups = [];

  // Execution state
  LGGraphStatus status = LGGraphStatus.stopped;
  int iteration = 0;
  double globaltime = 0;
  double runningtime = 0;
  double fixedDeltaTime = 0;
  double elapsedTime = 0;
  double startTime = 0;

  // Execution order (computed)
  List<LGNode> _nodesInOrder = [];
  List<LGNode> _nodesExecutable = [];

  // Configuration
  Map<String, dynamic> config = {};
  Map<String, dynamic> extra = {};
  bool useDeferredActions = true;
  bool catchExceptions = true;

  // Execution timer
  Timer? _executionTimer;

  // Callbacks
  void Function()? onPlayEvent;
  void Function()? onStopEvent;
  void Function()? onExecuteStep;
  void Function()? onAfterExecute;
  void Function(LGNode node)? onNodeAdded;
  void Function(LGNode node)? onNodeRemoved;
  void Function(LGLink link)? onLinkAdded;
  void Function(LGLink link)? onLinkRemoved;
  void Function()? onChange;

  // Parent subgraph node (if this is a nested graph)
  LGNode? _subgraphNode;

  LGGraph();

  /// Set the parent subgraph node (for nested graphs)
  set subgraphNode(LGNode? node) => _subgraphNode = node;

  /// Get the parent subgraph node
  LGNode? get subgraphNode => _subgraphNode;

  // ============ Getters ============

  List<LGNode> get nodes => List.unmodifiable(_nodes);
  List<LGGroup> get groups => List.unmodifiable(_groups);
  int get nodeCount => _nodes.length;
  int get linkCount => links.length;
  int get version => _version;
  bool get isRunning => status == LGGraphStatus.running;

  // ============ Node Management ============

  /// Add a node to the graph
  LGNode add(LGNode node) {
    if (node.id == 0) {
      node.id = ++_lastNodeId;
    } else if (node.id > _lastNodeId) {
      _lastNodeId = node.id;
    }

    _nodes.add(node);
    _nodesById[node.id] = node;
    node.graph = this;

    node.onAdded(this);
    onNodeAdded?.call(node);

    updateExecutionOrder();
    _markChanged();

    return node;
  }

  /// Get a node by ID
  LGNode? getNodeById(int id) => _nodesById[id];

  /// Remove a node from the graph
  void remove(LGNode node) {
    if (!_nodes.contains(node)) return;

    // Remove all connections
    for (int i = 0; i < node.inputs.length; i++) {
      node.disconnectInput(i);
    }
    for (int i = 0; i < node.outputs.length; i++) {
      node.disconnectOutput(i);
    }

    _nodes.remove(node);
    _nodesById.remove(node.id);

    node.onRemoved();
    node.graph = null;
    onNodeRemoved?.call(node);

    updateExecutionOrder();
    _markChanged();
  }

  /// Remove node by ID
  void removeById(int id) {
    final node = _nodesById[id];
    if (node != null) remove(node);
  }

  /// Clear all nodes and links
  void clear() {
    // Stop execution first
    stop();

    // Remove all nodes
    for (final node in [..._nodes]) {
      node.onRemoved();
      node.graph = null;
    }

    _nodes.clear();
    _nodesById.clear();
    links.clear();
    _groups.clear();
    _nodesInOrder.clear();
    _nodesExecutable.clear();

    _lastNodeId = 0;
    _lastLinkId = 0;
    _lastGroupId = 0;
    iteration = 0;
    globaltime = 0;

    _markChanged();
  }

  /// Find nodes by type
  List<LGNode> findNodesByType(String type) =>
      _nodes.where((n) => n.type == type).toList();

  /// Find nodes by title
  List<LGNode> findNodesByTitle(String title) =>
      _nodes.where((n) => n.title == title).toList();

  // ============ Link Management ============

  /// Connect two nodes
  LGLink? connect(int originId, int originSlot, int targetId, int targetSlot) {
    final originNode = _nodesById[originId];
    final targetNode = _nodesById[targetId];

    if (originNode == null || targetNode == null) return null;
    if (originSlot < 0 || originSlot >= originNode.outputs.length) return null;
    if (targetSlot < 0 || targetSlot >= targetNode.inputs.length) return null;

    // Check if input already has a connection (disconnect first)
    if (targetNode.inputs[targetSlot].isConnected) {
      disconnect(targetNode.inputs[targetSlot].linkId!);
    }

    // Check type compatibility
    final outputType = originNode.outputs[originSlot].type;
    final inputType = targetNode.inputs[targetSlot].type;
    if (!LGSlotTypes.isCompatible(outputType, inputType)) {
      return null;
    }

    // Prevent self-connections
    if (originId == targetId) return null;

    // Create link
    final linkId = ++_lastLinkId;
    final link = LGLink(
      id: linkId,
      type: outputType,
      originId: originId,
      originSlot: originSlot,
      targetId: targetId,
      targetSlot: targetSlot,
    );

    links[linkId] = link;

    // Update slots
    originNode.outputs = [...originNode.outputs];
    originNode.outputs[originSlot] = originNode.outputs[originSlot].addLink(linkId);

    targetNode.inputs = [...targetNode.inputs];
    targetNode.inputs[targetSlot] = targetNode.inputs[targetSlot].copyWith(linkId: linkId);

    // Notify nodes
    originNode.onConnectionsChange(SlotDirection.output, originSlot, true, link);
    targetNode.onConnectionsChange(SlotDirection.input, targetSlot, true, link);

    onLinkAdded?.call(link);
    updateExecutionOrder();
    _markChanged();

    return link;
  }

  /// Disconnect a link by ID
  void disconnect(int linkId) {
    final link = links[linkId];
    if (link == null) return;

    final originNode = _nodesById[link.originId];
    final targetNode = _nodesById[link.targetId];

    // Update origin output
    if (originNode != null && link.originSlot < originNode.outputs.length) {
      originNode.outputs = [...originNode.outputs];
      originNode.outputs[link.originSlot] =
          originNode.outputs[link.originSlot].removeLink(linkId);
      originNode.onConnectionsChange(SlotDirection.output, link.originSlot, false, link);
    }

    // Update target input
    if (targetNode != null && link.targetSlot < targetNode.inputs.length) {
      targetNode.inputs = [...targetNode.inputs];
      targetNode.inputs[link.targetSlot] =
          targetNode.inputs[link.targetSlot].copyWith(clearLink: true);
      targetNode.onConnectionsChange(SlotDirection.input, link.targetSlot, false, link);
    }

    links.remove(linkId);
    onLinkRemoved?.call(link);
    _markChanged();
  }

  /// Get a link by ID
  LGLink? getLink(int id) => links[id];

  // ============ Group Management ============

  /// Add a group
  LGGroup addGroup(LGGroup group) {
    var newGroup = group;
    if (newGroup.id == 0) {
      newGroup = group.copyWith(id: ++_lastGroupId);
    } else if (newGroup.id > _lastGroupId) {
      _lastGroupId = newGroup.id;
    }

    _groups.add(newGroup);
    _markChanged();
    return newGroup;
  }

  /// Remove a group
  void removeGroup(LGGroup group) {
    _groups.remove(group);
    _markChanged();
  }

  // ============ Execution ============

  /// Start graph execution
  void start([int? intervalMs]) {
    if (status == LGGraphStatus.running) return;

    status = LGGraphStatus.running;
    startTime = DateTime.now().millisecondsSinceEpoch.toDouble();
    iteration = 0;

    // Notify all nodes
    sendEventToAllNodes('onStart');
    onPlayEvent?.call();

    if (intervalMs != null) {
      // Fixed interval mode
      _executionTimer = Timer.periodic(
        Duration(milliseconds: intervalMs),
        (_) => runStep(1),
      );
    }
    // For continuous mode, use a Ticker (handled externally by canvas)
  }

  /// Stop graph execution
  void stop() {
    if (status == LGGraphStatus.stopped) return;

    _executionTimer?.cancel();
    _executionTimer = null;

    status = LGGraphStatus.stopped;
    sendEventToAllNodes('onStop');
    onStopEvent?.call();
  }

  /// Run one or more execution steps
  /// Can be called even when graph is not running (for single-step execution)
  void runStep(int numSteps, {bool sendEvents = true}) {
    // Allow single-step execution even when not running

    final now = DateTime.now().millisecondsSinceEpoch.toDouble();

    for (int i = 0; i < numSteps; i++) {
      // Process deferred actions first
      if (useDeferredActions) {
        for (final node in _nodesExecutable) {
          node.executePendingActions();
        }
      }

      // Execute all executable nodes
      for (final node in _nodesExecutable) {
        if (node.mode == LGNodeMode.always) {
          if (catchExceptions) {
            try {
              node.doExecute();
            } catch (e) {
              debugPrint('Error executing node ${node.id}: $e');
            }
          } else {
            node.doExecute();
          }
        }
      }

      iteration++;
      globaltime = now - startTime;
      runningtime = globaltime;
      onExecuteStep?.call();
    }

    onAfterExecute?.call();
  }

  /// Update execution order using topological sort
  void updateExecutionOrder() {
    _nodesInOrder = _computeTopologicalOrder();
    _nodesExecutable = _nodesInOrder.where((n) => n.hasOnExecute).toList();
  }

  List<LGNode> _computeTopologicalOrder() {
    if (_nodes.isEmpty) return [];

    final inDegree = <int, int>{};
    final queue = <LGNode>[];
    final result = <LGNode>[];

    // Initialize in-degrees
    for (final node in _nodes) {
      int degree = 0;
      for (final input in node.inputs) {
        if (input.isConnected) degree++;
      }
      inDegree[node.id] = degree;
      if (degree == 0) queue.add(node);
    }

    // Process queue (Kahn's algorithm)
    while (queue.isNotEmpty) {
      final node = queue.removeAt(0);
      result.add(node);

      for (final output in node.outputs) {
        for (final linkId in output.linkIds) {
          final link = links[linkId];
          if (link != null) {
            final targetId = link.targetId;
            inDegree[targetId] = (inDegree[targetId] ?? 1) - 1;
            if (inDegree[targetId] == 0) {
              final target = _nodesById[targetId];
              if (target != null && !result.contains(target)) {
                queue.add(target);
              }
            }
          }
        }
      }
    }

    // Add any remaining nodes (cycles)
    for (final node in _nodes) {
      if (!result.contains(node)) {
        result.add(node);
      }
    }

    // Update execution order on nodes
    for (int i = 0; i < result.length; i++) {
      result[i].executionOrder = i;
    }

    return result;
  }

  /// Send an event to all nodes
  void sendEventToAllNodes(String eventName, [dynamic param]) {
    for (final node in _nodes) {
      switch (eventName) {
        case 'onStart':
          node.onStart();
          break;
        case 'onStop':
          node.onStop();
          break;
      }
    }
  }

  // ============ Serialization ============

  /// Serialize graph to JSON
  Map<String, dynamic> serialize() {
    final data = <String, dynamic>{
      'last_node_id': _lastNodeId,
      'last_link_id': _lastLinkId,
      'nodes': _nodes.map((n) => n.serialize()).toList(),
      'links': links.values.map((l) => l.toArray()).toList(),
      'groups': _groups.map((g) => g.toJson()).toList(),
      'config': config,
      'extra': extra,
      'version': 0.4,
    };

    return data;
  }

  /// Serialize to JSON string
  String toJsonString({bool pretty = false}) {
    final encoder = pretty
        ? const JsonEncoder.withIndent('  ')
        : const JsonEncoder();
    return encoder.convert(serialize());
  }

  /// Configure graph from JSON
  void configure(Map<String, dynamic> data, {bool clearFirst = true}) {
    if (clearFirst) clear();

    _lastNodeId = data['last_node_id'] as int? ?? 0;
    _lastLinkId = data['last_link_id'] as int? ?? 0;

    // Load config
    if (data['config'] != null) {
      config = Map<String, dynamic>.from(data['config'] as Map);
    }
    if (data['extra'] != null) {
      extra = Map<String, dynamic>.from(data['extra'] as Map);
    }

    // Create nodes first (before links, so they exist)
    final nodeDataList = data['nodes'] as List<dynamic>? ?? [];
    for (final nodeData in nodeDataList) {
      final nodeMap = nodeData as Map<String, dynamic>;
      final type = nodeMap['type'] as String;

      // Create node using registry or base node
      var node = LGRegistry.instance.createNode(type);
      node ??= LGNode(id: 0, type: type);

      node.configure(nodeMap);
      add(node);
    }

    // Create links
    final linkDataList = data['links'] as List<dynamic>? ?? [];
    for (final linkData in linkDataList) {
      final arr = linkData as List<dynamic>;
      final link = LGLink.fromArray(arr);

      // Update last link id
      if (link.id > _lastLinkId) _lastLinkId = link.id;

      // Add link directly
      links[link.id] = link;

      // Update node slots
      final originNode = _nodesById[link.originId];
      final targetNode = _nodesById[link.targetId];

      if (originNode != null && link.originSlot < originNode.outputs.length) {
        originNode.outputs = [...originNode.outputs];
        originNode.outputs[link.originSlot] =
            originNode.outputs[link.originSlot].addLink(link.id);
      }

      if (targetNode != null && link.targetSlot < targetNode.inputs.length) {
        targetNode.inputs = [...targetNode.inputs];
        targetNode.inputs[link.targetSlot] =
            targetNode.inputs[link.targetSlot].copyWith(linkId: link.id);
      }
    }

    // Load groups
    final groupDataList = data['groups'] as List<dynamic>? ?? [];
    for (final groupData in groupDataList) {
      final group = LGGroup.fromJson(groupData as Map<String, dynamic>);
      _groups.add(group);
      if (group.id > _lastGroupId) _lastGroupId = group.id;
    }

    updateExecutionOrder();
    _markChanged();
  }

  /// Load from JSON string
  void loadFromString(String jsonString) {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    configure(data);
  }

  /// Compute bounding box of all nodes
  LGRect? computeBounds() {
    if (_nodes.isEmpty) return null;

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (final node in _nodes) {
      minX = minX < node.position.x ? minX : node.position.x;
      minY = minY < node.position.y ? minY : node.position.y;
      maxX = maxX > (node.position.x + node.size.width)
          ? maxX
          : node.position.x + node.size.width;
      maxY = maxY > (node.position.y + node.size.height)
          ? maxY
          : node.position.y + node.size.height;
    }

    return LGRect(
      x: minX,
      y: minY,
      width: maxX - minX,
      height: maxY - minY,
    );
  }

  // ============ Change Notification ============

  void _markChanged() {
    _version++;
    onChange?.call();
    notifyListeners();
  }

  /// Force a change notification
  void change() => _markChanged();

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}

// Import registry - will be defined in registry.dart
// Using late to avoid circular dependency
class LGRegistry {
  static final LGRegistry instance = LGRegistry._();
  LGRegistry._();

  final Map<String, LGNode Function()> _nodeTypes = {};

  void registerNodeType(String type, LGNode Function() factory) {
    _nodeTypes[type] = factory;
  }

  LGNode? createNode(String type) {
    final factory = _nodeTypes[type];
    return factory?.call();
  }

  List<String> getNodeTypes() => _nodeTypes.keys.toList();

  void clear() => _nodeTypes.clear();
}
