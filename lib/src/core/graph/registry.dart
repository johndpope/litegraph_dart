import '../types/types.dart';

/// Node factory function type
typedef LGNodeFactory = LGNode Function();

/// Central registry for node types
class LiteGraphRegistry {
  static final LiteGraphRegistry instance = LiteGraphRegistry._();
  LiteGraphRegistry._();

  final Map<String, LGNodeFactory> _nodeTypes = {};
  final Map<String, Set<String>> _nodeTypesByCategory = {};
  final Map<String, Set<String>> _slotTypeInputNodes = {};
  final Map<String, Set<String>> _slotTypeOutputNodes = {};
  final Map<String, String> _nodeDescriptions = {};
  final Map<String, String> _nodeTitles = {};

  /// Register a node type
  void registerNodeType(
    String type,
    LGNodeFactory factory, {
    String? title,
    String? description,
  }) {
    _nodeTypes[type] = factory;

    if (title != null) _nodeTitles[type] = title;
    if (description != null) _nodeDescriptions[type] = description;

    // Extract category from type path
    final category = type.contains('/') ? type.split('/').first : 'other';
    _nodeTypesByCategory.putIfAbsent(category, () => {}).add(type);

    // Index slot types for smart suggestions
    try {
      final sample = factory();
      for (final input in sample.inputs) {
        final typeStr = input.type.toString();
        _slotTypeInputNodes.putIfAbsent(typeStr, () => {}).add(type);
      }
      for (final output in sample.outputs) {
        final typeStr = output.type.toString();
        _slotTypeOutputNodes.putIfAbsent(typeStr, () => {}).add(type);
      }
    } catch (_) {
      // Ignore errors during sampling
    }
  }

  /// Unregister a node type
  void unregisterNodeType(String type) {
    _nodeTypes.remove(type);
    _nodeTitles.remove(type);
    _nodeDescriptions.remove(type);

    // Remove from category
    final category = type.contains('/') ? type.split('/').first : 'other';
    _nodeTypesByCategory[category]?.remove(type);

    // Remove from slot type indexes
    for (final set in _slotTypeInputNodes.values) {
      set.remove(type);
    }
    for (final set in _slotTypeOutputNodes.values) {
      set.remove(type);
    }
  }

  /// Create a node by type
  LGNode? createNode(String type, {String? title}) {
    final factory = _nodeTypes[type];
    if (factory == null) return null;

    final node = factory();
    if (title != null) node.title = title;
    return node;
  }

  /// Check if a type is registered
  bool hasNodeType(String type) => _nodeTypes.containsKey(type);

  /// Get the factory for a type
  LGNodeFactory? getNodeFactory(String type) => _nodeTypes[type];

  /// Get all registered types
  List<String> getNodeTypes() => _nodeTypes.keys.toList();

  /// Get node title
  String? getNodeTitle(String type) => _nodeTitles[type];

  /// Get node description
  String? getNodeDescription(String type) => _nodeDescriptions[type];

  /// Get node type info as a map
  Map<String, dynamic>? getNodeTypeInfo(String type) {
    if (!hasNodeType(type)) return null;
    return {
      'type': type,
      'title': _nodeTitles[type] ?? type.split('/').last,
      'description': _nodeDescriptions[type],
      'category': type.contains('/') ? type.split('/').first : 'other',
    };
  }

  /// Get types in a category
  List<String> getNodeTypesInCategory(String category) =>
      _nodeTypesByCategory[category]?.toList() ?? [];

  /// Get all categories
  List<String> getCategories() => _nodeTypesByCategory.keys.toList();

  /// Get compatible node types for a slot (nodes that can connect)
  List<String> getCompatibleNodes(String slotType, SlotDirection direction) {
    if (direction == SlotDirection.input) {
      // Looking for nodes with outputs of this type
      return _slotTypeOutputNodes[slotType]?.toList() ?? [];
    } else {
      // Looking for nodes with inputs of this type
      return _slotTypeInputNodes[slotType]?.toList() ?? [];
    }
  }

  /// Search node types by query
  List<String> searchNodeTypes(String query) {
    if (query.isEmpty) return getNodeTypes();

    final lowerQuery = query.toLowerCase();
    return _nodeTypes.keys.where((type) {
      if (type.toLowerCase().contains(lowerQuery)) return true;
      final title = _nodeTitles[type];
      if (title != null && title.toLowerCase().contains(lowerQuery)) return true;
      final desc = _nodeDescriptions[type];
      if (desc != null && desc.toLowerCase().contains(lowerQuery)) return true;
      return false;
    }).toList();
  }

  /// Clear all registrations
  void clear() {
    _nodeTypes.clear();
    _nodeTypesByCategory.clear();
    _slotTypeInputNodes.clear();
    _slotTypeOutputNodes.clear();
    _nodeTitles.clear();
    _nodeDescriptions.clear();
  }

  /// Wrap a simple function as a node type
  void wrapFunctionAsNode(
    String type,
    Function function,
    List<String> inputTypes,
    String outputType, {
    String? title,
    String? description,
  }) {
    registerNodeType(
      type,
      () => _FunctionNode(
        type: type,
        function: function,
        inputTypes: inputTypes,
        outputType: outputType,
      ),
      title: title,
      description: description,
    );
  }
}

/// Node that wraps a simple function
class _FunctionNode extends LGNode {
  final Function function;
  final List<String> inputTypes;
  final String outputType;

  _FunctionNode({
    required String type,
    required this.function,
    required this.inputTypes,
    required this.outputType,
  }) : super(id: 0, type: type) {
    // Add inputs
    for (int i = 0; i < inputTypes.length; i++) {
      addInput('input_$i', inputTypes[i]);
    }

    // Add output
    addOutput('output', outputType);
  }

  @override
  void onExecute() {
    // Gather input values
    final args = <dynamic>[];
    for (int i = 0; i < inputs.length; i++) {
      args.add(getInputData(i));
    }

    // Call function
    try {
      final result = Function.apply(function, args);
      setOutputData(0, result);
    } catch (e) {
      // Handle error
    }
  }
}

/// Global registry accessor
LiteGraphRegistry get litegraph => LiteGraphRegistry.instance;
