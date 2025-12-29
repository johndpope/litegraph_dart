import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../core/graph/registry.dart';

/// Concatenate strings
class LGConcatNode extends LGNode {
  LGConcatNode() : super(id: 0, type: 'string/concat', title: 'Concat') {
    addInput('A', LGSlotTypes.string);
    addInput('B', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.string);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final a = getInputData<String>(0) ?? '';
    final b = getInputData<String>(1) ?? '';
    setOutputData(0, a + b);
  }
}

/// To string conversion
class LGToStringNode extends LGNode {
  LGToStringNode() : super(id: 0, type: 'string/toString', title: 'To String') {
    addInput('value', LGSlotTypes.wildcard);
    addOutput('string', LGSlotTypes.string);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final value = getInputData(0);
    setOutputData(0, value?.toString() ?? '');
  }
}

/// String length
class LGStringLengthNode extends LGNode {
  LGStringLengthNode() : super(id: 0, type: 'string/length', title: 'Length') {
    addInput('string', LGSlotTypes.string);
    addOutput('length', LGSlotTypes.number);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    setOutputData(0, str.length.toDouble());
  }
}

/// Substring
class LGSubstringNode extends LGNode {
  LGSubstringNode() : super(id: 0, type: 'string/substring', title: 'Substring') {
    addInput('string', LGSlotTypes.string);
    addInput('start', LGSlotTypes.number);
    addInput('length', LGSlotTypes.number);
    addOutput('result', LGSlotTypes.string);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final start = (getInputData<num>(1) ?? 0).toInt().clamp(0, str.length);
    final length = (getInputData<num>(2) ?? str.length).toInt();
    final end = (start + length).clamp(start, str.length);
    setOutputData(0, str.substring(start, end));
  }
}

/// String split
class LGSplitNode extends LGNode {
  LGSplitNode() : super(id: 0, type: 'string/split', title: 'Split') {
    addInput('string', LGSlotTypes.string);
    addOutput('parts', LGSlotTypes.array);
    addWidget(
      LGWidgetType.string,
      'separator',
      ',',
      options: {'property': 'separator'},
    );
    properties['separator'] = ',';
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final separator = properties['separator'] as String? ?? ',';
    setOutputData(0, str.split(separator));
  }
}

/// String join
class LGJoinNode extends LGNode {
  LGJoinNode() : super(id: 0, type: 'string/join', title: 'Join') {
    addInput('parts', LGSlotTypes.array);
    addOutput('string', LGSlotTypes.string);
    addWidget(
      LGWidgetType.string,
      'separator',
      ', ',
      options: {'property': 'separator'},
    );
    properties['separator'] = ', ';
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final parts = getInputData<List>(0) ?? [];
    final separator = properties['separator'] as String? ?? ', ';
    setOutputData(0, parts.map((e) => e.toString()).join(separator));
  }
}

/// String replace
class LGReplaceNode extends LGNode {
  LGReplaceNode() : super(id: 0, type: 'string/replace', title: 'Replace') {
    addInput('string', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.string);
    addWidget(
      LGWidgetType.string,
      'find',
      '',
      options: {'property': 'find'},
    );
    addWidget(
      LGWidgetType.string,
      'replace',
      '',
      options: {'property': 'replace'},
    );
    properties['find'] = '';
    properties['replace'] = '';
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final find = properties['find'] as String? ?? '';
    final replace = properties['replace'] as String? ?? '';
    setOutputData(0, str.replaceAll(find, replace));
  }
}

/// Uppercase
class LGUppercaseNode extends LGNode {
  LGUppercaseNode() : super(id: 0, type: 'string/uppercase', title: 'Uppercase') {
    addInput('string', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.string);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    setOutputData(0, str.toUpperCase());
  }
}

/// Lowercase
class LGLowercaseNode extends LGNode {
  LGLowercaseNode() : super(id: 0, type: 'string/lowercase', title: 'Lowercase') {
    addInput('string', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.string);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    setOutputData(0, str.toLowerCase());
  }
}

/// Trim whitespace
class LGTrimNode extends LGNode {
  LGTrimNode() : super(id: 0, type: 'string/trim', title: 'Trim') {
    addInput('string', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.string);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    setOutputData(0, str.trim());
  }
}

/// Contains check
class LGContainsNode extends LGNode {
  LGContainsNode() : super(id: 0, type: 'string/contains', title: 'Contains') {
    addInput('string', LGSlotTypes.string);
    addInput('search', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final search = getInputData<String>(1) ?? '';
    setOutputData(0, str.contains(search));
  }
}

/// Starts with check
class LGStartsWithNode extends LGNode {
  LGStartsWithNode() : super(id: 0, type: 'string/startsWith', title: 'Starts With') {
    addInput('string', LGSlotTypes.string);
    addInput('prefix', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final prefix = getInputData<String>(1) ?? '';
    setOutputData(0, str.startsWith(prefix));
  }
}

/// Ends with check
class LGEndsWithNode extends LGNode {
  LGEndsWithNode() : super(id: 0, type: 'string/endsWith', title: 'Ends With') {
    addInput('string', LGSlotTypes.string);
    addInput('suffix', LGSlotTypes.string);
    addOutput('result', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final suffix = getInputData<String>(1) ?? '';
    setOutputData(0, str.endsWith(suffix));
  }
}

/// Parse number from string
class LGParseNumberNode extends LGNode {
  LGParseNumberNode() : super(id: 0, type: 'string/parseNumber', title: 'Parse Number') {
    addInput('string', LGSlotTypes.string);
    addOutput('number', LGSlotTypes.number);
    addOutput('valid', LGSlotTypes.boolean);
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final str = getInputData<String>(0) ?? '';
    final parsedNum = double.tryParse(str);
    setOutputData(0, parsedNum ?? 0);
    setOutputData(1, parsedNum != null);
  }
}

/// Format number as string
class LGFormatNumberNode extends LGNode {
  LGFormatNumberNode() : super(id: 0, type: 'string/formatNumber', title: 'Format Number') {
    addInput('number', LGSlotTypes.number);
    addOutput('string', LGSlotTypes.string);
    addWidget(
      LGWidgetType.number,
      'decimals',
      2.0,
      options: {'property': 'decimals', 'min': 0.0, 'max': 10.0},
    );
    properties['decimals'] = 2;
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    final number = (getInputData<num>(0) ?? 0).toDouble();
    final decimals = (properties['decimals'] as num?)?.toInt() ?? 2;
    setOutputData(0, number.toStringAsFixed(decimals));
  }
}

/// Template string (simple variable substitution)
class LGTemplateNode extends LGNode {
  LGTemplateNode() : super(id: 0, type: 'string/template', title: 'Template') {
    addInput('var1', LGSlotTypes.wildcard);
    addInput('var2', LGSlotTypes.wildcard);
    addInput('var3', LGSlotTypes.wildcard);
    addOutput('result', LGSlotTypes.string);
    addWidget(
      LGWidgetType.string,
      'template',
      '{0} + {1} = {2}',
      options: {'property': 'template'},
    );
    properties['template'] = '{0} + {1} = {2}';
    bgcolor = const Color(0xFF446633);
  }

  @override
  void onExecute() {
    var template = properties['template'] as String? ?? '';

    for (int i = 0; i < inputs.length; i++) {
      final value = getInputData(i)?.toString() ?? '';
      template = template.replaceAll('{$i}', value);
    }

    setOutputData(0, template);
  }
}

/// Register all string nodes
void registerStringNodes() {
  final registry = LiteGraphRegistry.instance;

  registry.registerNodeType('string/concat', () => LGConcatNode(),
      title: 'Concat', description: 'Concatenate two strings');
  registry.registerNodeType('string/toString', () => LGToStringNode(),
      title: 'To String', description: 'Convert value to string');
  registry.registerNodeType('string/length', () => LGStringLengthNode(),
      title: 'Length', description: 'Get string length');
  registry.registerNodeType('string/substring', () => LGSubstringNode(),
      title: 'Substring', description: 'Extract part of string');
  registry.registerNodeType('string/split', () => LGSplitNode(),
      title: 'Split', description: 'Split string by separator');
  registry.registerNodeType('string/join', () => LGJoinNode(),
      title: 'Join', description: 'Join array into string');
  registry.registerNodeType('string/replace', () => LGReplaceNode(),
      title: 'Replace', description: 'Replace text in string');
  registry.registerNodeType('string/uppercase', () => LGUppercaseNode(),
      title: 'Uppercase', description: 'Convert to uppercase');
  registry.registerNodeType('string/lowercase', () => LGLowercaseNode(),
      title: 'Lowercase', description: 'Convert to lowercase');
  registry.registerNodeType('string/trim', () => LGTrimNode(),
      title: 'Trim', description: 'Trim whitespace');
  registry.registerNodeType('string/contains', () => LGContainsNode(),
      title: 'Contains', description: 'Check if string contains text');
  registry.registerNodeType('string/startsWith', () => LGStartsWithNode(),
      title: 'Starts With', description: 'Check if string starts with prefix');
  registry.registerNodeType('string/endsWith', () => LGEndsWithNode(),
      title: 'Ends With', description: 'Check if string ends with suffix');
  registry.registerNodeType('string/parseNumber', () => LGParseNumberNode(),
      title: 'Parse Number', description: 'Parse number from string');
  registry.registerNodeType('string/formatNumber', () => LGFormatNumberNode(),
      title: 'Format Number', description: 'Format number as string');
  registry.registerNodeType('string/template', () => LGTemplateNode(),
      title: 'Template', description: 'String template with variables');
}
