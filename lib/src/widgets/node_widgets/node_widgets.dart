import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/types/widget.dart';

/// Number input widget for nodes
class LGNumberWidgetRenderer extends StatefulWidget {
  final LGWidget widget;
  final void Function(double value)? onChanged;

  const LGNumberWidgetRenderer({
    super.key,
    required this.widget,
    this.onChanged,
  });

  @override
  State<LGNumberWidgetRenderer> createState() => _LGNumberWidgetRendererState();
}

class _LGNumberWidgetRendererState extends State<LGNumberWidgetRenderer> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.widget.value?.toString() ?? '0',
    );
  }

  @override
  void didUpdateWidget(LGNumberWidgetRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.widget.value != oldWidget.widget.value) {
      _controller.text = widget.widget.value?.toString() ?? '0';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.widget.name,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
          SizedBox(
            width: 60,
            height: 22,
            child: TextField(
              controller: _controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.-]')),
              ],
              style: const TextStyle(fontSize: 11, color: Colors.white),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 4,
                ),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(3),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) {
                final num = double.tryParse(val);
                if (num != null) {
                  var value = num;
                  if (widget.widget.min != null) {
                    value = value < widget.widget.min! ? widget.widget.min! : value;
                  }
                  if (widget.widget.max != null) {
                    value = value > widget.widget.max! ? widget.widget.max! : value;
                  }
                  widget.onChanged?.call(value);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Slider widget for nodes
class LGSliderWidgetRenderer extends StatelessWidget {
  final LGWidget widget;
  final void Function(double value)? onChanged;

  const LGSliderWidgetRenderer({
    super.key,
    required this.widget,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final value = (widget.value as num?)?.toDouble() ?? 0;
    final min = widget.min ?? 0;
    final max = widget.max ?? 1;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.name,
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
              Text(
                value.toStringAsFixed(widget.precision ?? 2),
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ],
          ),
          SizedBox(
            height: 20,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                activeTrackColor: Colors.blue,
                inactiveTrackColor: Colors.grey.shade700,
                thumbColor: Colors.blue,
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: (val) => onChanged?.call(val),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Combo/dropdown widget for nodes
class LGComboWidgetRenderer extends StatelessWidget {
  final LGWidget widget;
  final void Function(String value)? onChanged;

  const LGComboWidgetRenderer({
    super.key,
    required this.widget,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final values = widget.values ?? [];
    final currentValue = widget.value as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.name,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
          Container(
            height: 22,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(3),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: values.contains(currentValue) ? currentValue : null,
                isDense: true,
                dropdownColor: const Color(0xFF404040),
                style: const TextStyle(fontSize: 11, color: Colors.white),
                items: values
                    .map((v) => DropdownMenuItem(
                          value: v,
                          child: Text(v),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) onChanged?.call(val);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Toggle/boolean widget for nodes
class LGToggleWidgetRenderer extends StatelessWidget {
  final LGWidget widget;
  final void Function(bool value)? onChanged;

  const LGToggleWidgetRenderer({
    super.key,
    required this.widget,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final value = widget.value == true;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.name,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
          SizedBox(
            height: 20,
            child: Transform.scale(
              scale: 0.7,
              child: Switch(
                value: value,
                onChanged: onChanged,
                activeColor: Colors.blue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Button widget for nodes
class LGButtonWidgetRenderer extends StatelessWidget {
  final LGWidget widget;
  final VoidCallback? onPressed;

  const LGButtonWidgetRenderer({
    super.key,
    required this.widget,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SizedBox(
        width: double.infinity,
        height: 24,
        child: ElevatedButton(
          onPressed: widget.disabled ? null : onPressed,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontSize: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          child: Text(widget.name),
        ),
      ),
    );
  }
}

/// String input widget for nodes
class LGStringWidgetRenderer extends StatefulWidget {
  final LGWidget widget;
  final void Function(String value)? onChanged;

  const LGStringWidgetRenderer({
    super.key,
    required this.widget,
    this.onChanged,
  });

  @override
  State<LGStringWidgetRenderer> createState() => _LGStringWidgetRendererState();
}

class _LGStringWidgetRendererState extends State<LGStringWidgetRenderer> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.widget.value?.toString() ?? '',
    );
  }

  @override
  void didUpdateWidget(LGStringWidgetRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.widget.value != oldWidget.widget.value) {
      _controller.text = widget.widget.value?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              widget.widget.name,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 22,
              child: TextField(
                controller: _controller,
                style: const TextStyle(fontSize: 11, color: Colors.white),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  filled: true,
                  fillColor: Colors.black26,
                  hintText: widget.widget.placeholder,
                  hintStyle: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(3),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: widget.onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Multiline text widget for nodes
class LGTextWidgetRenderer extends StatefulWidget {
  final LGWidget widget;
  final void Function(String value)? onChanged;

  const LGTextWidgetRenderer({
    super.key,
    required this.widget,
    this.onChanged,
  });

  @override
  State<LGTextWidgetRenderer> createState() => _LGTextWidgetRendererState();
}

class _LGTextWidgetRendererState extends State<LGTextWidgetRenderer> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.widget.value?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.widget.name,
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 60,
            child: TextField(
              controller: _controller,
              maxLines: 3,
              style: const TextStyle(fontSize: 11, color: Colors.white),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.all(6),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(3),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: widget.onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
