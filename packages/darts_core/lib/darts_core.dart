import 'package:darts_models/darts_models.dart';

/// Only the controller may apply an input to a committed revision.
abstract interface class Rules<Input> {
  Snapshot apply(Snapshot current, Input input);
}
