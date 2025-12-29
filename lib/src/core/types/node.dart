import 'package:flutter/painting.dart';
import 'position.dart';
import 'size.dart';
import 'slot.dart';
import 'slot_types.dart';
import 'link.dart';
import 'widget.dart';
import '../graph/graph.dart';

/// Node execution modes (matching litegraph.js)
enum LGNodeMode {
  always, // Execute every graph step
  onEvent, // Execute when receiving an event
  never, // Never execute automatically
  onTrigger, // Execute only when triggered
}

/// Node visual shapes
enum LGNodeShape {
  box,
  round,
  circle,
  card,
  custom,
}

/// Pending action for deferred execution
class _PendingAction {
  final String actionName;
  final dynamic param;
  final int? linkId;
  final LGInputSlot? slot;

  _PendingAction({
    required this.actionName,
    this.param,
    this.linkId,
    this.slot,
  });
}

/// Core node class - base for all node types
class LGNode {
  // Identity
  int id;
  String type;
  String title;

  // Geometry
  LGPosition position;
  LGSize size;

  // Slots
  List<LGInputSlot> inputs;
  List<LGOutputSlot> outputs;

  // Configuration
  Map<String, dynamic> properties;
  Map<String, dynamic> flags;

  // Execution
  LGNodeMode mode;

  // Visual
  Color? color;
  Color? bgcolor;
  LGNodeShape shape;
  double? boxcolor; // Border color when selected

  // Widgets
  List<LGWidget> widgets;

  // Parent reference (set when added to graph)
  LGGraph? graph;

  // Internal state
  final List<_PendingAction> _waitingActions = [];
  bool _isExecuting = false;
  int _executionOrder = 0;
  final Map<int, dynamic> _outputData = {};
  bool _collapsed = false;

  // Optional subgraph (for subgraph nodes)
  LGGraph? subgraph;

  /// Set execution order (used by graph during topological sort)
  set executionOrder(int order) => _executionOrder = order;

  LGNode({
    required this.id,
    required this.type,
    String? title,
    LGPosition? position,
    LGSize? size,
    List<LGInputSlot>? inputs,
    List<LGOutputSlot>? outputs,
    Map<String, dynamic>? properties,
    Map<String, dynamic>? flags,
    this.mode = LGNodeMode.always,
    this.shape = LGNodeShape.box,
    this.color,
    this.bgcolor,
    List<LGWidget>? widgets,
  })  : title = title ?? type.split('/').last,
        position = position ?? LGPosition.zero,
        size = size ?? LGSize.defaultNode,
        inputs = inputs ?? [],
        outputs = outputs ?? [],
        properties = properties ?? {},
        flags = flags ?? {},
        widgets = widgets ?? [];

  // ============ Slot Management ============

  /// Add an input slot
  void addInput(String name, dynamic type, {
    dynamic defaultValue,
    Map<String, dynamic>? options,
    String? label,
  }) {
    inputs = [
      ...inputs,
      LGInputSlot(
        name: name,
        type: type,
        defaultValue: defaultValue,
        options: options ?? const {},
        label: label,
      ),
    ];
    _updateSize();
  }

  /// Add an output slot
  void addOutput(String name, dynamic type, {
    Map<String, dynamic>? options,
    String? label,
  }) {
    outputs = [
      ...outputs,
      LGOutputSlot(
        name: name,
        type: type,
        options: options ?? const {},
        label: label,
      ),
    ];
    _updateSize();
  }

  /// Remove an input slot
  void removeInput(int slot) {
    if (slot < 0 || slot >= inputs.length) return;

    // Disconnect if connected
    if (inputs[slot].isConnected) {
      graph?.disconnect(inputs[slot].linkId!);
    }

    inputs = [...inputs]..removeAt(slot);
    _updateSize();
  }

  /// Remove an output slot
  void removeOutput(int slot) {
    if (slot < 0 || slot >= outputs.length) return;

    // Disconnect all connections
    for (final linkId in outputs[slot].linkIds) {
      graph?.disconnect(linkId);
    }

    outputs = [...outputs]..removeAt(slot);
    _updateSize();
  }

  /// Find input slot by name
  int findInputSlot(String name) =>
      inputs.indexWhere((s) => s.name == name);

  /// Find output slot by name
  int findOutputSlot(String name) =>
      outputs.indexWhere((s) => s.name == name);

  // ============ Data Flow ============

  /// Get input data from connected node
  T? getInputData<T>(int slot, {T? defaultValue}) {
    if (slot < 0 || slot >= inputs.length) return defaultValue;

    final input = inputs[slot];
    if (!input.isConnected) {
      return (input.defaultValue as T?) ?? defaultValue;
    }

    final link = graph?.links[input.linkId];
    if (link == null) return defaultValue;

    final originNode = graph?.getNodeById(link.originId);
    if (originNode == null) return defaultValue;

    final data = originNode._outputData[link.originSlot];
    if (data == null) return defaultValue;

    return data as T;
  }

  /// Get input link object
  LGLink? getInputLink(int slot) {
    if (slot < 0 || slot >= inputs.length) return null;
    final input = inputs[slot];
    if (!input.isConnected) return null;
    return graph?.links[input.linkId];
  }

  /// Set output data for connected nodes to read
  void setOutputData(int slot, dynamic value) {
    if (slot < 0 || slot >= outputs.length) return;
    _outputData[slot] = value;
  }

  /// Get current output data
  dynamic getOutputData(int slot) => _outputData[slot];

  /// Check if input is connected
  bool isInputConnected(int slot) {
    if (slot < 0 || slot >= inputs.length) return false;
    return inputs[slot].isConnected;
  }

  /// Check if output has connections
  bool isOutputConnected(int slot) {
    if (slot < 0 || slot >= outputs.length) return false;
    return outputs[slot].hasConnections;
  }

  // ============ Connections ============

  /// Connect this node's output to another node's input
  bool connect(int outputSlot, LGNode targetNode, int inputSlot) {
    if (graph == null) return false;

    // Validate slots exist
    if (outputSlot < 0 || outputSlot >= outputs.length) return false;
    if (inputSlot < 0 || inputSlot >= targetNode.inputs.length) return false;

    // Check type compatibility
    final outputType = outputs[outputSlot].type;
    final inputType = targetNode.inputs[inputSlot].type;
    if (!LGSlotTypes.isCompatible(outputType, inputType)) return false;

    // Create the connection
    graph?.connect(id, outputSlot, targetNode.id, inputSlot);
    return true;
  }

  /// Disconnect an output slot
  void disconnectOutput(int slot, {LGNode? targetNode, int? inputSlot}) {
    if (slot < 0 || slot >= outputs.length) return;

    final output = outputs[slot];
    for (final linkId in [...output.linkIds]) {
      final link = graph?.links[linkId];
      if (link != null) {
        if (targetNode != null && link.targetId != targetNode.id) continue;
        if (inputSlot != null && link.targetSlot != inputSlot) continue;
        graph?.disconnect(linkId);
      }
    }
  }

  /// Disconnect an input slot
  void disconnectInput(int slot) {
    if (slot < 0 || slot >= inputs.length) return;
    final input = inputs[slot];
    if (input.isConnected) {
      graph?.disconnect(input.linkId!);
    }
  }

  // ============ Event Triggering ============

  /// Trigger an event to all connected action inputs
  void trigger(String actionName, dynamic param) {
    // Find output slots that are events
    for (int i = 0; i < outputs.length; i++) {
      final output = outputs[i];
      if (output.isEvent && output.name == actionName) {
        triggerSlot(i, param);
        return;
      }
    }

    // If no matching named output, trigger first event output
    for (int i = 0; i < outputs.length; i++) {
      if (outputs[i].isEvent) {
        triggerSlot(i, param);
        return;
      }
    }
  }

  /// Trigger a specific output slot
  void triggerSlot(int slot, dynamic param, {int? linkId}) {
    if (slot < 0 || slot >= outputs.length) return;

    final output = outputs[slot];
    if (!output.isEvent) return;

    for (final lid in output.linkIds) {
      if (linkId != null && lid != linkId) continue;

      final link = graph?.links[lid];
      if (link == null) continue;

      final targetNode = graph?.getNodeById(link.targetId);
      if (targetNode == null) continue;

      // Queue action for deferred execution
      if (graph?.useDeferredActions == true) {
        targetNode._waitingActions.add(_PendingAction(
          actionName: targetNode.inputs[link.targetSlot].name,
          param: param,
          linkId: lid,
          slot: targetNode.inputs[link.targetSlot],
        ));
      } else {
        // Execute immediately
        targetNode._executeAction(
          targetNode.inputs[link.targetSlot].name,
          param,
          lid,
          targetNode.inputs[link.targetSlot],
        );
      }
    }
  }

  /// Execute pending actions (called at start of runStep)
  void executePendingActions() {
    final actions = [..._waitingActions];
    _waitingActions.clear();

    for (final action in actions) {
      _executeAction(action.actionName, action.param, action.linkId, action.slot);
    }
  }

  void _executeAction(String actionName, dynamic param, int? linkId, LGInputSlot? slot) {
    if (mode == LGNodeMode.never) return;

    onAction(actionName, param);

    // If mode is onEvent, also execute the node
    if (mode == LGNodeMode.onEvent) {
      doExecute();
    }
  }

  // ============ Execution ============

  /// Internal execute wrapper
  void doExecute([dynamic param]) {
    if (_isExecuting) return;
    _isExecuting = true;

    try {
      onExecute();
    } finally {
      _isExecuting = false;
    }
  }

  /// Check if this node has an onExecute implementation
  bool get hasOnExecute => runtimeType != LGNode;

  /// Check if node is currently executing
  bool get isExecuting => _isExecuting;

  // ============ Lifecycle Callbacks (Override in subclasses) ============

  /// Called every graph step (if mode == always)
  void onExecute() {}

  /// Called when an action/event is received
  void onAction(String actionName, dynamic param) {}

  /// Called when graph starts executing
  void onStart() {}

  /// Called when graph stops executing
  void onStop() {}

  /// Called when node is added to a graph
  void onAdded(LGGraph graph) {}

  /// Called when node is removed from graph
  void onRemoved() {}

  /// Called when connections change
  void onConnectionsChange(
    SlotDirection direction,
    int slot,
    bool connected,
    LGLink? link,
  ) {}

  /// Called when a property changes
  void onPropertyChanged(String name, dynamic value) {}

  /// Called after deserialization
  void onConfigure(Map<String, dynamic> data) {}

  /// Called before serialization (can modify data)
  void onSerialize(Map<String, dynamic> data) {}

  /// Called on double-click
  void onDblClick(LGPosition localPos) {}

  /// Called for custom rendering inside the node
  void onDrawForeground(Canvas canvas, Size nodeSize) {}

  /// Called for custom background rendering
  void onDrawBackground(Canvas canvas, Size nodeSize) {}

  // ============ Widget Management ============

  /// Add a widget to the node
  LGWidget addWidget(
    LGWidgetType type,
    String name,
    dynamic value, {
    void Function(dynamic)? callback,
    Map<String, dynamic>? options,
  }) {
    final widget = LGWidget(
      type: type,
      name: name,
      value: value,
      callback: callback,
      options: options ?? const {},
    );
    widgets = [...widgets, widget];
    _updateSize();
    return widget;
  }

  /// Update widget value by name
  void setWidgetValue(String name, dynamic value) {
    final index = widgets.indexWhere((w) => w.name == name);
    if (index >= 0) {
      final widget = widgets[index];
      widgets = [...widgets];
      widgets[index] = widget.copyWith(value: value);

      // Update linked property if any
      if (widget.property != null) {
        properties[widget.property!] = value;
      }

      widget.callback?.call(value);
    }
  }

  /// Get widget value by name
  dynamic getWidgetValue(String name) {
    final widget = widgets.firstWhere(
      (w) => w.name == name,
      orElse: () => const LGWidget(type: LGWidgetType.custom, name: ''),
    );
    return widget.value;
  }

  // ============ Size Management ============

  void _updateSize() {
    // Calculate minimum height based on slots and widgets
    final slotCount = inputs.length > outputs.length ? inputs.length : outputs.length;
    final widgetHeight = widgets.length * 24.0;
    final minHeight = 30.0 + slotCount * 20.0 + widgetHeight;

    if (size.height < minHeight) {
      size = size.copyWith(height: minHeight);
    }
  }

  // ============ Flags ============

  bool get isCollapsed => _collapsed || flags['collapsed'] == true;
  set isCollapsed(bool value) {
    _collapsed = value;
    flags['collapsed'] = value;
  }

  bool get isSelected => flags['selected'] == true;
  set isSelected(bool value) => flags['selected'] = value;

  bool get isPinned => flags['pinned'] == true;
  set isPinned(bool value) => flags['pinned'] = value;

  // ============ Serialization ============

  Map<String, dynamic> serialize() {
    final data = <String, dynamic>{
      'id': id,
      'type': type,
      'pos': position.toList(),
      'size': size.toList(),
      'mode': mode.index,
    };

    if (title != type.split('/').last) {
      data['title'] = title;
    }

    if (flags.isNotEmpty) {
      data['flags'] = Map<String, dynamic>.from(flags);
    }

    if (properties.isNotEmpty) {
      data['properties'] = Map<String, dynamic>.from(properties);
    }

    if (inputs.isNotEmpty) {
      data['inputs'] = inputs.map((i) => i.toJson()).toList();
    }

    if (outputs.isNotEmpty) {
      data['outputs'] = outputs.map((o) => o.toJson()).toList();
    }

    if (widgets.isNotEmpty) {
      data['widgets_values'] = widgets.map((w) => w.value).toList();
    }

    if (color != null) {
      data['color'] = '#${color!.value.toRadixString(16).padLeft(8, '0')}';
    }

    if (bgcolor != null) {
      data['bgcolor'] = '#${bgcolor!.value.toRadixString(16).padLeft(8, '0')}';
    }

    if (shape != LGNodeShape.box) {
      data['shape'] = shape.index;
    }

    // Let subclasses add custom data
    onSerialize(data);

    return data;
  }

  void configure(Map<String, dynamic> data) {
    id = data['id'] as int;
    type = data['type'] as String;
    title = data['title'] as String? ?? type.split('/').last;

    if (data['pos'] != null) {
      position = LGPosition.fromList(data['pos'] as List<dynamic>);
    }

    if (data['size'] != null) {
      size = LGSize.fromList(data['size'] as List<dynamic>);
    }

    if (data['mode'] != null) {
      mode = LGNodeMode.values[data['mode'] as int];
    }

    if (data['flags'] != null) {
      flags = Map<String, dynamic>.from(data['flags'] as Map);
    }

    if (data['properties'] != null) {
      properties = Map<String, dynamic>.from(data['properties'] as Map);
    }

    if (data['inputs'] != null) {
      inputs = (data['inputs'] as List<dynamic>)
          .map((i) => LGInputSlot.fromJson(i as Map<String, dynamic>))
          .toList();
    }

    if (data['outputs'] != null) {
      outputs = (data['outputs'] as List<dynamic>)
          .map((o) => LGOutputSlot.fromJson(o as Map<String, dynamic>))
          .toList();
    }

    if (data['widgets_values'] != null) {
      final values = data['widgets_values'] as List<dynamic>;
      for (int i = 0; i < values.length && i < widgets.length; i++) {
        widgets[i] = widgets[i].copyWith(value: values[i]);
      }
    }

    if (data['color'] != null) {
      color = _parseColor(data['color']);
    }

    if (data['bgcolor'] != null) {
      bgcolor = _parseColor(data['bgcolor']);
    }

    if (data['shape'] != null) {
      shape = LGNodeShape.values[data['shape'] as int];
    }

    onConfigure(data);
  }

  Color? _parseColor(dynamic colorValue) {
    if (colorValue is String && colorValue.startsWith('#')) {
      final hex = colorValue.substring(1);
      if (hex.length == 6) {
        return Color(int.parse('FF$hex', radix: 16));
      } else if (hex.length == 8) {
        return Color(int.parse(hex, radix: 16));
      }
    }
    return null;
  }

  /// Clone this node
  LGNode clone() {
    final data = serialize();
    final cloned = LGNode(id: 0, type: type);
    cloned.configure(data);
    cloned.id = 0; // Will be assigned when added to graph

    // Clear connections
    cloned.inputs = cloned.inputs.map((i) => i.copyWith(clearLink: true)).toList();
    cloned.outputs = cloned.outputs.map((o) => o.copyWith(linkIds: [])).toList();

    return cloned;
  }

  @override
  String toString() => 'LGNode($id: $type "$title")';
}
