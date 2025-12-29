import 'package:flutter_test/flutter_test.dart';
import 'package:litegraph_dart/litegraph_dart.dart';

void main() {
  setUpAll(() {
    registerAllNodes();
  });

  group('Math Nodes', () {
    test('sum node adds correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode()..setWidgetValue('value', 10.0);
      final const2 = LGConstNode()..setWidgetValue('value', 5.0);
      final sum = LGSumNode();

      graph.add(const1);
      graph.add(const2);
      graph.add(sum);

      graph.connect(const1.id, 0, sum.id, 0);
      graph.connect(const2.id, 0, sum.id, 1);
      graph.runStep(1);

      expect(sum.getOutputData(0), 15.0);
    });

    test('multiply node multiplies correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode()..setWidgetValue('value', 4.0);
      final const2 = LGConstNode()..setWidgetValue('value', 3.0);
      final multiply = LGMultiplyNode();

      graph.add(const1);
      graph.add(const2);
      graph.add(multiply);

      graph.connect(const1.id, 0, multiply.id, 0);
      graph.connect(const2.id, 0, multiply.id, 1);
      graph.runStep(1);

      expect(multiply.getOutputData(0), 12.0);
    });

    test('clamp node clamps correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode()..setWidgetValue('value', 150.0);
      final clamp = LGClampNode();
      clamp.properties['min'] = 0.0;
      clamp.properties['max'] = 100.0;

      graph.add(const1);
      graph.add(clamp);

      graph.connect(const1.id, 0, clamp.id, 0);
      graph.runStep(1);

      expect(clamp.getOutputData(0), 100.0);
    });
  });

  group('Logic Nodes', () {
    test('compare node works correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode()..setWidgetValue('value', 10.0);
      final const2 = LGConstNode()..setWidgetValue('value', 5.0);
      final compare = LGCompareNode();
      compare.properties['op'] = '>';

      graph.add(const1);
      graph.add(const2);
      graph.add(compare);

      graph.connect(const1.id, 0, compare.id, 0);
      graph.connect(const2.id, 0, compare.id, 1);
      graph.runStep(1);

      expect(compare.getOutputData(0), true);
    });

    test('AND node works correctly', () {
      final graph = LGGraph();
      final bool1 = LGConstBoolNode()..setWidgetValue('value', true);
      final bool2 = LGConstBoolNode()..setWidgetValue('value', false);
      final and = LGAndNode();

      graph.add(bool1);
      graph.add(bool2);
      graph.add(and);

      graph.connect(bool1.id, 0, and.id, 0);
      graph.connect(bool2.id, 0, and.id, 1);
      graph.runStep(1);

      expect(and.getOutputData(0), false);
    });

    test('NOT node inverts correctly', () {
      final graph = LGGraph();
      final bool1 = LGConstBoolNode()..setWidgetValue('value', true);
      final not = LGNotNode();

      graph.add(bool1);
      graph.add(not);

      graph.connect(bool1.id, 0, not.id, 0);
      graph.runStep(1);

      expect(not.getOutputData(0), false);
    });

    test('condition node selects correctly', () {
      final graph = LGGraph();
      final condition = LGConstBoolNode()..setWidgetValue('value', true);
      final trueVal = LGConstNode()..setWidgetValue('value', 100.0);
      final falseVal = LGConstNode()..setWidgetValue('value', 0.0);
      final condNode = LGConditionNode();

      graph.add(condition);
      graph.add(trueVal);
      graph.add(falseVal);
      graph.add(condNode);

      graph.connect(condition.id, 0, condNode.id, 0);
      graph.connect(trueVal.id, 0, condNode.id, 1);
      graph.connect(falseVal.id, 0, condNode.id, 2);
      graph.runStep(1);

      expect(condNode.getOutputData(0), 100.0);
    });
  });

  group('String Nodes', () {
    test('concat node concatenates strings', () {
      final graph = LGGraph();
      final str1 = LGConstStringNode()..setWidgetValue('value', 'Hello');
      final str2 = LGConstStringNode()..setWidgetValue('value', ' World');
      final concat = LGConcatNode();

      graph.add(str1);
      graph.add(str2);
      graph.add(concat);

      graph.connect(str1.id, 0, concat.id, 0);
      graph.connect(str2.id, 0, concat.id, 1);
      graph.runStep(1);

      expect(concat.getOutputData(0), 'Hello World');
    });

    test('uppercase node works correctly', () {
      final graph = LGGraph();
      final str = LGConstStringNode()..setWidgetValue('value', 'hello');
      final upper = LGUppercaseNode();

      graph.add(str);
      graph.add(upper);

      graph.connect(str.id, 0, upper.id, 0);
      graph.runStep(1);

      expect(upper.getOutputData(0), 'HELLO');
    });
  });

  group('Event Nodes', () {
    test('counter node counts events', () {
      final graph = LGGraph();
      final trigger = LGButtonTriggerNode();
      final counter = LGCounterNode();

      graph.add(trigger);
      graph.add(counter);

      graph.connect(trigger.id, 0, counter.id, 0);

      // Trigger multiple times
      trigger.triggerSlot(0, null);
      trigger.triggerSlot(0, null);
      trigger.triggerSlot(0, null);

      counter.executePendingActions();
      counter.executePendingActions();
      counter.executePendingActions();

      graph.runStep(1);

      expect(counter.getOutputData(0), 3);
    });
  });

  group('Data Flow', () {
    test('chained operations work correctly', () {
      // Test: (5 + 3) * 2 = 16
      final graph = LGGraph();
      final const1 = LGConstNode()..setWidgetValue('value', 5.0);
      final const2 = LGConstNode()..setWidgetValue('value', 3.0);
      final const3 = LGConstNode()..setWidgetValue('value', 2.0);
      final sum = LGSumNode();
      final multiply = LGMultiplyNode();

      graph.add(const1);
      graph.add(const2);
      graph.add(const3);
      graph.add(sum);
      graph.add(multiply);

      graph.connect(const1.id, 0, sum.id, 0);
      graph.connect(const2.id, 0, sum.id, 1);
      graph.connect(sum.id, 0, multiply.id, 0);
      graph.connect(const3.id, 0, multiply.id, 1);

      graph.runStep(1);

      expect(multiply.getOutputData(0), 16.0);
    });
  });
}
