import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../core/graph/registry.dart';

/// Compare two values
class LGCompareNode extends LGNode {
  LGCompareNode() : super(id: 0, type: 'logic/compare', title: 'Compare') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.boolean);
    addWidget(
      LGWidgetType.combo,
      'op',
      '==',
      options: {
        'property': 'op',
        'values': ['==', '!=', '<', '>', '<=', '>='],
      },
    );
    properties['op'] = '==';
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 0).toDouble();
    final op = properties['op'] as String? ?? '==';

    bool result;
    switch (op) {
      case '==':
        result = a == b;
        break;
      case '!=':
        result = a != b;
        break;
      case '<':
        result = a < b;
        break;
      case '>':
        result = a > b;
        break;
      case '<=':
        result = a <= b;
        break;
      case '>=':
        result = a >= b;
        break;
      default:
        result = false;
    }

    setOutputData(0, result);
  }
}

/// AND gate
class LGAndNode extends LGNode {
  LGAndNode() : super(id: 0, type: 'logic/and', title: 'AND') {
    addInput('A', LGSlotTypes.boolean);
    addInput('B', LGSlotTypes.boolean);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final a = getInputData<bool>(0) ?? false;
    final b = getInputData<bool>(1) ?? false;
    setOutputData(0, a && b);
  }
}

/// OR gate
class LGOrNode extends LGNode {
  LGOrNode() : super(id: 0, type: 'logic/or', title: 'OR') {
    addInput('A', LGSlotTypes.boolean);
    addInput('B', LGSlotTypes.boolean);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final a = getInputData<bool>(0) ?? false;
    final b = getInputData<bool>(1) ?? false;
    setOutputData(0, a || b);
  }
}

/// NOT gate
class LGNotNode extends LGNode {
  LGNotNode() : super(id: 0, type: 'logic/not', title: 'NOT') {
    addInput('value', LGSlotTypes.boolean);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final value = getInputData<bool>(0) ?? false;
    setOutputData(0, !value);
  }
}

/// XOR gate
class LGXorNode extends LGNode {
  LGXorNode() : super(id: 0, type: 'logic/xor', title: 'XOR') {
    addInput('A', LGSlotTypes.boolean);
    addInput('B', LGSlotTypes.boolean);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final a = getInputData<bool>(0) ?? false;
    final b = getInputData<bool>(1) ?? false;
    setOutputData(0, a ^ b);
  }
}

/// Condition (if/else) node
class LGConditionNode extends LGNode {
  LGConditionNode() : super(id: 0, type: 'logic/condition', title: 'Condition') {
    addInput('condition', LGSlotTypes.boolean);
    addInput('true', LGSlotTypes.wildcard);
    addInput('false', LGSlotTypes.wildcard);
    addOutput('result', LGSlotTypes.wildcard);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final condition = getInputData<bool>(0) ?? false;
    final trueVal = getInputData(1);
    final falseVal = getInputData(2);
    setOutputData(0, condition ? trueVal : falseVal);
  }
}

/// Gate node (passes through based on condition)
class LGGateNode extends LGNode {
  LGGateNode() : super(id: 0, type: 'logic/gate', title: 'Gate') {
    addInput('value', LGSlotTypes.wildcard);
    addInput('gate', LGSlotTypes.boolean);
    addOutput('output', LGSlotTypes.wildcard);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final gate = getInputData<bool>(1) ?? true;
    if (gate) {
      setOutputData(0, getInputData(0));
    }
  }
}

/// Switch node (selects from multiple inputs)
class LGSwitchNode extends LGNode {
  LGSwitchNode() : super(id: 0, type: 'logic/switch', title: 'Switch') {
    addInput('index', LGSlotTypes.number);
    addInput('A', LGSlotTypes.wildcard);
    addInput('B', LGSlotTypes.wildcard);
    addInput('C', LGSlotTypes.wildcard);
    addOutput('output', LGSlotTypes.wildcard);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final index = (getInputData<num>(0) ?? 0).toInt();
    final clampedIndex = index.clamp(0, inputs.length - 2);
    setOutputData(0, getInputData(clampedIndex + 1));
  }
}

/// Is Null check
class LGIsNullNode extends LGNode {
  LGIsNullNode() : super(id: 0, type: 'logic/isNull', title: 'Is Null') {
    addInput('value', LGSlotTypes.wildcard);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final value = getInputData(0);
    setOutputData(0, value == null);
  }
}

/// Boolean to number
class LGBoolToNumberNode extends LGNode {
  LGBoolToNumberNode() : super(id: 0, type: 'logic/boolToNumber', title: 'Bool→Number') {
    addInput('value', LGSlotTypes.boolean);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final value = getInputData<bool>(0) ?? false;
    setOutputData(0, value ? 1.0 : 0.0);
  }
}

/// Number to boolean
class LGNumberToBoolNode extends LGNode {
  LGNumberToBoolNode() : super(id: 0, type: 'logic/numberToBool', title: 'Number→Bool') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, value != 0);
  }
}

/// Equals (any type)
class LGEqualsNode extends LGNode {
  LGEqualsNode() : super(id: 0, type: 'logic/equals', title: 'Equals') {
    addInput('A', LGSlotTypes.wildcard);
    addInput('B', LGSlotTypes.wildcard);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onExecute() {
    final a = getInputData(0);
    final b = getInputData(1);
    setOutputData(0, a == b);
  }
}

/// Latch (holds value until reset)
class LGLatchNode extends LGNode {
  dynamic _latchedValue;

  LGLatchNode() : super(id: 0, type: 'logic/latch', title: 'Latch') {
    addInput('set', LGSlotTypes.action);
    addInput('value', LGSlotTypes.wildcard);
    addInput('reset', LGSlotTypes.action);
    addOutput('output', LGSlotTypes.wildcard);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF553355);
  }

  @override
  void onAction(String actionName, dynamic param) {
    if (inputs[0].linkId != null) {
      // Set action
      _latchedValue = getInputData(1);
    } else if (inputs[2].linkId != null) {
      // Reset action
      _latchedValue = null;
    }
  }

  @override
  void onExecute() {
    setOutputData(0, _latchedValue);
  }
}

/// Register all logic nodes
void registerLogicNodes() {
  final registry = LiteGraphRegistry.instance;

  registry.registerNodeType('logic/compare', () => LGCompareNode(),
      title: 'Compare', description: 'Compare two numbers');
  registry.registerNodeType('logic/and', () => LGAndNode(),
      title: 'AND', description: 'Logical AND gate');
  registry.registerNodeType('logic/or', () => LGOrNode(),
      title: 'OR', description: 'Logical OR gate');
  registry.registerNodeType('logic/not', () => LGNotNode(),
      title: 'NOT', description: 'Logical NOT gate');
  registry.registerNodeType('logic/xor', () => LGXorNode(),
      title: 'XOR', description: 'Logical XOR gate');
  registry.registerNodeType('logic/condition', () => LGConditionNode(),
      title: 'Condition', description: 'If-else selection');
  registry.registerNodeType('logic/gate', () => LGGateNode(),
      title: 'Gate', description: 'Pass through if gate is true');
  registry.registerNodeType('logic/switch', () => LGSwitchNode(),
      title: 'Switch', description: 'Select from multiple inputs');
  registry.registerNodeType('logic/isNull', () => LGIsNullNode(),
      title: 'Is Null', description: 'Check if value is null');
  registry.registerNodeType('logic/boolToNumber', () => LGBoolToNumberNode(),
      title: 'Bool to Number', description: 'Convert boolean to 0/1');
  registry.registerNodeType('logic/numberToBool', () => LGNumberToBoolNode(),
      title: 'Number to Bool', description: 'Convert number to boolean');
  registry.registerNodeType('logic/equals', () => LGEqualsNode(),
      title: 'Equals', description: 'Check if values are equal');
  registry.registerNodeType('logic/latch', () => LGLatchNode(),
      title: 'Latch', description: 'Hold value until reset');
}
