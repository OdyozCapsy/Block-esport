import 'dart:async'; // Timer
import 'dart:math';
import 'dart:ui' as ui show clampDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';

import '../core/cell.dart';
import '../game/game_state.dart';
import '../core/rules.dart';
import '../widgets/board_painter.dart';
import '../widgets/controls_bar.dart';
import '../widgets/hud.dart';
import '../widgets/next_preview.dart';
import '../input/input_controller.dart';

// Réseau (WebSocket) + encodage compact de la grille
import '../services/ws_service.dart';
import '../utils/grid_codec.dart';
import '../widgets/opponent_panel.dart';
import '../widgets/game_over_dialog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  // ---- état de préparation / fin de match ----
  bool _ready = false;       // arguments reçus + moteur init
  bool _matchEnded = false;  // KO local ou adverse → on fige
  bool _sentGameOver = false;
  bool _dialogShown = false;

  // ---- Jeu local ----
  GameState? gs;
  InputController? input;
  final FocusNode _focusNode = FocusNode();

  late Ticker _ticker;
  int _lastMs = 0;

  // ---- Réseau ----
  final ws = WsService.instance;
  int? seed;
  List<dynamic>? players;
  String? myId;

  Timer? _stateTimer;

  // ---- Adversaire (mini panneau) ----
  List<List<String>>? oppGridChars;
  String? oppNext;
  bool opponentGameOver = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final rawArgs = ModalRoute.of(context)?.settings.arguments;
    if (rawArgs is! Map) {
      _ready = false;
      setState(() {});
      return;
    }

    try {
      seed   = rawArgs["seed"] as int?;
      players = rawArgs["players"] as List<dynamic>?;
      myId   = rawArgs["me"] as String?;
    } catch (_) {
      _ready = false;
      setState(() {});
      return;
    }

    if (seed == null || players == null || myId == null) {
      _ready = false;
      setState(() {});
      return;
    }

    _newGameWithSeed(seed!);

    ws.onMessage = (msg) {
      if (!_ready) return;
      switch (msg["type"]) {
        case "opponent_state":
          if (_matchEnded) return;
          final st = msg["state"] as Map<String, dynamic>;
          oppGridChars = GridCodec.decodeToChars(st["grid"] as String? ?? "");
          oppNext = st["next"] as String?;
          if (mounted) setState(() {});
          break;

        case "garbage":
          if (_matchEnded) return;
          final n = (msg["amount"] as num?)?.toInt() ?? 0;
          if (n > 0) gs?.queueGarbage(n);
          break;

        case "opponent_game_over":
          if (!_matchEnded) {
            opponentGameOver = true;
            _matchEnded = true;
            _stateTimer?.cancel();
            if (mounted && !_dialogShown) {
              _dialogShown = true;
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => const GameOverDialog(victory: true),
              );
            }
          }
          break;
      }
    };

    _stateTimer?.cancel();
    _stateTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!_ready || _matchEnded) return;
      final g = gs;
      if (g == null) return;
      final encodedGrid = GridCodec.encodeCells(g.grid);
      final next = _encodeNext(g.nextA, g.nextB);
      ws.send({
        "type": "state_update",
        "state": {
          "grid": encodedGrid,
          "next": next,
          "t": DateTime.now().millisecondsSinceEpoch,
        }
      });
    });

    _ready = true;
    setState(() {});
  }

  void _newGameWithSeed(int s) {
    gs = GameState(seed: s);
    input = InputController(gs!);
    gs!.spawnOrEnd();
    _lastMs = 0;
    _sentGameOver = false;
    _dialogShown = false;
    _matchEnded = false;
  }

  void _onTick(Duration elapsed) {
    if (!_ready || _matchEnded) return;
    final g = gs;
    final inp = input;
    if (g == null || inp == null) return;

    final nowMs = elapsed.inMilliseconds;
    final dt = (_lastMs == 0) ? 0 : (nowMs - _lastMs).clamp(0, 100) as int;
    _lastMs = nowMs;
    if (dt <= 0) return;

    final interval = inp.softDropHeld ? Rules.softDropFallMs : g.fallMs;
    g.stepFrame(dt, intervalMs: interval);

    if (g.gameOver && !_sentGameOver) {
      _sentGameOver = true;
      _matchEnded = true;
      _stateTimer?.cancel();
      ws.send({"type": "game_over"});
      if (mounted && !_dialogShown) {
        _dialogShown = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const GameOverDialog(victory: false),
        );
      }
    }

    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    input?.dispose();
    _focusNode.dispose();
    _stateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || gs == null || input == null || seed == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Duel Puzzle')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Aucune partie en cours (arguments manquants)."),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text("Retour"),
              ),
            ],
          ),
        ),
      );
    }

    final g = gs!;
    final inp = input!;

    return RawKeyboardListener(
      autofocus: true,
      focusNode: _focusNode,
      onKey: (e) {
        if (_matchEnded) return;
        inp.handleKeyEvent(e);
        setState(() {});
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Duel Puzzle'),
          actions: [
            IconButton(
              tooltip: 'Rejouer (même seed)',
              onPressed: () {
                if (_matchEnded) return;
                setState(() {
                  _newGameWithSeed(seed!);
                  _focusNode.requestFocus();
                });
              },
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final totalW = constraints.maxWidth;
            final totalH = constraints.maxHeight;
            final showOpponent = totalW >= 900;

            const hudH = 40.0;
            const between = 6.0;
            final nextBoxSide = ui.clampDouble(totalW * 0.08, 42, 56);
            final nextH = nextBoxSide * 2 + 8;
            const controlsH = 56.0;
            const helpH = 22.0;
            final chromeH = hudH + between + nextH + between + controlsH + between + helpH + 12;

            final boardAvailH = max(120.0, totalH - chromeH);
            final boardAspect = Rules.cols / Rules.rows; // 6/10
            final boardWidthFromH = boardAvailH * boardAspect;
            final boardWidth = min(
              min(420.0, totalW * (showOpponent ? 0.5 : 0.9)),
              boardWidthFromH,
            );
            final boardHeight = boardWidth / boardAspect;
            final nextSide = nextBoxSide;

            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // --- Colonne principale ---
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: max(320, boardWidth + 24)),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Hud(
                                chain: g.chain,
                                speedMs: inp.softDropHeld ? Rules.softDropFallMs : g.fallMs,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Text(
                                'Seed: ${seed!}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: between),

                      SizedBox(
                        height: nextH,
                        child: Center(
                          child: NextPreview(
                            a: g.nextA,
                            b: g.nextB,
                            boxSide: nextSide,
                            vertical: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: between),

                      Center(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _focusNode.requestFocus(),
                          child: SizedBox(
                            width: boardWidth,
                            height: boardHeight,
                            child: CustomPaint(painter: BoardPainter(gs: g)),
                          ),
                        ),
                      ),
                      const SizedBox(height: between),

                      // ⚠️ Callbacks toujours non nullables (on retourne si match terminé)
                      ControlsBar(
                        onLeft: () { if (_matchEnded) return; g.moveLeft(); setState((){}); },
                        onRight: () { if (_matchEnded) return; g.moveRight(); setState((){}); },
                        onRotateCW: () { if (_matchEnded) return; g.rotateCW(); setState((){}); },
                        onRotateCCW: () { if (_matchEnded) return; g.rotateCCW(); setState((){}); },
                        onSoftDrop: () { if (_matchEnded) return; g.softDropToFloor(); setState((){}); },
                      ),
                      const SizedBox(height: between),
                      _help(),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),

                // --- Panneau adversaire ---
                if (showOpponent)
                  Padding(
                    padding: const EdgeInsets.only(left: 16.0, right: 8.0),
                    child: _buildOpponentPanel(totalW),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOpponentPanel(double totalW) {
    final maxW = min(240.0, totalW * 0.25);

    List<List<Cell>> grid = List.generate(
      Rules.rows,
          (y) => List.generate(Rules.cols, (x) => const Cell.empty()),
    );
    if (oppGridChars != null) {
      for (int y = 0; y < oppGridChars!.length && y < Rules.rows; y++) {
        for (int x = 0; x < oppGridChars![y].length && x < Rules.cols; x++) {
          final ch = oppGridChars![y][x];
          if (ch != ".") {
            final isSpecial = ch.toLowerCase() == ch;
            final color = (ch.toUpperCase().codeUnitAt(0) - 64).clamp(1, 26);
            grid[y][x] = isSpecial ? Cell.special(color) : Cell.normal(color);
          }
        }
      }
    }

    Cell? nextA;
    Cell? nextB;
    if (oppNext != null && oppNext!.length >= 2) {
      nextA = _decodeCell(oppNext![0]);
      nextB = _decodeCell(oppNext![1]);
    }

    return SizedBox(
      width: maxW,
      child: OpponentPanel(
        playerName: opponentGameOver ? "Adversaire K.O." : "Adversaire",
        nextA: nextA,
        nextB: nextB,
        grid: grid,
        cols: Rules.cols,
        rows: Rules.rows,
        maxWidth: maxW,
      ),
    );
  }

  Cell _decodeCell(String ch) {
    final isSpecial = ch.toLowerCase() == ch;
    final color = (ch.toUpperCase().codeUnitAt(0) - 64).clamp(1, 26);
    return isSpecial ? Cell.special(color) : Cell.normal(color);
  }

  Widget _help() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12.0),
    child: Text(
      'Clavier: ←/→ (DAS/ARR), ↓ tenu (soft drop), X/↑ (rotate CW), Z (CCW), Espace (hard drop).',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70),
    ),
  );

  // --- helpers encodage next ---
  String? _encodeNext(Cell? a, Cell? b) {
    if (a == null || b == null) return null;
    return '${_encCell(a)}${_encCell(b)}';
  }

  String _encCell(Cell c) {
    final idx = c.color.clamp(1, 26);
    final ch = String.fromCharCode(64 + idx); // 1->A
    return c.isSpecial ? ch.toLowerCase() : ch;
  }
}
