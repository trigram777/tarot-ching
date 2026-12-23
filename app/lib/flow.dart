/// A reading on its way: what the cast screen hands to the draw, and the draw to the spread.
library;

import 'engine/engine.dart';

class CastDone {
  final String question;
  final Cast cast;
  final Source castSource;

  /// The calculator's steering tosses: none for almost every cast.
  final List<int> steering;
  final Left left;

  CastDone({
    required this.question,
    required this.cast,
    required this.castSource,
    required this.steering,
    required this.left,
  });

  Card get leftCard => major(left.left);
}
