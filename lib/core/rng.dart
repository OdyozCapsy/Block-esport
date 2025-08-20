import 'dart:math';

/// Wrapper RNG pour pouvoir passer un seed plus tard (replay).
class Rng {
  final Random _rng;
  Rng([int? seed]) : _rng = Random(seed);
  int nextInt(int max) => _rng.nextInt(max);
  double nextDouble() => _rng.nextDouble();
  bool nextBool() => _rng.nextBool();
}
