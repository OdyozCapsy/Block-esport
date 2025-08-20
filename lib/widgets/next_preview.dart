import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/cell.dart';

class NextPreview extends StatelessWidget {
  final Cell? a;
  final Cell? b;

  /// Taille du carré de preview (pixels)
  final double boxSide;

  /// Affichage vertical (comme la paire qui tombe) ou horizontal
  final bool vertical;

  const NextPreview({
    super.key,
    required this.a,
    required this.b,
    this.boxSide = 56,   // plus compact par défaut
    this.vertical = true // par défaut: empilé vertical (comme in-game)
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: vertical ? boxSide : boxSide,
      height: vertical ? (boxSide + 8 + boxSide) : boxSide,
      child: CustomPaint(
        painter: _NextPainter(a: a, b: b, vertical: vertical),
        size: Size(vertical ? boxSide : (boxSide * 2 + 8), vertical ? (boxSide * 2 + 8) : boxSide),
      ),
    );
  }
}

class _NextPainter extends CustomPainter {
  final Cell? a;
  final Cell? b;
  final bool vertical;

  _NextPainter({required this.a, required this.b, required this.vertical});

  @override
  void paint(Canvas canvas, Size size) {
    // petite carte translucide
    final area = Rect.fromLTWH(0, 0, size.width, size.height);
    final bg = Paint()..color = const Color(0xFF151A21).withOpacity(0.9);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFFFFFF).withOpacity(0.10);
    final r = RRect.fromRectAndRadius(area, const Radius.circular(10));
    canvas.drawRRect(r, bg);
    canvas.drawRRect(r, border);

    if (a == null || b == null) return;

    if (vertical) {
      final cell = Size(size.width - 12, (size.height - 12 - 8) / 2);
      final left = 6.0;
      final topA = 6.0;
      final topB = topA + cell.height + 8.0;

      _drawCell(canvas, Rect.fromLTWH(left, topA, cell.width, cell.height), a!);
      _drawCell(canvas, Rect.fromLTWH(left, topB, cell.width, cell.height), b!);
    } else {
      final cell = Size((size.width - 12 - 8) / 2, size.height - 12);
      final top = 6.0;
      final leftA = 6.0;
      final leftB = leftA + cell.width + 8.0;

      _drawCell(canvas, Rect.fromLTWH(leftA, top, cell.width, cell.height), a!);
      _drawCell(canvas, Rect.fromLTWH(leftB, top, cell.width, cell.height), b!);
    }
  }

  void _drawCell(Canvas canvas, Rect rect, Cell c) {
    final fill = Paint()..style = PaintingStyle.fill;
    fill.color = switch (c.color) {
      1 => Colors.red,
      2 => Colors.green,
      3 => Colors.blue,
      4 => Colors.amber,
      5 => Colors.purple,
      _ => Colors.grey,
    }.withOpacity(0.95);

    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas.drawRRect(rr, fill);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withOpacity(0.85);
    canvas.drawRRect(rr, stroke);

    if (c.isSpecial) {
      final center = rect.center;
      final radius = min(rect.width, rect.height) * 0.25;
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withOpacity(0.95);
      final dot = Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withOpacity(0.95);
      canvas.drawCircle(center, radius, ring);
      canvas.drawCircle(center, radius * 0.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _NextPainter oldDelegate) =>
      oldDelegate.a != a || oldDelegate.b != b || oldDelegate.vertical != vertical;
}
