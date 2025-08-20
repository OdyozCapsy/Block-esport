import 'dart:math';
import 'package:flutter/material.dart';
import '../../game/game_state.dart';
import '../../core/cell.dart';

class BoardPainter extends CustomPainter {
  final GameState gs;
  BoardPainter({required this.gs});

  @override
  void paint(Canvas canvas, Size size) {
    final w = gs.cols;
    final h = gs.rows;
    final cellW = size.width / w;
    final cellH = size.height / h;

    // BG
    final bg = Paint()..color = const Color(0xFF0E1116);
    canvas.drawRect(Offset.zero & size, bg);

    // Grille + cellules posées
    final gridBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withOpacity(0.06);

    // Squash uniquement quand il y a eu une destruction (ou explosion totale)
    final squashY = gs.squashScaleY();
    canvas.save();
    canvas.translate(0, size.height * (1 - squashY) * 0.5);
    canvas.scale(1.0, squashY);

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final rect = Rect.fromLTWH(x * cellW, y * cellH, cellW, cellH);
        final c = gs.grid[y][x];
        if (!c.isEmpty) _drawCell(canvas, rect, c, flashing: gs.isFlashing(x, y));
        canvas.drawRect(rect, gridBorder);
      }
    }

    // Paire active : offset vertical par cellule, seulement si la cellule peut visuellement descendre
    final p = gs.current;
    if (p != null) {
      // set des positions de la paire pour gérer "la case sous le haut est l'autre bloc de la paire"
      final pairPos = <(int, int)>{};
      final cells = p.cells();
      for (final (x, y, _) in cells) {
        pairPos.add((x, y));
      }

      for (final (x, y, cell) in cells) {
        if (x < 0 || x >= w || y < 0 || y >= h) continue;

        // peut-on descendre cette cellule ? (si dessous = autre cellule de la paire -> OK, sinon il faut que grid soit vide)
        bool canDescend = false;
        final ny = y + 1;
        if (ny < h) {
          if (pairPos.contains((x, ny))) {
            canDescend = true; // l'autre moitié de la paire est dessous : on peut interpoler
          } else if (gs.grid[ny][x].isEmpty) {
            canDescend = true; // case vide : on peut interpoler
          }
        }
        final offsetY = canDescend ? gs.fallProgress * cellH : 0.0;

        final rect = Rect.fromLTWH(x * cellW, y * cellH + offsetY, cellW, cellH);
        _drawCell(canvas, rect, cell, active: true);
      }
    }

    canvas.restore();

    // Indication lock delay (fine barre rouge en bas)
    if (gs.isInLockDelay) {
      final bar = Paint()..color = Colors.red.withOpacity(0.25);
      canvas.drawRect(Rect.fromLTWH(0, size.height - 4, size.width, 4), bar);
    }

    // --- Effet d’explosion/flash après une grosse destruction ou _explodeAll() ---
    _drawBlast(canvas, size);
  }

  void _drawCell(Canvas canvas, Rect rect, Cell c, {bool active = false, bool flashing = false}) {
    final fill = Paint()..style = PaintingStyle.fill;
    Color base = switch (c.color) {
      1 => Colors.red,
      2 => Colors.green,
      3 => Colors.blue,
      4 => Colors.amber,
      5 => Colors.purple,
      _ => Colors.grey,
    };

    if (flashing) base = Colors.white;
    fill.color = base.withOpacity(active ? 0.95 : 0.85);

    final rr = RRect.fromRectAndRadius(rect.deflate(2), const Radius.circular(6));
    canvas.drawRRect(rr, fill);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2 : 1.2
      ..color = Colors.white.withOpacity(active ? 0.9 : 0.4);
    canvas.drawRRect(rr, stroke);

    if (c.isSpecial) {
      final center = rect.center;
      final radius = min(rect.width, rect.height) * 0.25;
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withOpacity(flashing ? 0.2 : 0.9);
      final dot = Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withOpacity(flashing ? 0.2 : 0.9);
      canvas.drawCircle(center, radius, ring);
      canvas.drawCircle(center, radius * 0.5, dot);
    }
  }

  /// Petit effet "blast": flash court + onde circulaire qui se propage
  void _drawBlast(Canvas canvas, Size size) {
    final stamp = gs.squashAtMs;
    if (stamp == null) return;

    final dt = DateTime.now().millisecondsSinceEpoch - stamp;
    // Fenêtre d'effet : ~280 ms pour l'onde, ~180 ms pour le flash
    const flashDur = 180.0;
    const ringDur = 280.0;

    // Flash plein écran (fade-out rapide)
    if (dt >= 0 && dt < flashDur) {
      final t = 1.0 - (dt / flashDur).clamp(0.0, 1.0);
      final flash = Paint()..color = Colors.white.withOpacity(0.15 * t);
      canvas.drawRect(Offset.zero & size, flash);
    }

    // Onde circulaire
    if (dt >= 0 && dt < ringDur) {
      final t = (dt / ringDur).clamp(0.0, 1.0);
      final cx = size.width / 2;
      final cy = size.height / 2;
      final maxR = sqrt(cx * cx + cy * cy) + 8.0;
      final r = max(0.0, maxR * t);

      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = lerpDouble(6, 1.5, t)!
        ..color = Colors.white.withOpacity(lerpDouble(0.35, 0.0, t)!);

      canvas.drawCircle(Offset(cx, cy), r, ring);
    }
  }

  double? lerpDouble(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(covariant BoardPainter old) => true;
}
