# LiteGraph.dart

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Flutter](https://img.shields.io/badge/Flutter-3.0+-blue.svg)](https://flutter.dev)

A Dart/Flutter port of [litegraph.js](https://github.com/jagenjo/litegraph.js) - a visual node-based programming framework with a full execution engine.

![LiteGraph.dart Demo](https://raw.githubusercontent.com/johndpope/litegraph_dart/master/docs/demo.png)

## Features

- **Visual Node Editor**: Interactive canvas with pan, zoom, and node manipulation
- **Execution Engine**: Run node graphs in real-time with topological execution order
- **Event System**: Event/Action triggers for event-driven programming
- **Built-in Nodes**: Math, Logic, String, Events, and more
- **Widget System**: Built-in node widgets (sliders, combos, toggles, buttons)
- **Serialization**: Full JSON serialization compatible with litegraph.js format
- **Subgraphs**: Nested graph composition
- **History**: Undo/Redo support
- **Clipboard**: Copy/Paste operations
- **ComfyUI Example**: Stable Diffusion workflow editor demo

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  litegraph_dart:
    git:
      url: https://github.com/johndpope/litegraph_dart.git
```

Or for local development:

```yaml
dependencies:
  litegraph_dart:
    path: path/to/litegraph_dart
```

## Quick Start

```dart
import 'package:flutter/material.dart';
import 'package:litegraph_dart/litegraph_dart.dart';

void main() {
  // Register all built-in nodes
  registerAllNodes();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final graph = LGGraph();

    // Create nodes
    final const1 = litegraph.createNode('basic/const')!
      ..position = const LGPosition(x: 100, y: 100)
      ..setWidgetValue('value', 5.0);

    final const2 = litegraph.createNode('basic/const')!
      ..position = const LGPosition(x: 100, y: 200)
      ..setWidgetValue('value', 3.0);

    final sum = litegraph.createNode('math/sum')!
      ..position = const LGPosition(x: 300, y: 150);

    // Add to graph
    graph.add(const1);
    graph.add(const2);
    graph.add(sum);

    // Connect nodes
    graph.connect(const1.id, 0, sum.id, 0);
    graph.connect(const2.id, 0, sum.id, 1);

    // Run the graph
    graph.start(16); // 60 FPS

    return MaterialApp(
      home: Scaffold(
        body: LiteGraphCanvas(graph: graph),
      ),
    );
  }
}
```

## Creating Custom Nodes

```dart
class MyCustomNode extends LGNode {
  MyCustomNode() : super(id: 0, type: 'custom/mynode', title: 'My Node') {
    addInput('input', LGSlotTypes.number);
    addOutput('output', LGSlotTypes.number);
    addWidget(LGWidgetType.slider, 'multiplier', 1.0,
      options: {'min': 0.0, 'max': 10.0, 'property': 'multiplier'});
    properties['multiplier'] = 1.0;
  }

  @override
  void onExecute() {
    final input = getInputData<num>(0) ?? 0;
    final multiplier = properties['multiplier'] as num;
    setOutputData(0, input * multiplier);
  }
}

// Register the node
litegraph.registerNodeType(
  'custom/mynode',
  () => MyCustomNode(),
  title: 'My Custom Node',
  description: 'Multiplies input by a configurable value',
);
```

## Built-in Node Types

### Basic
- `basic/const` - Constant number value
- `basic/boolean` - Constant boolean value
- `basic/string` - Constant string value
- `basic/watch` - Display input value
- `basic/time` - Elapsed time and delta
- `basic/frame` - Current frame number

### Math
- `math/sum`, `math/subtract`, `math/multiply`, `math/divide`
- `math/sin`, `math/cos`, `math/tan`, `math/atan2`
- `math/clamp`, `math/lerp`, `math/mapRange`
- `math/min`, `math/max`, `math/abs`, `math/sqrt`
- `math/floor`, `math/ceil`, `math/round`
- `math/random`

### Logic
- `logic/compare` - Compare numbers (<, >, ==, etc.)
- `logic/and`, `logic/or`, `logic/not`, `logic/xor`
- `logic/condition` - If/else selection
- `logic/gate` - Pass through based on condition
- `logic/switch` - Select from multiple inputs

### Events
- `events/trigger` - Forward events
- `events/button` - Manual trigger
- `events/delay` - Delay events
- `events/timer` - Repeating timer
- `events/counter` - Count events
- `events/sequence` - Trigger outputs in order
- `events/toggle` - Toggle state

### String
- `string/concat` - Concatenate strings
- `string/toString` - Convert to string
- `string/split`, `string/join`
- `string/replace`
- `string/uppercase`, `string/lowercase`, `string/trim`
- `string/contains`, `string/startsWith`, `string/endsWith`

## API Reference

### LGGraph
```dart
// Create and manage graphs
final graph = LGGraph();
graph.add(node);
graph.remove(node);
graph.connect(originId, originSlot, targetId, targetSlot);
graph.disconnect(linkId);

// Execution
graph.start([intervalMs]);
graph.stop();
graph.runStep(numSteps);

// Serialization
final json = graph.serialize();
graph.configure(json);
```

### LGNode
```dart
// Node configuration
node.addInput(name, type);
node.addOutput(name, type);
node.addWidget(type, name, value, options: {...});

// Data flow
node.getInputData<T>(slot);
node.setOutputData(slot, value);

// Events
node.trigger(actionName, param);
node.triggerSlot(slot, param);

// Lifecycle callbacks (override in subclasses)
void onExecute();
void onAction(actionName, param);
void onStart();
void onStop();
void onAdded(graph);
void onRemoved();
```

### LiteGraphCanvas
```dart
LiteGraphCanvas(
  graph: graph,
  config: LGCanvasConfig(
    showGrid: true,
    showControls: true,
    snapToGrid: false,
  ),
  onNodeSelected: (node) { ... },
  onNodeMoved: (node, position) { ... },
  onLinkCreated: (link) { ... },
  onBackgroundDoubleClick: (position) { ... },
)
```

## Comparison with litegraph.js

| Feature | litegraph.js | LiteGraph.dart |
|---------|--------------|----------------|
| Rendering | Canvas 2D | Flutter CustomPaint |
| State | Mutable objects | Immutable + ChangeNotifier |
| Types | Dynamic | Strongly typed |
| Events | Callbacks | Callbacks + Streams |
| Serialization | JSON | JSON (compatible) |

## Examples

The `example/` directory contains two demos:

1. **Basic Example** - Simple math operations with built-in nodes
2. **ComfyUI Style** - A Stable Diffusion workflow editor demonstrating:
   - ComfyUI-style nodes (Checkpoint Loader, KSampler, VAE Decode, etc.)
   - Typed slot connections with colors
   - Node search panel
   - Properties panel for editing node values
   - Dark theme matching ComfyUI aesthetic

Run the examples:
```bash
cd example
flutter run
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Acknowledgments

- [litegraph.js](https://github.com/jagenjo/litegraph.js) - The original JavaScript library by Javi Agenjo
- Inspired by Flutter patterns from [xyflow](https://github.com/wbkd/react-flow)

## License

MIT License - see [LICENSE](LICENSE) for details
