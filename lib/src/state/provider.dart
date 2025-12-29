import 'package:flutter/widgets.dart';
import 'canvas_state.dart';

/// Provider for LiteGraph canvas state
class LiteGraphProvider extends InheritedNotifier<LGCanvasState> {
  const LiteGraphProvider({
    super.key,
    required LGCanvasState state,
    required super.child,
  }) : super(notifier: state);

  /// Get canvas state from context
  static LGCanvasState of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<LiteGraphProvider>();
    assert(provider != null, 'No LiteGraphProvider found in context');
    return provider!.notifier!;
  }

  /// Get canvas state from context (nullable)
  static LGCanvasState? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LiteGraphProvider>()
        ?.notifier;
  }

  @override
  bool updateShouldNotify(LiteGraphProvider oldWidget) {
    return notifier != oldWidget.notifier;
  }
}

/// Consumer widget for LiteGraph state
class LiteGraphConsumer extends StatelessWidget {
  final Widget Function(BuildContext context, LGCanvasState state) builder;

  const LiteGraphConsumer({
    super.key,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final state = LiteGraphProvider.of(context);
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) => builder(context, state),
    );
  }
}

/// Scope widget that provides both graph and canvas state
class LiteGraphScope extends StatefulWidget {
  final LGCanvasState state;
  final Widget child;

  const LiteGraphScope({
    super.key,
    required this.state,
    required this.child,
  });

  @override
  State<LiteGraphScope> createState() => _LiteGraphScopeState();
}

class _LiteGraphScopeState extends State<LiteGraphScope> {
  @override
  Widget build(BuildContext context) {
    return LiteGraphProvider(
      state: widget.state,
      child: widget.child,
    );
  }
}
