import 'package:flutter_test/flutter_test.dart';
import 'package:litegraph_dart/litegraph_dart.dart';

void main() {
  setUpAll(() {
    registerAllNodes();
  });

  group('LGGraph', () {
    test('creates empty graph', () {
      final graph = LGGraph();
      expect(graph.nodeCount, 0);
      expect(graph.linkCount, 0);
    });

    test('adds nodes correctly', () {
      final graph = LGGraph();
      final node = LGConstNode();
      graph.add(node);

      expect(graph.nodeCount, 1);
      expect(graph.getNodeById(node.id), node);
      expect(node.graph, graph);
    });

    test('removes nodes correctly', () {
      final graph = LGGraph();
      final node = LGConstNode();
      graph.add(node);
      graph.remove(node);

      expect(graph.nodeCount, 0);
      expect(graph.getNodeById(node.id), null);
      expect(node.graph, null);
    });

    test('connects nodes correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode();
      final const2 = LGConstNode();
      final sum = LGSumNode();

      graph.add(const1);
      graph.add(const2);
      graph.add(sum);

      final link1 = graph.connect(const1.id, 0, sum.id, 0);
      final link2 = graph.connect(const2.id, 0, sum.id, 1);

      expect(graph.linkCount, 2);
      expect(link1, isNotNull);
      expect(link2, isNotNull);
      expect(sum.inputs[0].isConnected, true);
      expect(sum.inputs[1].isConnected, true);
    });

    test('disconnects correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode();
      final sum = LGSumNode();

      graph.add(const1);
      graph.add(sum);

      final link = graph.connect(const1.id, 0, sum.id, 0);
      expect(link, isNotNull);
      expect(graph.linkCount, 1);

      graph.disconnect(link!.id);
      expect(graph.linkCount, 0);
      expect(sum.inputs[0].isConnected, false);
    });

    test('executes graph correctly', () {
      final graph = LGGraph();
      final const1 = LGConstNode()..setWidgetValue('value', 5.0);
      final const2 = LGConstNode()..setWidgetValue('value', 3.0);
      final sum = LGSumNode();

      graph.add(const1);
      graph.add(const2);
      graph.add(sum);

      graph.connect(const1.id, 0, sum.id, 0);
      graph.connect(const2.id, 0, sum.id, 1);

      graph.runStep(1);

      expect(sum.getOutputData(0), 8.0);
    });

    test('serializes and deserializes', () {
      final graph = LGGraph();
      final const1 = LGConstNode()
        ..position = const LGPosition(x: 100, y: 100)
        ..setWidgetValue('value', 42.0);

      graph.add(const1);

      final json = graph.serialize();
      expect(json['nodes'], isNotEmpty);
      expect(json['version'], isNotNull);

      final newGraph = LGGraph()..configure(json);
      expect(newGraph.nodeCount, 1);

      final restoredNode = newGraph.nodes.first;
      expect(restoredNode.type, 'basic/const');
      expect(restoredNode.position.x, 100);
      expect(restoredNode.position.y, 100);
    });

    test('clears graph', () {
      final graph = LGGraph();
      graph.add(LGConstNode());
      graph.add(LGSumNode());

      graph.clear();

      expect(graph.nodeCount, 0);
      expect(graph.linkCount, 0);
    });

    test('finds nodes by type', () {
      final graph = LGGraph();
      graph.add(LGConstNode());
      graph.add(LGConstNode());
      graph.add(LGSumNode());

      final constNodes = graph.findNodesByType('basic/const');
      expect(constNodes.length, 2);

      final sumNodes = graph.findNodesByType('math/sum');
      expect(sumNodes.length, 1);
    });
  });

  group('LGNode', () {
    test('creates node with correct defaults', () {
      final node = LGNode(id: 0, type: 'test/node');

      expect(node.type, 'test/node');
      expect(node.title, 'node');
      expect(node.mode, LGNodeMode.always);
      expect(node.inputs, isEmpty);
      expect(node.outputs, isEmpty);
    });

    test('adds inputs and outputs', () {
      final node = LGNode(id: 0, type: 'test/node');
      node.addInput('in1', LGSlotTypes.number);
      node.addOutput('out1', LGSlotTypes.string);

      expect(node.inputs.length, 1);
      expect(node.outputs.length, 1);
      expect(node.inputs[0].name, 'in1');
      expect(node.outputs[0].name, 'out1');
    });

    test('clones node', () {
      final node = LGConstNode()
        ..position = const LGPosition(x: 50, y: 50)
        ..setWidgetValue('value', 99.0);

      final clone = node.clone();

      expect(clone.type, node.type);
      expect(clone.position.x, node.position.x);
      expect(clone.id, 0); // Clone should have reset ID
    });
  });

  group('LGRegistry', () {
    test('registers and creates nodes', () {
      expect(litegraph.hasNodeType('basic/const'), true);
      expect(litegraph.hasNodeType('math/sum'), true);

      final node = litegraph.createNode('basic/const');
      expect(node, isNotNull);
      expect(node!.type, 'basic/const');
    });

    test('searches node types', () {
      final results = litegraph.searchNodeTypes('sum');
      expect(results, contains('math/sum'));
    });

    test('gets categories', () {
      final categories = litegraph.getCategories();
      expect(categories, contains('basic'));
      expect(categories, contains('math'));
      expect(categories, contains('logic'));
    });
  });
}
