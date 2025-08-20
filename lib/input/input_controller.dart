import 'dart:async';
import 'package:flutter/services.dart';
import '../core/rules.dart';
import '../game/game_state.dart';

class InputController {
  final GameState gs;

  bool _leftHeld = false;
  bool _rightHeld = false;
  bool _downHeld = false;

  Timer? _dasTimer;
  Timer? _arrTimer;

  InputController(this.gs);

  void dispose() {
    _dasTimer?.cancel();
    _arrTimer?.cancel();
  }

  // Utilise LogicalKeyboardKey (portable web/desktop)
  void handleKeyEvent(RawKeyEvent e) {
    final isDown = e is RawKeyDownEvent;
    final key = e.logicalKey;

    // Empêche de traiter les repeats trop rapidement pour les touches non-repétées
    // (on laisse DAS/ARR faire le repeat horizontal)
    if (e is RawKeyDownEvent && e.repeat) {
      // On laisse arrow down répéter pour le soft drop tenu
      if (key != LogicalKeyboardKey.arrowDown) return;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      _leftHeld = isDown;
      if (isDown) _startRepeat(left: true);
      else _stopRepeatIfNoHold();
      return;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      _rightHeld = isDown;
      if (isDown) _startRepeat(left: false);
      else _stopRepeatIfNoHold();
      return;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _downHeld = isDown;
      return;
    }

    if (isDown && (key == LogicalKeyboardKey.keyX || key == LogicalKeyboardKey.arrowUp)) {
      gs.rotateCW();
      return;
    }

    if (isDown && key == LogicalKeyboardKey.keyZ) {
      gs.rotateCCW();
      return;
    }

    if (isDown && key == LogicalKeyboardKey.space) {
      gs.softDropToFloor();
      return;
    }
  }

  bool get softDropHeld => _downHeld;

  void _startRepeat({required bool left}) {
    // move immédiat
    left ? gs.moveLeft() : gs.moveRight();

    _dasTimer?.cancel();
    _arrTimer?.cancel();

    _dasTimer = Timer(Duration(milliseconds: Rules.dasMs), () {
      _arrTimer = Timer.periodic(Duration(milliseconds: Rules.arrMs), (_) {
        if (left) {
          if (_leftHeld) gs.moveLeft(); else _arrTimer?.cancel();
        } else {
          if (_rightHeld) gs.moveRight(); else _arrTimer?.cancel();
        }
      });
    });
  }

  void _stopRepeatIfNoHold() {
    if (!_leftHeld && !_rightHeld) {
      _dasTimer?.cancel();
      _arrTimer?.cancel();
    }
  }
}
