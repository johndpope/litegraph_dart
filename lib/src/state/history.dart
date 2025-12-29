import '../core/graph/graph.dart';

/// Snapshot of graph state for undo/redo
class LGSnapshot {
  final Map<String, dynamic> graphData;
  final DateTime timestamp;
  final String? description;

  LGSnapshot._({
    required this.graphData,
    required this.timestamp,
    this.description,
  });

  factory LGSnapshot.from(LGGraph graph, {String? description}) => LGSnapshot._(
        graphData: graph.serialize(),
        timestamp: DateTime.now(),
        description: description,
      );

  void applyTo(LGGraph graph) {
    graph.configure(graphData);
  }
}

/// History manager for undo/redo
class LGHistory {
  final List<LGSnapshot> _undoStack = [];
  final List<LGSnapshot> _redoStack = [];
  final int maxHistory;

  LGGraph? _graph;
  bool _isApplying = false;

  LGHistory({this.maxHistory = 50});

  /// Attach to a graph
  void attach(LGGraph graph) {
    _graph = graph;
    _undoStack.clear();
    _redoStack.clear();
  }

  /// Detach from graph
  void detach() {
    _graph = null;
  }

  /// Record current state
  void record({String? description}) {
    if (_graph == null || _isApplying) return;

    _undoStack.add(LGSnapshot.from(_graph!, description: description));

    // Limit stack size
    if (_undoStack.length > maxHistory) {
      _undoStack.removeAt(0);
    }

    // Clear redo stack on new action
    _redoStack.clear();
  }

  /// Check if undo is available
  bool get canUndo => _undoStack.isNotEmpty;

  /// Check if redo is available
  bool get canRedo => _redoStack.isNotEmpty;

  /// Get undo stack size
  int get undoCount => _undoStack.length;

  /// Get redo stack size
  int get redoCount => _redoStack.length;

  /// Undo last action
  void undo() {
    if (!canUndo || _graph == null) return;

    _isApplying = true;

    // Save current state to redo stack
    _redoStack.add(LGSnapshot.from(_graph!));

    // Apply previous state
    final snapshot = _undoStack.removeLast();
    snapshot.applyTo(_graph!);

    _isApplying = false;
  }

  /// Redo last undone action
  void redo() {
    if (!canRedo || _graph == null) return;

    _isApplying = true;

    // Save current state to undo stack
    _undoStack.add(LGSnapshot.from(_graph!));

    // Apply redo state
    final snapshot = _redoStack.removeLast();
    snapshot.applyTo(_graph!);

    _isApplying = false;
  }

  /// Clear all history
  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }

  /// Get undo descriptions
  List<String> get undoDescriptions =>
      _undoStack.map((s) => s.description ?? 'Unknown action').toList();

  /// Get redo descriptions
  List<String> get redoDescriptions =>
      _redoStack.map((s) => s.description ?? 'Unknown action').toList();
}
