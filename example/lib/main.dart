import 'package:flutter/material.dart';
import 'package:litegraph_dart/litegraph_dart.dart';

void main() {
  // Register all built-in nodes
  registerAllNodes();

  runApp(const LiteGraphExample());
}

class LiteGraphExample extends StatelessWidget {
  const LiteGraphExample({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LiteGraph.dart Demo',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF1A1A1A),
      ),
      home: const GraphEditorScreen(),
    );
  }
}

class GraphEditorScreen extends StatefulWidget {
  const GraphEditorScreen({super.key});

  @override
  State<GraphEditorScreen> createState() => _GraphEditorScreenState();
}

class _GraphEditorScreenState extends State<GraphEditorScreen> {
  late LGGraph graph;
  late LGHistory history;
  late LGClipboard clipboard;
  String _statusText = 'Ready';

  @override
  void initState() {
    super.initState();
    graph = LGGraph();
    history = LGHistory()..attach(graph);
    clipboard = LGClipboard();
    _setupDemoGraph();
  }

  void _setupDemoGraph() {
    // Create some demo nodes
    final const1 = litegraph.createNode('basic/const')!
      ..position = const LGPosition(x: 100, y: 100)
      ..setWidgetValue('value', 5.0);

    final const2 = litegraph.createNode('basic/const')!
      ..position = const LGPosition(x: 100, y: 250)
      ..setWidgetValue('value', 3.0);

    final sum = litegraph.createNode('math/sum')!
      ..position = const LGPosition(x: 350, y: 175);

    final multiply = litegraph.createNode('math/multiply')!
      ..position = const LGPosition(x: 550, y: 175);

    final const3 = litegraph.createNode('basic/const')!
      ..position = const LGPosition(x: 350, y: 300)
      ..setWidgetValue('value', 2.0);

    final watch = litegraph.createNode('basic/watch')!
      ..position = const LGPosition(x: 750, y: 175);

    // Add nodes to graph
    graph.add(const1);
    graph.add(const2);
    graph.add(sum);
    graph.add(multiply);
    graph.add(const3);
    graph.add(watch);

    // Connect nodes
    graph.connect(const1.id, 0, sum.id, 0);
    graph.connect(const2.id, 0, sum.id, 1);
    graph.connect(sum.id, 0, multiply.id, 0);
    graph.connect(const3.id, 0, multiply.id, 1);
    graph.connect(multiply.id, 0, watch.id, 0);

    // Record initial state
    history.record(description: 'Initial setup');
  }

  @override
  void dispose() {
    graph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LiteGraph.dart Demo'),
        backgroundColor: const Color(0xFF2D2D2D),
        actions: [
          // Undo/Redo
          IconButton(
            icon: const Icon(Icons.undo),
            onPressed: history.canUndo
                ? () {
                    history.undo();
                    setState(() {});
                  }
                : null,
            tooltip: 'Undo',
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            onPressed: history.canRedo
                ? () {
                    history.redo();
                    setState(() {});
                  }
                : null,
            tooltip: 'Redo',
          ),
          const VerticalDivider(),
          // Run controls
          IconButton(
            icon: Icon(graph.isRunning ? Icons.stop : Icons.play_arrow),
            onPressed: () {
              if (graph.isRunning) {
                graph.stop();
                setState(() => _statusText = 'Stopped');
              } else {
                graph.start(16);
                setState(() => _statusText = 'Running');
              }
            },
            tooltip: graph.isRunning ? 'Stop' : 'Run',
          ),
          IconButton(
            icon: const Icon(Icons.skip_next),
            onPressed: () {
              graph.runStep(1);
              setState(() => _statusText = 'Step executed');
            },
            tooltip: 'Step',
          ),
          const VerticalDivider(),
          // Export/Import
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _exportGraph,
            tooltip: 'Export',
          ),
          IconButton(
            icon: const Icon(Icons.add_box),
            onPressed: _showAddNodeDialog,
            tooltip: 'Add Node',
          ),
        ],
      ),
      body: Column(
        children: [
          // Canvas
          Expanded(
            child: LiteGraphCanvas(
              graph: graph,
              config: const LGCanvasConfig(
                showGrid: true,
                showControls: true,
                snapToGrid: false,
              ),
              onNodeSelected: (node) {
                setState(() => _statusText = 'Selected: ${node.title}');
              },
              onNodeMoved: (node, position) {
                history.record(description: 'Moved ${node.title}');
              },
              onLinkCreated: (link) {
                history.record(description: 'Created connection');
                setState(() => _statusText = 'Connection created');
              },
              onBackgroundDoubleClick: (position) {
                _showAddNodeDialog(position: position);
              },
            ),
          ),
          // Status bar
          Container(
            height: 30,
            color: const Color(0xFF2D2D2D),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  _statusText,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: graph,
                  builder: (context, _) => Text(
                    'Nodes: ${graph.nodeCount} | Links: ${graph.linkCount} | '
                    'Frame: ${graph.iteration}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddNodeDialog({LGPosition? position}) async {
    final nodeType = await showNodeSearchDialog(context);
    if (nodeType != null && mounted) {
      final node = litegraph.createNode(nodeType);
      if (node != null) {
        node.position = position ?? const LGPosition(x: 200, y: 200);
        graph.add(node);
        history.record(description: 'Added ${node.title}');
        setState(() => _statusText = 'Added ${node.title}');
      }
    }
  }

  void _exportGraph() {
    final json = graph.toJsonString(pretty: true);
    debugPrint('Graph JSON:');
    debugPrint(json);
    setState(() => _statusText = 'Graph exported to console');

    // Show dialog with JSON
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Graph JSON'),
        content: SingleChildScrollView(
          child: SelectableText(
            json,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
