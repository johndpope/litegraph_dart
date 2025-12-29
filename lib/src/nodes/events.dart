import 'dart:async';
import 'package:flutter/material.dart';
import '../core/types/types.dart';
import '../core/graph/registry.dart';

/// Event trigger node
class LGEventTriggerNode extends LGNode {
  LGEventTriggerNode() : super(id: 0, type: 'events/trigger', title: 'Trigger') {
    addInput('trigger', LGSlotTypes.action);
    addOutput('onTrigger', LGSlotTypes.event);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    triggerSlot(0, param);
  }
}

/// Button trigger (manual event)
class LGButtonTriggerNode extends LGNode {
  LGButtonTriggerNode() : super(id: 0, type: 'events/button', title: 'Button') {
    addOutput('onClick', LGSlotTypes.event);
    addWidget(
      LGWidgetType.button,
      'Trigger',
      null,
      callback: (_) => triggerSlot(0, null),
    );
    mode = LGNodeMode.never;
    bgcolor = const Color(0xFF664422);
  }
}

/// Delay node
class LGDelayNode extends LGNode {
  Timer? _timer;

  LGDelayNode() : super(id: 0, type: 'events/delay', title: 'Delay') {
    addInput('trigger', LGSlotTypes.action);
    addInput('time', LGSlotTypes.number);
    addOutput('onComplete', LGSlotTypes.event);
    addWidget(
      LGWidgetType.number,
      'time',
      1.0,
      options: {'property': 'time', 'min': 0.0},
    );
    properties['time'] = 1.0;
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    final delay = getInputData<num>(1) ?? properties['time'] as num? ?? 1.0;
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: (delay.toDouble() * 1000).toInt()), () {
      triggerSlot(0, param);
    });
  }

  @override
  void onRemoved() {
    _timer?.cancel();
    super.onRemoved();
  }
}

/// Timer node (repeating)
class LGTimerNode extends LGNode {
  Timer? _timer;
  bool _running = false;

  LGTimerNode() : super(id: 0, type: 'events/timer', title: 'Timer') {
    addInput('start', LGSlotTypes.action);
    addInput('stop', LGSlotTypes.action);
    addOutput('onTick', LGSlotTypes.event);
    addWidget(
      LGWidgetType.number,
      'interval',
      1.0,
      options: {'property': 'interval', 'min': 0.01},
    );
    properties['interval'] = 1.0;
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    if (inputs[0].linkId != null && !_running) {
      // Start
      _running = true;
      final interval = (properties['interval'] as num?)?.toDouble() ?? 1.0;
      _timer = Timer.periodic(
        Duration(milliseconds: (interval * 1000).toInt()),
        (_) => triggerSlot(0, null),
      );
    } else if (inputs[1].linkId != null) {
      // Stop
      _running = false;
      _timer?.cancel();
    }
  }

  @override
  void onRemoved() {
    _timer?.cancel();
    super.onRemoved();
  }
}

/// Counter node
class LGCounterNode extends LGNode {
  int _count = 0;

  LGCounterNode() : super(id: 0, type: 'events/counter', title: 'Counter') {
    addInput('increment', LGSlotTypes.action);
    addInput('decrement', LGSlotTypes.action);
    addInput('reset', LGSlotTypes.action);
    addOutput('count', LGSlotTypes.number);
    addOutput('onCount', LGSlotTypes.event);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    if (inputs[0].linkId != null) {
      _count++;
      triggerSlot(1, _count);
    } else if (inputs[1].linkId != null) {
      _count--;
      triggerSlot(1, _count);
    } else if (inputs[2].linkId != null) {
      _count = 0;
      triggerSlot(1, _count);
    }
  }

  @override
  void onExecute() {
    setOutputData(0, _count);
  }
}

/// Sequence node (triggers outputs in order)
class LGSequenceNode extends LGNode {
  LGSequenceNode() : super(id: 0, type: 'events/sequence', title: 'Sequence') {
    addInput('trigger', LGSlotTypes.action);
    addOutput('out1', LGSlotTypes.event);
    addOutput('out2', LGSlotTypes.event);
    addOutput('out3', LGSlotTypes.event);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    for (int i = 0; i < outputs.length; i++) {
      triggerSlot(i, param);
    }
  }
}

/// Gate event (only triggers if condition is true)
class LGEventGateNode extends LGNode {
  LGEventGateNode() : super(id: 0, type: 'events/eventGate', title: 'Event Gate') {
    addInput('trigger', LGSlotTypes.action);
    addInput('condition', LGSlotTypes.boolean);
    addOutput('onTrigger', LGSlotTypes.event);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    final condition = getInputData<bool>(1) ?? true;
    if (condition) {
      triggerSlot(0, param);
    }
  }
}

/// Toggle node (alternates between true/false)
class LGToggleNode extends LGNode {
  bool _state = false;

  LGToggleNode() : super(id: 0, type: 'events/toggle', title: 'Toggle') {
    addInput('toggle', LGSlotTypes.action);
    addInput('setTrue', LGSlotTypes.action);
    addInput('setFalse', LGSlotTypes.action);
    addOutput('state', LGSlotTypes.boolean);
    addOutput('onChange', LGSlotTypes.event);
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    if (inputs[0].linkId != null) {
      _state = !_state;
      triggerSlot(1, _state);
    } else if (inputs[1].linkId != null) {
      _state = true;
      triggerSlot(1, _state);
    } else if (inputs[2].linkId != null) {
      _state = false;
      triggerSlot(1, _state);
    }
  }

  @override
  void onExecute() {
    setOutputData(0, _state);
  }
}

/// On Start event
class LGOnStartNode extends LGNode {
  bool _triggered = false;

  LGOnStartNode() : super(id: 0, type: 'events/onStart', title: 'On Start') {
    addOutput('onStart', LGSlotTypes.event);
    mode = LGNodeMode.always;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onStart() {
    _triggered = false;
  }

  @override
  void onExecute() {
    if (!_triggered) {
      _triggered = true;
      triggerSlot(0, null);
    }
  }
}

/// On Change event (triggers when input changes)
class LGOnChangeNode extends LGNode {
  dynamic _lastValue;

  LGOnChangeNode() : super(id: 0, type: 'events/onChange', title: 'On Change') {
    addInput('value', LGSlotTypes.wildcard);
    addOutput('onChange', LGSlotTypes.event);
    addOutput('value', LGSlotTypes.wildcard);
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onExecute() {
    final value = getInputData(0);
    if (value != _lastValue) {
      _lastValue = value;
      triggerSlot(0, value);
    }
    setOutputData(1, value);
  }
}

/// Throttle node (limits trigger frequency)
class LGThrottleNode extends LGNode {
  int _lastTriggerTime = 0;

  LGThrottleNode() : super(id: 0, type: 'events/throttle', title: 'Throttle') {
    addInput('trigger', LGSlotTypes.action);
    addOutput('onTrigger', LGSlotTypes.event);
    addWidget(
      LGWidgetType.number,
      'interval',
      0.1,
      options: {'property': 'interval', 'min': 0.0},
    );
    properties['interval'] = 0.1;
    mode = LGNodeMode.onEvent;
    bgcolor = const Color(0xFF664422);
  }

  @override
  void onAction(String actionName, dynamic param) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final interval = ((properties['interval'] as num?)?.toDouble() ?? 0.1) * 1000;

    if (now - _lastTriggerTime >= interval) {
      _lastTriggerTime = now;
      triggerSlot(0, param);
    }
  }
}

/// Register all event nodes
void registerEventNodes() {
  final registry = LiteGraphRegistry.instance;

  registry.registerNodeType('events/trigger', () => LGEventTriggerNode(),
      title: 'Trigger', description: 'Forward trigger event');
  registry.registerNodeType('events/button', () => LGButtonTriggerNode(),
      title: 'Button', description: 'Manual trigger button');
  registry.registerNodeType('events/delay', () => LGDelayNode(),
      title: 'Delay', description: 'Delay trigger by time');
  registry.registerNodeType('events/timer', () => LGTimerNode(),
      title: 'Timer', description: 'Repeating timer');
  registry.registerNodeType('events/counter', () => LGCounterNode(),
      title: 'Counter', description: 'Count events');
  registry.registerNodeType('events/sequence', () => LGSequenceNode(),
      title: 'Sequence', description: 'Trigger outputs in order');
  registry.registerNodeType('events/eventGate', () => LGEventGateNode(),
      title: 'Event Gate', description: 'Conditional event gate');
  registry.registerNodeType('events/toggle', () => LGToggleNode(),
      title: 'Toggle', description: 'Toggle between true/false');
  registry.registerNodeType('events/onStart', () => LGOnStartNode(),
      title: 'On Start', description: 'Trigger on graph start');
  registry.registerNodeType('events/onChange', () => LGOnChangeNode(),
      title: 'On Change', description: 'Trigger when value changes');
  registry.registerNodeType('events/throttle', () => LGThrottleNode(),
      title: 'Throttle', description: 'Limit trigger frequency');
}
