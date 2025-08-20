import 'package:flutter/material.dart';

class MiniBoard extends StatelessWidget {
  final List<List<String>> grid;
  const MiniBoard({super.key, required this.grid});

  @override
  Widget build(BuildContext context) {
    final rows = grid.length;
    final cols = rows == 0 ? 0 : grid[0].length;
    const cellSize = 12.0;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var y = 0; y < rows; y++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var x = 0; x < cols; x++)
                  _MiniCell(char: grid[y][x]),
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniCell extends StatelessWidget {
  final String char; // '.', 'A'.., 'a'..
  const _MiniCell({required this.char});

  @override
  Widget build(BuildContext context) {
    final empty = char == '.';
    final isSpecial = !empty && (char.toLowerCase() == char);
    final base = char.toUpperCase();
    final color = _colorFor(base);

    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.all(0.5),
      decoration: BoxDecoration(
        color: empty ? Colors.transparent : color,
        borderRadius: BorderRadius.circular(2),
        border: isSpecial && !empty ? Border.all(color: Colors.white, width: 1) : null,
      ),
    );
  }

  Color _colorFor(String base) {
    switch (base) {
      case 'A': return Colors.red;
      case 'B': return Colors.green;
      case 'C': return Colors.blue;
      case 'D': return Colors.yellow;
      case 'E': return Colors.purple;
      case 'F': return Colors.orange;
      default:  return Colors.grey.shade600;
    }
  }
}
