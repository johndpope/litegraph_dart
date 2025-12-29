// Nodes barrel file
export 'base.dart';
export 'math.dart';
export 'logic.dart';
export 'events.dart';
export 'string.dart';

import 'base.dart';
import 'math.dart';
import 'logic.dart';
import 'events.dart';
import 'string.dart';

/// Register all built-in nodes
void registerAllNodes() {
  registerBaseNodes();
  registerMathNodes();
  registerLogicNodes();
  registerEventNodes();
  registerStringNodes();
}
