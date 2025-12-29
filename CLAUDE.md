# CLAUDE.md - Project Context for Claude Code

## Project Overview

LiteGraph.dart is a Dart/Flutter port of [litegraph.js](https://github.com/jagenjo/litegraph.js) - a visual node-based programming framework with a full execution engine.

## Project Structure

```
litegraph_dart/
├── lib/
│   ├── litegraph_dart.dart              # Main library export
│   └── src/
│       ├── core/
│       │   ├── types/                   # Core data types
│       │   │   ├── position.dart        # 2D position with operators
│       │   │   ├── size.dart            # Size class
│       │   │   ├── rect.dart            # Bounding rectangle
│       │   │   ├── viewport.dart        # Pan/zoom transformations
│       │   │   ├── slot_types.dart      # Slot type constants
│       │   │   ├── slot.dart            # Input/Output slot definitions
│       │   │   ├── link.dart            # Connection between nodes
│       │   │   ├── widget.dart          # Node widget definitions
│       │   │   ├── group.dart           # Visual grouping
│       │   │   ├── node.dart            # Core LGNode class (~640 lines)
│       │   │   └── types.dart           # Barrel export
│       │   └── graph/
│       │       ├── graph.dart           # LGGraph - execution engine
│       │       └── registry.dart        # Node type registry
│       ├── state/
│       │   ├── canvas_state.dart        # Canvas interaction state
│       │   ├── provider.dart            # InheritedWidget provider
│       │   ├── history.dart             # Undo/Redo via snapshots
│       │   └── clipboard.dart           # Copy/Paste operations
│       ├── widgets/
│       │   ├── canvas.dart              # Main LiteGraphCanvas widget
│       │   ├── node_widget.dart         # Node rendering widget
│       │   ├── slot_widget.dart         # Slot connector widget
│       │   ├── painters/
│       │   │   ├── grid_painter.dart    # Background grid
│       │   │   └── links_painter.dart   # Connection lines
│       │   ├── node_widgets/
│       │   │   └── node_widgets.dart    # Number, slider, combo, toggle, button
│       │   ├── dialogs/
│       │   │   ├── search_dialog.dart   # Node search dialog
│       │   │   └── context_menu.dart    # Right-click menus
│       │   └── overlays/
│       │       └── minimap.dart         # Graph overview minimap
│       └── nodes/
│           ├── base.dart                # Const, Watch, Subgraph, etc.
│           ├── math.dart                # Sum, multiply, sin, cos, etc. (~25 nodes)
│           ├── logic.dart               # Compare, AND, OR, condition, gate
│           ├── events.dart              # Trigger, delay, timer, counter
│           ├── string.dart              # Concat, split, replace, etc.
│           └── nodes.dart               # Barrel file + registerAllNodes()
├── example/                             # Demo application
│   └── lib/main.dart
├── test/
│   └── core/
│       ├── graph_test.dart              # Graph unit tests
│       └── node_test.dart               # Node execution tests
├── pubspec.yaml
├── analysis_options.yaml
├── LICENSE
└── README.md
```

## Key Architecture Concepts

### Execution Engine
- **Topological Sort**: Nodes execute in dependency order using Kahn's algorithm
- **Deferred Actions**: Event/action triggers queue for next execution step
- **Node Modes**: `always`, `onEvent`, `onTrigger`, `never`

### Slot Types
- Data types: `number`, `string`, `boolean`, `object`, `array`, `vec2/3/4`, `color`
- Special types: `event` (-1), `action` (-2), `wildcard` (*)
- Type compatibility checked on connection

### State Management
- `LGGraph` extends `ChangeNotifier` for reactive updates
- `LGCanvasState` manages selection, dragging, connections
- Immutable slot/link types with copyWith patterns

## Common Commands

```bash
# Run tests
flutter test

# Analyze code
flutter analyze

# Run example
cd example && flutter run
```

## Creating Custom Nodes

```dart
class MyNode extends LGNode {
  MyNode() : super(id: 0, type: 'custom/mynode', title: 'My Node') {
    addInput('in', LGSlotTypes.number);
    addOutput('out', LGSlotTypes.number);
  }

  @override
  void onExecute() {
    final input = getInputData<num>(0) ?? 0;
    setOutputData(0, input * 2);
  }
}

// Register
litegraph.registerNodeType('custom/mynode', () => MyNode());
```

## Key Files for Common Tasks

- **Adding new node types**: `lib/src/nodes/` - create new file, register in `nodes.dart`
- **Modifying execution**: `lib/src/core/graph/graph.dart` - `runStep()` method
- **Canvas interactions**: `lib/src/state/canvas_state.dart`
- **Node rendering**: `lib/src/widgets/node_widget.dart`
- **Connection logic**: `lib/src/core/graph/graph.dart` - `connect()` method

## Testing

26 tests covering:
- Graph operations (add, remove, connect, disconnect)
- Node execution and data flow
- Serialization/deserialization
- Built-in node behavior

## Dependencies

- `flutter` - UI framework
- `collection` - Collection utilities
- `uuid` - Unique ID generation
