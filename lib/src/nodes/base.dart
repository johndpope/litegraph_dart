import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../core/graph/graph.dart';
import '../core/graph/registry.dart';

/// Constant value node
class LGConstNode extends LGNode {
  LGConstNode() : super(id: 0, type: 'basic/const', title: 'Const') {
    addOutput('value', LGSlotTypes.number);
    addWidget(
      LGWidgetType.number,
      'value',
      1.0,
      options: {'property': 'value'},
    );
    properties['value'] = 1.0;
    bgcolor = const Color(0xFF454545);
  }

  @override
  void onExecute() {
    setOutputData(0, properties['value']);
  }
}

/// Boolean constant node
class LGConstBoolNode extends LGNode {
  LGConstBoolNode() : super(id: 0, type: 'basic/boolean', title: 'Boolean') {
    addOutput('value', LGSlotTypes.boolean);
    addWidget(
      LGWidgetType.toggle,
      'value',
      false,
      options: {'property': 'value'},
    );
    properties['value'] = false;
    bgcolor = const Color(0xFF454545);
  }

  @override
  void onExecute() {
    setOutputData(0, properties['value'] == true);
  }
}

/// String constant node
class LGConstStringNode extends LGNode {
  LGConstStringNode() : super(id: 0, type: 'basic/string', title: 'String') {
    addOutput('value', LGSlotTypes.string);
    addWidget(
      LGWidgetType.string,
      'value',
      '',
      options: {'property': 'value'},
    );
    properties['value'] = '';
    bgcolor = const Color(0xFF454545);
  }

  @override
  void onExecute() {
    setOutputData(0, properties['value']?.toString() ?? '');
  }
}

/// Watch/display node
class LGWatchNode extends LGNode {
  String _displayValue = '';

  LGWatchNode() : super(id: 0, type: 'basic/watch', title: 'Watch') {
    addInput('value', LGSlotTypes.wildcard);
    size = const LGSize(width: 120, height: 60);
    bgcolor = const Color(0xFF353535);
  }

  @override
  void onExecute() {
    final value = getInputData(0);
    _displayValue = _formatValue(value);
    properties['_displayValue'] = _displayValue;
  }

  String _formatValue(dynamic value) {
    if (value == null) return 'null';
    if (value is double) {
      return value.toStringAsFixed(4);
    }
    if (value is List) {
      return '[${value.map(_formatValue).join(', ')}]';
    }
    if (value is Map) {
      return '{...}';
    }
    return value.toString();
  }

  String get displayValue => _displayValue;
}

/// Console log node
class LGConsoleNode extends LGNode {
  LGConsoleNode() : super(id: 0, type: 'basic/console', title: 'Console') {
    addInput('log', LGSlotTypes.action);
    addInput('value', LGSlotTypes.wildcard);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF454545);
  }

  @override
  void onAction(String actionName, dynamic param) {
    final value = getInputData(1) ?? param;
    debugPrint('[LiteGraph] $value');
  }
}

/// Time node - outputs elapsed time
class LGTimeNode extends LGNode {
  LGTimeNode() : super(id: 0, type: 'basic/time', title: 'Time') {
    addOutput('elapsed', LGSlotTypes.number);
    addOutput('delta', LGSlotTypes.number);
    bgcolor = const Color(0xFF454545);
  }

  @override
  void onExecute() {
    setOutputData(0, graph?.globaltime ?? 0);
    setOutputData(1, graph?.fixedDeltaTime ?? 0.016);
  }
}

/// Frame counter node
class LGFrameNode extends LGNode {
  LGFrameNode() : super(id: 0, type: 'basic/frame', title: 'Frame') {
    addOutput('frame', LGSlotTypes.number);
    bgcolor = const Color(0xFF454545);
  }

  @override
  void onExecute() {
    setOutputData(0, graph?.iteration ?? 0);
  }
}

/// Subgraph node - contains a nested graph
class LGSubgraphNode extends LGNode {
  /// The nested subgraph
  LGGraph get innerGraph => subgraph!;

  LGSubgraphNode() : super(id: 0, type: 'graph/subgraph', title: 'Subgraph') {
    subgraph = LGGraph();
    subgraph!.subgraphNode = this;
    bgcolor = const Color(0xFF555577);
    size = const LGSize(width: 160, height: 80);
  }

  @override
  void onExecute() {
    // Transfer inputs to subgraph input nodes
    for (int i = 0; i < inputs.length; i++) {
      final value = getInputData(i);
      // Find corresponding input node in subgraph
      final inputNodes = innerGraph.findNodesByType('graph/input');
      for (final inputNode in inputNodes) {
        if (inputNode.properties['slot'] == i) {
          inputNode.setOutputData(0, value);
        }
      }
    }

    // Run subgraph step
    innerGraph.runStep(1);

    // Transfer subgraph output nodes to outputs
    final outputNodes = innerGraph.findNodesByType('graph/output');
    for (final outputNode in outputNodes) {
      final slot = outputNode.properties['slot'] as int?;
      if (slot != null && slot < outputs.length) {
        setOutputData(slot, outputNode.getInputData(0));
      }
    }
  }

  void addSubgraphInput(String name, dynamic type) {
    addInput(name, type);
    // Create corresponding input node in subgraph
    final inputNode = LGSubgraphInputNode();
    inputNode.title = name;
    inputNode.properties['slot'] = inputs.length - 1;
    inputNode.outputs = [LGOutputSlot(name: 'value', type: type)];
    innerGraph.add(inputNode);
  }

  void addSubgraphOutput(String name, dynamic type) {
    addOutput(name, type);
    // Create corresponding output node in subgraph
    final outputNode = LGSubgraphOutputNode();
    outputNode.title = name;
    outputNode.properties['slot'] = outputs.length - 1;
    outputNode.inputs = [LGInputSlot(name: 'value', type: type)];
    innerGraph.add(outputNode);
  }

  @override
  Map<String, dynamic> serialize() {
    final data = super.serialize();
    data['subgraph'] = innerGraph.serialize();
    return data;
  }

  @override
  void configure(Map<String, dynamic> data) {
    super.configure(data);
    if (data['subgraph'] != null) {
      innerGraph.configure(data['subgraph'] as Map<String, dynamic>);
    }
  }
}

/// Subgraph input node (used inside subgraphs)
class LGSubgraphInputNode extends LGNode {
  LGSubgraphInputNode() : super(id: 0, type: 'graph/input', title: 'Input') {
    addOutput('value', LGSlotTypes.wildcard);
    bgcolor = const Color(0xFF557755);
  }

  @override
  void onExecute() {
    // Value is set by parent subgraph node
  }
}

/// Subgraph output node (used inside subgraphs)
class LGSubgraphOutputNode extends LGNode {
  LGSubgraphOutputNode() : super(id: 0, type: 'graph/output', title: 'Output') {
    addInput('value', LGSlotTypes.wildcard);
    bgcolor = const Color(0xFF775555);
  }

  @override
  void onExecute() {
    // Value is read by parent subgraph node
  }
}

/// Comment node (no execution, just for notes)
class LGCommentNode extends LGNode {
  LGCommentNode() : super(id: 0, type: 'basic/comment', title: 'Comment') {
    addWidget(
      LGWidgetType.text,
      'text',
      'Enter comment...',
      options: {'property': 'text'},
    );
    properties['text'] = '';
    bgcolor = const Color(0xFF335533);
    size = const LGSize(width: 200, height: 100);
    mode = LGNodeMode.never;
  }
}

/// Register all base nodes
void registerBaseNodes() {
  final registry = LiteGraphRegistry.instance;

  registry.registerNodeType(
    'basic/const',
    () => LGConstNode(),
    title: 'Constant',
    description: 'Outputs a constant number value',
  );

  registry.registerNodeType(
    'basic/boolean',
    () => LGConstBoolNode(),
    title: 'Boolean',
    description: 'Outputs a constant boolean value',
  );

  registry.registerNodeType(
    'basic/string',
    () => LGConstStringNode(),
    title: 'String',
    description: 'Outputs a constant string value',
  );

  registry.registerNodeType(
    'basic/watch',
    () => LGWatchNode(),
    title: 'Watch',
    description: 'Displays input value',
  );

  registry.registerNodeType(
    'basic/console',
    () => LGConsoleNode(),
    title: 'Console',
    description: 'Logs value to console',
  );

  registry.registerNodeType(
    'basic/time',
    () => LGTimeNode(),
    title: 'Time',
    description: 'Outputs elapsed time and delta',
  );

  registry.registerNodeType(
    'basic/frame',
    () => LGFrameNode(),
    title: 'Frame',
    description: 'Outputs current frame number',
  );

  registry.registerNodeType(
    'graph/subgraph',
    () => LGSubgraphNode(),
    title: 'Subgraph',
    description: 'Contains a nested graph',
  );

  registry.registerNodeType(
    'graph/input',
    () => LGSubgraphInputNode(),
    title: 'Subgraph Input',
    description: 'Input for subgraph',
  );

  registry.registerNodeType(
    'graph/output',
    () => LGSubgraphOutputNode(),
    title: 'Subgraph Output',
    description: 'Output for subgraph',
  );

  registry.registerNodeType(
    'basic/comment',
    () => LGCommentNode(),
    title: 'Comment',
    description: 'Add notes to your graph',
  );
}
