import 'cell.dart';

/// Orientation:
/// 0: vertical (b sous a)
/// 1: horizontal (b à droite)
/// 2: vertical (b au-dessus)
/// 3: horizontal (b à gauche)
class ActivePair {
  final int pivotX;
  final int pivotY;
  final int orientation; // 0..3
  final Cell a; // pivot
  final Cell b; // second

  const ActivePair({
    required this.pivotX,
    required this.pivotY,
    required this.orientation,
    required this.a,
    required this.b,
  });

  List<(int x, int y, Cell)> cells() {
    final (dx, dy) = switch (orientation & 3) {
      0 => (0, 1),
      1 => (1, 0),
      2 => (0, -1),
      _ => (-1, 0),
    };
    return [
      (pivotX, pivotY, a),
      (pivotX + dx, pivotY + dy, b),
    ];
  }

  ActivePair moved(int dx, int dy) => ActivePair(
    pivotX: pivotX + dx,
    pivotY: pivotY + dy,
    orientation: orientation,
    a: a,
    b: b,
  );

  ActivePair rotatedCW() => ActivePair(
    pivotX: pivotX,
    pivotY: pivotY,
    orientation: (orientation + 1) & 3,
    a: a,
    b: b,
  );

  ActivePair rotatedCCW() => ActivePair(
    pivotX: pivotX,
    pivotY: pivotY,
    orientation: (orientation + 3) & 3,
    a: a,
    b: b,
  );
}
