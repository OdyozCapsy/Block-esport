enum CellKind { empty, normal, special }

class Cell {
  final int color; // 0=empty, 1..N
  final CellKind kind;

  const Cell._(this.color, this.kind);
  const Cell.empty() : this._(0, CellKind.empty);
  const Cell.normal(int color) : this._(color, CellKind.normal);
  const Cell.special(int color) : this._(color, CellKind.special);

  bool get isEmpty => kind == CellKind.empty;
  bool get isSpecial => kind == CellKind.special;
  bool get isNormal => kind == CellKind.normal;

  Cell withColor(int c) => switch (kind) {
    CellKind.empty => const Cell.empty(),
    CellKind.normal => Cell.normal(c),
    CellKind.special => Cell.special(c),
  };
}
