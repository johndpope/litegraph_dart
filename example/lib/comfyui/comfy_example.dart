// ComfyUI-style example using LiteGraph.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:litegraph_dart/litegraph_dart.dart';
import 'comfy_nodes.dart';
import 'comfy_slot_types.dart';

/// Main ComfyUI example widget
class ComfyUIExample extends StatefulWidget {
  const ComfyUIExample({super.key});

  @override
  State<ComfyUIExample> createState() => _ComfyUIExampleState();
}

class _ComfyUIExampleState extends State<ComfyUIExample> {
  late LGGraph graph;
  late LGHistory history;
  LGNode? selectedNode;
  bool showNodeSearch = false;
  Offset? searchPosition;
  String searchQuery = '';
  bool showPropertiesPanel = true;
  bool isRunning = false;

  @override
  void initState() {
    super.initState();
    // Register ComfyUI nodes
    registerComfyNodes();

    graph = LGGraph();
    history = LGHistory()..attach(graph);

    _createSampleWorkflow();
  }

  void _createSampleWorkflow() {
    // Create a sample SD workflow
    final loader = litegraph.createNode('loaders/checkpoint')!
      ..position = const LGPosition(x: 50, y: 150);

    final positivePrompt = litegraph.createNode('conditioning/clip_encode')!
      ..position = const LGPosition(x: 350, y: 50)
      ..title = 'Positive Prompt';
    positivePrompt.properties['text'] =
        'beautiful landscape, mountains, sunset, 4k, masterpiece';

    final negativePrompt = litegraph.createNode('conditioning/clip_encode')!
      ..position = const LGPosition(x: 350, y: 200)
      ..title = 'Negative Prompt';
    negativePrompt.properties['text'] = 'ugly, blurry, low quality, text';

    final emptyLatent = litegraph.createNode('latent/empty')!
      ..position = const LGPosition(x: 350, y: 380);

    final sampler = litegraph.createNode('sampling/ksampler')!
      ..position = const LGPosition(x: 650, y: 120);
    sampler.properties['seed'] = 42;
    sampler.properties['steps'] = 20;
    sampler.properties['cfg'] = 7.5;

    final vaeDecode = litegraph.createNode('latent/vae_decode')!
      ..position = const LGPosition(x: 950, y: 180);

    final saveImage = litegraph.createNode('image/save')!
      ..position = const LGPosition(x: 1180, y: 180);

    // Add nodes to graph
    graph.add(loader);
    graph.add(positivePrompt);
    graph.add(negativePrompt);
    graph.add(emptyLatent);
    graph.add(sampler);
    graph.add(vaeDecode);
    graph.add(saveImage);

    // Create connections
    graph.connect(loader.id, 0, sampler.id, 0); // MODEL -> model
    graph.connect(loader.id, 1, positivePrompt.id, 0); // CLIP -> clip
    graph.connect(loader.id, 1, negativePrompt.id, 0); // CLIP -> clip
    graph.connect(loader.id, 2, vaeDecode.id, 1); // VAE -> vae
    graph.connect(positivePrompt.id, 0, sampler.id, 1); // positive
    graph.connect(negativePrompt.id, 0, sampler.id, 2); // negative
    graph.connect(emptyLatent.id, 0, sampler.id, 3); // latent
    graph.connect(sampler.id, 0, vaeDecode.id, 0); // LATENT -> samples
    graph.connect(vaeDecode.id, 0, saveImage.id, 0); // IMAGE -> images

    history.record(description: 'Initial workflow');
  }

  @override
  void dispose() {
    graph.dispose();
    super.dispose();
  }

  void _addNode(String type, Offset position) {
    final node = litegraph.createNode(type);
    if (node != null) {
      node.position = LGPosition(x: position.dx, y: position.dy);
      graph.add(node);
      history.record(description: 'Added ${node.title}');
      setState(() {
        selectedNode = node;
        showNodeSearch = false;
      });
    }
  }

  List<String> get _filteredNodeTypes {
    final allTypes = litegraph.getNodeTypes();
    if (searchQuery.isEmpty) return allTypes;
    return allTypes
        .where((t) => t.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: Column(
        children: [
          // Top toolbar
          _buildToolbar(),
          // Main content
          Expanded(
            child: Row(
              children: [
                // Canvas
                Expanded(
                  child: _buildCanvas(),
                ),
                // Properties panel
                if (showPropertiesPanel) _buildPropertiesPanel(),
              ],
            ),
          ),
          // Bottom status bar
          _buildStatusBar(),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      height: 48,
      color: const Color(0xFF2D2D2D),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          // Title
          const Text(
            'ComfyUI',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 24),
          // Undo/Redo
          IconButton(
            icon: const Icon(Icons.undo, color: Colors.white70),
            onPressed: history.canUndo
                ? () {
                    history.undo();
                    setState(() {});
                  }
                : null,
            tooltip: 'Undo',
          ),
          IconButton(
            icon: const Icon(Icons.redo, color: Colors.white70),
            onPressed: history.canRedo
                ? () {
                    history.redo();
                    setState(() {});
                  }
                : null,
            tooltip: 'Redo',
          ),
          const VerticalDivider(color: Colors.white24),
          // Run controls
          IconButton(
            icon: Icon(
              isRunning ? Icons.stop : Icons.play_arrow,
              color: isRunning ? Colors.red : Colors.green,
            ),
            onPressed: () {
              setState(() {
                if (isRunning) {
                  graph.stop();
                  isRunning = false;
                } else {
                  graph.start(16);
                  isRunning = true;
                }
              });
            },
            tooltip: isRunning ? 'Stop' : 'Queue Prompt',
          ),
          IconButton(
            icon: const Icon(Icons.skip_next, color: Colors.white70),
            onPressed: () {
              graph.runStep(1);
              setState(() {});
            },
            tooltip: 'Run Step',
          ),
          const Spacer(),
          // View controls
          IconButton(
            icon: const Icon(Icons.add_box, color: Colors.white70),
            onPressed: () {
              setState(() {
                showNodeSearch = true;
                searchPosition = const Offset(100, 100);
              });
            },
            tooltip: 'Add Node',
          ),
          IconButton(
            icon: Icon(
              showPropertiesPanel
                  ? Icons.view_sidebar
                  : Icons.view_sidebar_outlined,
              color: Colors.white70,
            ),
            onPressed: () {
              setState(() {
                showPropertiesPanel = !showPropertiesPanel;
              });
            },
            tooltip: 'Toggle Properties',
          ),
          IconButton(
            icon: const Icon(Icons.save, color: Colors.white70),
            onPressed: _exportWorkflow,
            tooltip: 'Export Workflow',
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: () {
              setState(() {
                graph.clear();
                selectedNode = null;
                _createSampleWorkflow();
              });
            },
            tooltip: 'Reset',
          ),
        ],
      ),
    );
  }

  Widget _buildCanvas() {
    return Stack(
      children: [
        // Main canvas
        GestureDetector(
          onDoubleTapDown: (details) {
            setState(() {
              showNodeSearch = true;
              searchPosition = details.localPosition;
            });
          },
          onTap: () {
            setState(() {
              selectedNode = null;
              showNodeSearch = false;
            });
          },
          child: LiteGraphCanvas(
            graph: graph,
            config: const LGCanvasConfig(
              showGrid: true,
              showControls: true,
              snapToGrid: true,
              gridSize: 20,
              backgroundColor: Color(0xFF1E1E1E),
              gridColor: Color(0xFF2A2A2A),
            ),
            onNodeSelected: (node) {
              setState(() {
                selectedNode = node;
              });
            },
            onNodeMoved: (node, position) {
              history.record(description: 'Moved ${node.title}');
            },
            onLinkCreated: (link) {
              history.record(description: 'Created connection');
            },
            onBackgroundDoubleClick: (position) {
              setState(() {
                showNodeSearch = true;
                searchPosition = Offset(position.x, position.y);
              });
            },
          ),
        ),
        // Node search popup
        if (showNodeSearch)
          Positioned(
            left: searchPosition?.dx ?? 100,
            top: searchPosition?.dy ?? 100,
            child: _buildNodeSearchPanel(),
          ),
      ],
    );
  }

  Widget _buildNodeSearchPanel() {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 280,
        constraints: const BoxConstraints(maxHeight: 400),
        decoration: BoxDecoration(
          color: const Color(0xFF353535),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Search input
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search nodes...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white38),
                  filled: true,
                  fillColor: Colors.black26,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                onSubmitted: (value) {
                  final types = _filteredNodeTypes;
                  if (types.isNotEmpty) {
                    _addNode(types.first, searchPosition ?? const Offset(100, 100));
                  }
                },
              ),
            ),
            // Node list
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _filteredNodeTypes.length,
                itemBuilder: (context, index) {
                  final type = _filteredNodeTypes[index];
                  final info = litegraph.getNodeTypeInfo(type);
                  final category = type.split('/').first;

                  return ListTile(
                    dense: true,
                    leading: Container(
                      width: 4,
                      height: 24,
                      decoration: BoxDecoration(
                        color: ComfyCategoryColors.forCategory(category),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    title: Text(
                      info?['title'] ?? type,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    subtitle: Text(
                      type,
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    onTap: () {
                      _addNode(type, searchPosition ?? const Offset(100, 100));
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertiesPanel() {
    return Container(
      width: 280,
      color: const Color(0xFF2D2D2D),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF252525),
            child: Text(
              selectedNode?.title ?? 'Properties',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Content
          Expanded(
            child: selectedNode != null
                ? _buildNodeProperties()
                : const Center(
                    child: Text(
                      'Select a node to edit',
                      style: TextStyle(color: Colors.white38),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeProperties() {
    final node = selectedNode!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Node info
          _buildPropertySection('Info', [
            _buildPropertyRow('Type', node.type),
            _buildPropertyRow('ID', node.id.toString()),
          ]),
          const SizedBox(height: 16),
          // Widgets/Properties
          if (node.widgets.isNotEmpty)
            _buildPropertySection(
              'Properties',
              node.widgets.map((w) {
                final value = node.properties[w.name] ?? w.value;
                return _buildEditableProperty(node, w.name, value, w);
              }).toList(),
            ),
          const SizedBox(height: 16),
          // Inputs
          if (node.inputs.isNotEmpty)
            _buildPropertySection(
              'Inputs',
              node.inputs.asMap().entries.map((e) {
                final slot = e.value;
                return _buildPropertyRow(
                  slot.name,
                  slot.isConnected ? 'Connected' : 'Not connected',
                  color: ComfySlotType.fromTypeName(slot.type.toString()).color,
                );
              }).toList(),
            ),
          const SizedBox(height: 16),
          // Outputs
          if (node.outputs.isNotEmpty)
            _buildPropertySection(
              'Outputs',
              node.outputs.asMap().entries.map((e) {
                final slot = e.value;
                return _buildPropertyRow(
                  slot.name,
                  '${slot.linkIds.length} connection(s)',
                  color: ComfySlotType.fromTypeName(slot.type.toString()).color,
                );
              }).toList(),
            ),
          const SizedBox(height: 16),
          // Actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    graph.remove(node);
                    setState(() {
                      selectedNode = null;
                    });
                    history.record(description: 'Deleted ${node.title}');
                  },
                  icon: const Icon(Icons.delete, size: 16),
                  label: const Text('Delete'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade800,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPropertySection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildPropertyRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: color ?? Colors.white54,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableProperty(
      LGNode node, String name, dynamic value, LGWidget widget) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              name,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 3,
            child: _buildPropertyEditor(node, name, value, widget),
          ),
        ],
      ),
    );
  }

  Widget _buildPropertyEditor(
      LGNode node, String name, dynamic value, LGWidget widget) {
    switch (widget.type) {
      case LGWidgetType.slider:
        final min = (widget.options['min'] as num?)?.toDouble() ?? 0.0;
        final max = (widget.options['max'] as num?)?.toDouble() ?? 1.0;
        return Row(
          children: [
            Expanded(
              child: Slider(
                value: (value as num).toDouble().clamp(min, max),
                min: min,
                max: max,
                onChanged: (v) {
                  setState(() {
                    node.properties[name] = v;
                  });
                },
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(
                (value as num).toStringAsFixed(1),
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ],
        );

      case LGWidgetType.toggle:
        return Switch(
          value: (value is bool) ? value : false,
          onChanged: (v) {
            setState(() {
              node.properties[name] = v;
            });
          },
        );

      case LGWidgetType.combo:
        final values =
            (widget.options['values'] as List?)?.cast<String>() ?? [];
        return DropdownButton<String>(
          value: value?.toString(),
          dropdownColor: const Color(0xFF353535),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          isExpanded: true,
          underline: const SizedBox(),
          items: values.map((v) {
            return DropdownMenuItem(value: v, child: Text(v));
          }).toList(),
          onChanged: (v) {
            setState(() {
              node.properties[name] = v;
            });
          },
        );

      case LGWidgetType.number:
        return Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(4),
          ),
          child: TextField(
            controller: TextEditingController(text: value?.toString() ?? '0'),
            style: const TextStyle(color: Colors.white, fontSize: 12),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
            ),
            keyboardType: TextInputType.number,
            onSubmitted: (v) {
              setState(() {
                node.properties[name] = num.tryParse(v) ?? 0;
              });
            },
          ),
        );

      default:
        return Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(4),
          ),
          child: TextField(
            controller: TextEditingController(text: value?.toString() ?? ''),
            style: const TextStyle(color: Colors.white, fontSize: 12),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
            ),
            onSubmitted: (v) {
              setState(() {
                node.properties[name] = v;
              });
            },
          ),
        );
    }
  }

  Widget _buildStatusBar() {
    return Container(
      height: 24,
      color: const Color(0xFF252525),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: graph,
            builder: (context, _) => Text(
              'Nodes: ${graph.nodeCount}  |  Links: ${graph.linkCount}',
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ),
          const Spacer(),
          if (isRunning)
            const Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.green),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Running...',
                  style: TextStyle(color: Colors.green, fontSize: 11),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _exportWorkflow() {
    final json = graph.toJsonString(pretty: true);
    debugPrint('Workflow JSON:');
    debugPrint(json);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF353535),
        title: const Text(
          'Export Workflow',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: 500,
          height: 400,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                color: Colors.white70,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: json));
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied to clipboard')),
              );
            },
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
