import '../core/cell.dart';

class GridCodec {
  static String encodeCells(List<List<Cell>> grid) {
    final sb = StringBuffer();
    final rows = grid.length;
    final cols = rows == 0 ? 0 : grid[0].length;
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final c = grid[y][x];
        if (c.isEmpty) {
          sb.write('.');
        } else {
          final idx = (c.color.clamp(1, 26)) as int; // 1..26
          final base = String.fromCharCode(64 + idx); // 1->A
          sb.write(c.isSpecial ? base.toLowerCase() : base);
        }
      }
      sb.write('/'); // séparateur de ligne
    }
    return sb.toString();
  }

  /// Décode en grille de caractères ('.', 'A'.., 'a'..)
  static List<List<String>> decodeToChars(String encoded) {
    final rows = <List<String>>[];
    for (final line in encoded.split('/')) {
      if (line.isEmpty) continue;
      rows.add(line.split(''));
    }
    return rows;
  }
}
