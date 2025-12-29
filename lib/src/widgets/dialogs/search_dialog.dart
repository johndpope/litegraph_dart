import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/graph/registry.dart';

/// Dialog for searching and adding nodes
class LGSearchDialog extends StatefulWidget {
  final void Function(String nodeType) onSelect;
  final VoidCallback? onCancel;
  final String? initialQuery;

  const LGSearchDialog({
    super.key,
    required this.onSelect,
    this.onCancel,
    this.initialQuery,
  });

  @override
  State<LGSearchDialog> createState() => _LGSearchDialogState();
}

class _LGSearchDialogState extends State<LGSearchDialog> {
  late TextEditingController _controller;
  List<String> _filteredTypes = [];
  int _selectedIndex = 0;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
    _filterNodes(_controller.text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _filterNodes(String query) {
    setState(() {
      _filteredTypes = LiteGraphRegistry.instance.searchNodeTypes(query);
      _selectedIndex = 0;
    });
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        setState(() {
          _selectedIndex = (_selectedIndex + 1) % _filteredTypes.length;
        });
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _selectedIndex =
              (_selectedIndex - 1 + _filteredTypes.length) % _filteredTypes.length;
        });
      } else if (event.logicalKey == LogicalKeyboardKey.enter) {
        if (_filteredTypes.isNotEmpty) {
          widget.onSelect(_filteredTypes[_selectedIndex]);
          Navigator.of(context).pop();
        }
      } else if (event.logicalKey == LogicalKeyboardKey.escape) {
        widget.onCancel?.call();
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: _handleKeyEvent,
      child: Dialog(
        backgroundColor: const Color(0xFF303030),
        child: Container(
          width: 300,
          height: 400,
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              // Search input
              TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search nodes...',
                  hintStyle: TextStyle(color: Colors.grey.shade500),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFF252525),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onChanged: _filterNodes,
              ),

              const SizedBox(height: 8),

              // Results list
              Expanded(
                child: ListView.builder(
                  itemCount: _filteredTypes.length,
                  itemBuilder: (context, index) {
                    final type = _filteredTypes[index];
                    final isSelected = index == _selectedIndex;
                    final title = LiteGraphRegistry.instance.getNodeTitle(type);
                    final description =
                        LiteGraphRegistry.instance.getNodeDescription(type);

                    return Material(
                      color: isSelected
                          ? Colors.blue.withOpacity(0.3)
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          widget.onSelect(type);
                          Navigator.of(context).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title ?? type,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                              if (description != null)
                                Text(
                                  description,
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 11,
                                  ),
                                ),
                              Text(
                                type,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Show search dialog
Future<String?> showNodeSearchDialog(
  BuildContext context, {
  String? initialQuery,
}) async {
  String? selectedType;

  await showDialog(
    context: context,
    builder: (context) => LGSearchDialog(
      initialQuery: initialQuery,
      onSelect: (type) => selectedType = type,
    ),
  );

  return selectedType;
}
