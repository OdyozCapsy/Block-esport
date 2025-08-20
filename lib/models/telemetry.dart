import '../core/cell.dart';

class Telemetry {
  final String grid; // encodé compact
  final int nextAColor;
  final bool nextASpecial;
  final int nextBColor;
  final bool nextBSpecial;
  final int score;
  final int chain;

  Telemetry({
    required this.grid,
    required this.nextAColor,
    required this.nextASpecial,
    required this.nextBColor,
    required this.nextBSpecial,
    required this.score,
    required this.chain,
  });

  Map<String, dynamic> toMap() => {
    'grid': grid,
    'nextAColor': nextAColor,
    'nextASpecial': nextASpecial,
    'nextBColor': nextBColor,
    'nextBSpecial': nextBSpecial,
    'score': score,
    'chain': chain,
    'updatedAt': DateTime.now().millisecondsSinceEpoch,
  };

  static Telemetry fromMap(Map<String, dynamic> m) => Telemetry(
    grid: m['grid'] ?? '',
    nextAColor: (m['nextAColor'] ?? 0) as int,
    nextASpecial: (m['nextASpecial'] ?? false) as bool,
    nextBColor: (m['nextBColor'] ?? 0) as int,
    nextBSpecial: (m['nextBSpecial'] ?? false) as bool,
    score: (m['score'] ?? 0) as int,
    chain: (m['chain'] ?? 0) as int,
  );
}

/// --- encode / decode de la grille 6x10 (60 cellules) ---
/// Chaque cellule -> 2 chars :
///  - premier: couleur en base36 (0-9 a-z)
///  - second: 'e' vide, 'n' normal, 's' special
class GridCodec {
  static String encode(List<List<Cell>> grid) {
    final rows = grid.length;
    final cols = grid[0].length;
    final sb = StringBuffer();
    for (int y=0;y<rows;y++) {
      for (int x=0;x<cols;x++) {
        final c = grid[y][x];
        final colorCh = _base36(c.color);
        final typeCh = c.isEmpty ? 'e' : (c.isSpecial ? 's' : 'n');
        sb.write(colorCh);
        sb.write(typeCh);
      }
    }
    return sb.toString();
  }

  static List<List<Cell>> decode(String s, int rows, int cols) {
    final grid = List.generate(rows, (_) => List.generate(cols, (_) => const Cell.empty()));
    int i = 0;
    for (int y=0;y<rows;y++) {
      for (int x=0;x<cols;x++) {
        if (i+1 >= s.length) return grid;
        final color = _fromBase36(s[i]);
        final t = s[i+1];
        i += 2;
        if (t == 'e' || color == 0) {
          grid[y][x] = const Cell.empty();
        } else if (t == 's') {
          grid[y][x] = Cell.special(color);
        } else {
          grid[y][x] = Cell.normal(color);
        }
      }
    }
    return grid;
  }

  static String _base36(int v) => v.toRadixString(36);
  static int _fromBase36(String ch) => int.tryParse(ch, radix: 36) ?? 0;
}
