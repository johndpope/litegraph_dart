import '../core/types/types.dart';
import '../core/graph/graph.dart';

/// Result of paste operation
class LGPasteResult {
  final List<LGNode> nodes;
  final List<LGLink> links;

  LGPasteResult({
    required this.nodes,
    required this.links,
  });
}

/// Clipboard for copy/paste operations
class LGClipboard {
  List<Map<String, dynamic>>? _copiedNodes;
  List<List<dynamic>>? _copiedLinks;
  int _pasteCount = 0;

  /// Copy nodes from graph
  void copy(List<LGNode> nodes, LGGraph graph) {
    if (nodes.isEmpty) return;

    // Serialize nodes
    _copiedNodes = nodes.map((n) => n.serialize()).toList();

    // Get node IDs for link filtering
    final nodeIds = nodes.map((n) => n.id).toSet();

    // Copy only internal links (both ends in selection)
    _copiedLinks = graph.links.values
        .where((l) => nodeIds.contains(l.originId) && nodeIds.contains(l.targetId))
        .map((l) => l.toArray())
        .toList();

    _pasteCount = 0;
  }

  /// Check if clipboard has content
  bool get hasContent => _copiedNodes != null && _copiedNodes!.isNotEmpty;

  /// Paste nodes into graph
  LGPasteResult? paste(
    LGGraph graph, {
    LGPosition? offset,
  }) {
    if (_copiedNodes == null || _copiedNodes!.isEmpty) return null;

    _pasteCount++;
    final pasteOffset = offset ??
        LGPosition(x: 20.0 * _pasteCount, y: 20.0 * _pasteCount);

    // Map old IDs to new IDs
    final idMap = <int, int>{};
    final newNodes = <LGNode>[];
    final newLinks = <LGLink>[];

    // Create nodes
    for (final nodeData in _copiedNodes!) {
      final oldId = nodeData['id'] as int;
      final type = nodeData['type'] as String;

      // Create node using registry or base node
      var node = LGRegistry.instance.createNode(type);
      node ??= LGNode(id: 0, type: type);

      // Configure from serialized data
      node.configure(nodeData);

      // Clear connections (will be recreated)
      node.inputs = node.inputs.map((i) => i.copyWith(clearLink: true)).toList();
      node.outputs = node.outputs.map((o) => o.copyWith(linkIds: [])).toList();

      // Offset position
      node.position = node.position + pasteOffset;

      // Add to graph (generates new ID)
      graph.add(node);

      idMap[oldId] = node.id;
      newNodes.add(node);
    }

    // Recreate links with new IDs
    if (_copiedLinks != null) {
      for (final linkData in _copiedLinks!) {
        final link = LGLink.fromArray(linkData);

        final newOriginId = idMap[link.originId];
        final newTargetId = idMap[link.targetId];

        if (newOriginId != null && newTargetId != null) {
          final newLink = graph.connect(
            newOriginId,
            link.originSlot,
            newTargetId,
            link.targetSlot,
          );
          if (newLink != null) {
            newLinks.add(newLink);
          }
        }
      }
    }

    return LGPasteResult(nodes: newNodes, links: newLinks);
  }

  /// Clear clipboard
  void clear() {
    _copiedNodes = null;
    _copiedLinks = null;
    _pasteCount = 0;
  }

  /// Get number of copied nodes
  int get nodeCount => _copiedNodes?.length ?? 0;
}
