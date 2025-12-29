import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../core/graph/registry.dart';

/// Add two numbers
class LGSumNode extends LGNode {
  LGSumNode() : super(id: 0, type: 'math/sum', title: 'Sum') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('Result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 0).toDouble();
    setOutputData(0, a + b);
  }
}

/// Subtract two numbers
class LGSubtractNode extends LGNode {
  LGSubtractNode() : super(id: 0, type: 'math/subtract', title: 'Subtract') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('Result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 0).toDouble();
    setOutputData(0, a - b);
  }
}

/// Multiply two numbers
class LGMultiplyNode extends LGNode {
  LGMultiplyNode() : super(id: 0, type: 'math/multiply', title: 'Multiply') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('Result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 1).toDouble();
    final b = (getInputData<num>(1) ?? 1).toDouble();
    setOutputData(0, a * b);
  }
}

/// Divide two numbers
class LGDivideNode extends LGNode {
  LGDivideNode() : super(id: 0, type: 'math/divide', title: 'Divide') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('Result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 1).toDouble();
    setOutputData(0, b != 0 ? a / b : 0);
  }
}

/// Modulo operation
class LGModuloNode extends LGNode {
  LGModuloNode() : super(id: 0, type: 'math/modulo', title: 'Modulo') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('Result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 1).toDouble();
    setOutputData(0, b != 0 ? a % b : 0);
  }
}

/// Power operation
class LGPowerNode extends LGNode {
  LGPowerNode() : super(id: 0, type: 'math/power', title: 'Power') {
    addInput('Base', LGSlotTypes.number);
    addInput('Exp', LGSlotTypes.number);
    addOutput('Result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final base = (getInputData<num>(0) ?? 0).toDouble();
    final exp = (getInputData<num>(1) ?? 1).toDouble();
    setOutputData(0, math.pow(base, exp));
  }
}

/// Square root
class LGSqrtNode extends LGNode {
  LGSqrtNode() : super(id: 0, type: 'math/sqrt', title: 'Sqrt') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, value >= 0 ? math.sqrt(value) : 0);
  }
}

/// Absolute value
class LGAbsNode extends LGNode {
  LGAbsNode() : super(id: 0, type: 'math/abs', title: 'Abs') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, value.abs());
  }
}

/// Negate value
class LGNegateNode extends LGNode {
  LGNegateNode() : super(id: 0, type: 'math/negate', title: 'Negate') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, -value);
  }
}

/// Clamp value between min and max
class LGClampNode extends LGNode {
  LGClampNode() : super(id: 0, type: 'math/clamp', title: 'Clamp') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    addWidget(LGWidgetType.number, 'min', 0.0, options: {'property': 'min'});
    addWidget(LGWidgetType.number, 'max', 1.0, options: {'property': 'max'});
    properties['min'] = 0.0;
    properties['max'] = 1.0;
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    final min = (properties['min'] as num?)?.toDouble() ?? 0;
    final max = (properties['max'] as num?)?.toDouble() ?? 1;
    setOutputData(0, value.clamp(min, max));
  }
}

/// Map value from one range to another
class LGMapRangeNode extends LGNode {
  LGMapRangeNode() : super(id: 0, type: 'math/mapRange', title: 'Map Range') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    addWidget(LGWidgetType.number, 'inMin', 0.0, options: {'property': 'inMin'});
    addWidget(LGWidgetType.number, 'inMax', 1.0, options: {'property': 'inMax'});
    addWidget(LGWidgetType.number, 'outMin', 0.0, options: {'property': 'outMin'});
    addWidget(LGWidgetType.number, 'outMax', 100.0, options: {'property': 'outMax'});
    properties['inMin'] = 0.0;
    properties['inMax'] = 1.0;
    properties['outMin'] = 0.0;
    properties['outMax'] = 100.0;
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    final inMin = (properties['inMin'] as num?)?.toDouble() ?? 0;
    final inMax = (properties['inMax'] as num?)?.toDouble() ?? 1;
    final outMin = (properties['outMin'] as num?)?.toDouble() ?? 0;
    final outMax = (properties['outMax'] as num?)?.toDouble() ?? 1;

    final normalized = (value - inMin) / (inMax - inMin);
    final result = outMin + normalized * (outMax - outMin);
    setOutputData(0, result);
  }
}

/// Linear interpolation
class LGLerpNode extends LGNode {
  LGLerpNode() : super(id: 0, type: 'math/lerp', title: 'Lerp') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addInput('t', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 1).toDouble();
    final t = (getInputData<num>(2) ?? 0.5).toDouble();
    setOutputData(0, a + (b - a) * t);
  }
}

/// Sine function
class LGSinNode extends LGNode {
  LGSinNode() : super(id: 0, type: 'math/sin', title: 'Sin') {
    addInput('angle', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final angle = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, math.sin(angle));
  }
}

/// Cosine function
class LGCosNode extends LGNode {
  LGCosNode() : super(id: 0, type: 'math/cos', title: 'Cos') {
    addInput('angle', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final angle = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, math.cos(angle));
  }
}

/// Tangent function
class LGTanNode extends LGNode {
  LGTanNode() : super(id: 0, type: 'math/tan', title: 'Tan') {
    addInput('angle', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final angle = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, math.tan(angle));
  }
}

/// Arc sine function
class LGAsinNode extends LGNode {
  LGAsinNode() : super(id: 0, type: 'math/asin', title: 'Asin') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble().clamp(-1.0, 1.0);
    setOutputData(0, math.asin(value));
  }
}

/// Arc cosine function
class LGAcosNode extends LGNode {
  LGAcosNode() : super(id: 0, type: 'math/acos', title: 'Acos') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble().clamp(-1.0, 1.0);
    setOutputData(0, math.acos(value));
  }
}

/// Arc tangent function
class LGAtanNode extends LGNode {
  LGAtanNode() : super(id: 0, type: 'math/atan', title: 'Atan') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, math.atan(value));
  }
}

/// Atan2 function
class LGAtan2Node extends LGNode {
  LGAtan2Node() : super(id: 0, type: 'math/atan2', title: 'Atan2') {
    addInput('y', LGSlotTypes.number);
    addInput('x', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF445566);
  }

  @override
  void onExecute() {
    final y = (getInputData<num>(0) ?? 0).toDouble();
    final x = (getInputData<num>(1) ?? 1).toDouble();
    setOutputData(0, math.atan2(y, x));
  }
}

/// Floor function
class LGFloorNode extends LGNode {
  LGFloorNode() : super(id: 0, type: 'math/floor', title: 'Floor') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, value.floor());
  }
}

/// Ceil function
class LGCeilNode extends LGNode {
  LGCeilNode() : super(id: 0, type: 'math/ceil', title: 'Ceil') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, value.ceil());
  }
}

/// Round function
class LGRoundNode extends LGNode {
  LGRoundNode() : super(id: 0, type: 'math/round', title: 'Round') {
    addInput('value', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final value = (getInputData<num>(0) ?? 0).toDouble();
    setOutputData(0, value.round());
  }
}

/// Random number generator
class LGRandomNode extends LGNode {
  final math.Random _random = math.Random();

  LGRandomNode() : super(id: 0, type: 'math/random', title: 'Random') {
    addOutput('value', LGSlotTypes.number);
    addWidget(LGWidgetType.number, 'min', 0.0, options: {'property': 'min'});
    addWidget(LGWidgetType.number, 'max', 1.0, options: {'property': 'max'});
    properties['min'] = 0.0;
    properties['max'] = 1.0;
    bgcolor = const Color(0xFF554433);
  }

  @override
  void onExecute() {
    final min = (properties['min'] as num?)?.toDouble() ?? 0;
    final max = (properties['max'] as num?)?.toDouble() ?? 1;
    setOutputData(0, min + _random.nextDouble() * (max - min));
  }
}

/// Min of two values
class LGMinNode extends LGNode {
  LGMinNode() : super(id: 0, type: 'math/min', title: 'Min') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 0).toDouble();
    setOutputData(0, math.min(a, b));
  }
}

/// Max of two values
class LGMaxNode extends LGNode {
  LGMaxNode() : super(id: 0, type: 'math/max', title: 'Max') {
    addInput('A', LGSlotTypes.number);
    addInput('B', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.number);
    bgcolor = const Color(0xFF335544);
  }

  @override
  void onExecute() {
    final a = (getInputData<num>(0) ?? 0).toDouble();
    final b = (getInputData<num>(1) ?? 0).toDouble();
    setOutputData(0, math.max(a, b));
  }
}

/// Register all math nodes
void registerMathNodes() {
  final registry = LiteGraphRegistry.instance;

  // Basic operations
  registry.registerNodeType('math/sum', () => LGSumNode(),
      title: 'Sum', description: 'Add two numbers');
  registry.registerNodeType('math/subtract', () => LGSubtractNode(),
      title: 'Subtract', description: 'Subtract B from A');
  registry.registerNodeType('math/multiply', () => LGMultiplyNode(),
      title: 'Multiply', description: 'Multiply two numbers');
  registry.registerNodeType('math/divide', () => LGDivideNode(),
      title: 'Divide', description: 'Divide A by B');
  registry.registerNodeType('math/modulo', () => LGModuloNode(),
      title: 'Modulo', description: 'Remainder of A divided by B');
  registry.registerNodeType('math/power', () => LGPowerNode(),
      title: 'Power', description: 'Raise base to exponent');

  // Unary operations
  registry.registerNodeType('math/sqrt', () => LGSqrtNode(),
      title: 'Square Root', description: 'Square root of value');
  registry.registerNodeType('math/abs', () => LGAbsNode(),
      title: 'Absolute', description: 'Absolute value');
  registry.registerNodeType('math/negate', () => LGNegateNode(),
      title: 'Negate', description: 'Negate value');

  // Range operations
  registry.registerNodeType('math/clamp', () => LGClampNode(),
      title: 'Clamp', description: 'Clamp value between min and max');
  registry.registerNodeType('math/mapRange', () => LGMapRangeNode(),
      title: 'Map Range', description: 'Map value from one range to another');
  registry.registerNodeType('math/lerp', () => LGLerpNode(),
      title: 'Lerp', description: 'Linear interpolation');
  registry.registerNodeType('math/min', () => LGMinNode(),
      title: 'Min', description: 'Minimum of two values');
  registry.registerNodeType('math/max', () => LGMaxNode(),
      title: 'Max', description: 'Maximum of two values');

  // Trigonometry
  registry.registerNodeType('math/sin', () => LGSinNode(),
      title: 'Sine', description: 'Sine of angle (radians)');
  registry.registerNodeType('math/cos', () => LGCosNode(),
      title: 'Cosine', description: 'Cosine of angle (radians)');
  registry.registerNodeType('math/tan', () => LGTanNode(),
      title: 'Tangent', description: 'Tangent of angle (radians)');
  registry.registerNodeType('math/asin', () => LGAsinNode(),
      title: 'Arc Sine', description: 'Arc sine');
  registry.registerNodeType('math/acos', () => LGAcosNode(),
      title: 'Arc Cosine', description: 'Arc cosine');
  registry.registerNodeType('math/atan', () => LGAtanNode(),
      title: 'Arc Tangent', description: 'Arc tangent');
  registry.registerNodeType('math/atan2', () => LGAtan2Node(),
      title: 'Atan2', description: 'Arc tangent of y/x');

  // Rounding
  registry.registerNodeType('math/floor', () => LGFloorNode(),
      title: 'Floor', description: 'Round down');
  registry.registerNodeType('math/ceil', () => LGCeilNode(),
      title: 'Ceil', description: 'Round up');
  registry.registerNodeType('math/round', () => LGRoundNode(),
      title: 'Round', description: 'Round to nearest');

  // Random
  registry.registerNodeType('math/random', () => LGRandomNode(),
      title: 'Random', description: 'Random number in range');
}
