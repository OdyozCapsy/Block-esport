import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/cell.dart';
import 'next_preview.dart';

class OpponentPanel extends StatelessWidget {
  final String playerName;
  final Cell? nextA;
  final Cell? nextB;
  final List<List<Cell>> grid;
  final int cols;
  final int rows;
  final double maxWidth;

  const OpponentPanel({
    super.key,
    required this.playerName,
    required this.nextA,
    required this.nextB,
    required this.grid,
    required this.cols,
    required this.rows,
    this.maxWidth = 220,
  });

  @override
  Widget build(BuildContext context) {
    final aspect = cols / rows; // 6/10
    final boardW = maxWidth;
    final boardH = boardW / aspect;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(playerName, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        NextPreview(a: nextA, b: nextB, boxSide: 36, vertical: true),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: SizedBox(
            width: boardW,
            height: boardH,
            child: CustomPaint(painter: _MiniBoardPainter(grid: grid, cols: cols, rows: rows)),
          ),
        ),
      ],
    );
  }
}

class _MiniBoardPainter extends CustomPainter {
  final List<List<Cell>> grid;
  final int cols;
  final int rows;

  _MiniBoardPainter({required this.grid, required this.cols, required this.rows});

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / cols;
    final cellH = size.height / rows;

    final bg = Paint()..color = const Color(0xFF0E1116);
    canvas.drawRect(Offset.zero & size, bg);

    final gridBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withOpacity(0.06);

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final rect = Rect.fromLTWH(x * cellW, y * cellH, cellW, cellH);
        final c = grid[y][x];
        if (!c.isEmpty) _drawCell(canvas, rect, c);
        canvas.drawRect(rect, gridBorder);
      }
    }
  }

  void _drawCell(Canvas canvas, Rect rect, Cell c) {
    final fill = Paint()..style = PaintingStyle.fill;
    Color base = switch (c.color) {
      1 => Colors.red,
      2 => Colors.green,
      3 => Colors.blue,
      4 => Colors.amber,
      5 => Colors.purple,
      _ => Colors.grey,
    };
    fill.color = base.withOpacity(0.9);

    final rr = RRect.fromRectAndRadius(rect.deflate(1.5), const Radius.circular(4));
    canvas.drawRRect(rr, fill);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withOpacity(0.5);
    canvas.drawRRect(rr, stroke);

    if (c.isSpecial) {
      final center = rect.center;
      final r = min(rect.width, rect.height) * 0.22;
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withOpacity(0.9);
      final dot = Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withOpacity(0.9);
      canvas.drawCircle(center, r, ring);
      canvas.drawCircle(center, r * 0.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniBoardPainter oldDelegate) => true;
}
