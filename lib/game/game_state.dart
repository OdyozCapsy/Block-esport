import '../core/cell.dart';
import '../core/active_pair.dart';
import '../core/rng.dart';
import '../core/rules.dart';

class GameState {
  final int cols;
  final int rows;
  final int colorCount;
  final Rng rng;

  late List<List<Cell>> grid; // [y][x]
  ActivePair? current;
  bool gameOver = false;

  // NEXT
  (Cell a, Cell b)? _nextPair;
  Cell? get nextA => _nextPair?.$1;
  Cell? get nextB => _nextPair?.$2;

  // Score/chain (score pas utilisé en VS, on garde chain pour les combos)
  int score = 0;
  int chain = 0;

  // Vitesses
  int fallMs;

  // Lock delay
  int _lockDelayLeftMs = 0;
  bool _touchingGround = false;

  // Boucle frame: accumulation & interpolation
  int _accumMs = 0;
  double _fallProgress = 0.0; // 0..1 du pas courant (pour l'interpolation visuelle)

  // Hooks anim
  int? squashAtMs;
  final List<((int x,int y), int tMs)> _flashCells = [];

  // ---- Garbage (malus) ----
  int _pendingGarbage = 0; // lignes en attente (appliquées après résolution)

  // ---- Explosion finale (victoire/défaite) ----
  bool _endExploding = false;
  int _endExplodeStartMs = 0;
  static const int _endExplodeDurationMs = 1100; // durée avant vidage complet

  GameState({
    int? seed,
    this.cols = Rules.cols,
    this.rows = Rules.rows,
    this.colorCount = Rules.colorCount,
    int? fallMs,
  })  : rng = Rng(seed),
        fallMs = fallMs ?? Rules.baseFallMs {
    grid = List.generate(rows, (_) => List.generate(cols, (_) => const Cell.empty()));
  }

  // ---------- génération ----------
  (Cell a, Cell b) _generateTwoCells() {
    final c1 = 1 + rng.nextInt(colorCount);
    final c2 = 1 + rng.nextInt(colorCount);
    final a = (rng.nextDouble() < Rules.specialProbability) ? Cell.special(c1) : Cell.normal(c1);
    final b = (rng.nextDouble() < Rules.specialProbability) ? Cell.special(c2) : Cell.normal(c2);
    return (a, b);
  }

  ActivePair _spawnedPairFromCells(Cell a, Cell b) {
    final startX = cols ~/ 2;
    final startY = 0;
    return ActivePair(pivotX: startX, pivotY: startY, orientation: 0, a: a, b: b);
  }

  void _ensureNextPair() { _nextPair ??= _generateTwoCells(); }

  void spawnOrEnd() {
    if (gameOver) return; // si déjà KO, ne respawn pas
    _ensureNextPair();
    final (na, nb) = _nextPair!;
    final p = _spawnedPairFromCells(na, nb);
    if (_canPlace(p)) {
      current = p;
      _nextPair = _generateTwoCells();
      _touchingGround = false;
      _lockDelayLeftMs = 0;
      _accumMs = 0;
      _fallProgress = 0;
    } else {
      gameOver = true;
      current = null;
    }
  }

  // ---------- util ----------
  bool _inBounds(int x, int y) => x >= 0 && x < cols && y >= 0 && y < rows;

  bool _canPlace(ActivePair p) {
    for (final (x, y, cell) in p.cells()) {
      if (!_inBounds(x, y)) return false;
      if (!grid[y][x].isEmpty) return false;
      if (cell.isEmpty) return false;
    }
    return true;
  }

  bool _wouldCollideDown(ActivePair p) {
    final down = p.moved(0, 1);
    return !_canPlace(down);
  }

  // ---------- boucle frame ----------
  /// dtMs = delta temps depuis le dernier frame.
  /// intervalMs = intervalle cible entre deux descentes d'une case (soft/normal).
  void stepFrame(int dtMs, {required int intervalMs}) {
    // Séquence d'explosion finale : on ignore la descente/inputs, on attend puis on vide
    if (_endExploding) {
      // pendant l'explosion, on force le "flash" visuel via isFlashing()
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _endExplodeStartMs >= _endExplodeDurationMs) {
        // Vidage complet
        for (int y = 0; y < rows; y++) {
          for (int x = 0; x < cols; x++) {
            grid[y][x] = const Cell.empty();
          }
        }
        _endExploding = false;
      }
      return;
    }

    if (gameOver) return;

    if (current == null) {
      spawnOrEnd();
      return;
    }

    // En lock delay ? On ne descend plus, on décrémente juste.
    if (_touchingGround && _lockDelayLeftMs > 0) {
      _lockDelayLeftMs -= dtMs;
      _fallProgress = 0; // pas d'interpolation pendant le lock
      if (_lockDelayLeftMs <= 0) _lockNow();
      return;
    }

    _accumMs += dtMs;
    // interpolation visuelle
    _fallProgress = (_accumMs.clamp(0, intervalMs)) / intervalMs;

    // Plusieurs steps si le frame est long (pas de “saut”)
    while (_accumMs >= intervalMs) {
      _accumMs -= intervalMs;

      final p = current!;
      final down = p.moved(0, 1);
      if (_canPlace(down)) {
        current = down;
        _touchingGround = false;
        _fallProgress = 0;
      } else {
        // touche → lock delay
        _touchingGround = true;
        _lockDelayLeftMs = Rules.lockDelayMs;
        _fallProgress = 0;
        break;
      }
    }
  }

  double get fallProgress => _fallProgress; // 0..1

  void _lockNow() {
    final p = current!;
    // Place les 2 blocs
    final placed = <(int x,int y)>[];
    for (final (x, y, cell) in p.cells()) {
      if (_inBounds(x, y)) {
        grid[y][x] = cell;
        placed.add((x,y));
      } else {
        gameOver = true;
      }
    }
    current = null;
    _touchingGround = false;
    _lockDelayLeftMs = 0;
    _accumMs = 0;
    _fallProgress = 0;

    // Séparation immédiate : chaque bloc tombe individuellement s'il y a un trou dessous.
    for (final (x0,y0) in placed) {
      _dropCellIndividually(x0, y0);
    }

    // ❌ plus de squash ici (on le garde uniquement quand ça détruit)
    // squashAtMs = DateTime.now().millisecondsSinceEpoch;

    _resolveAll();            // détruit + gravité + chain
    _applyPendingGarbageNow(); // applique le malus qui a été reçu pendant/avant
    spawnOrEnd();
  }

  void _dropCellIndividually(int x, int y) {
    if (grid[y][x].isEmpty) return;
    var cy = y;
    final cell = grid[cy][x];
    while (cy + 1 < rows && grid[cy + 1][x].isEmpty) {
      cy++;
    }
    if (cy != y) {
      grid[cy][x] = cell;
      grid[y][x] = const Cell.empty();
    }
  }

  // ---------- inputs ----------
  void moveLeft() { _tryHorizontal(-1); }
  void moveRight() { _tryHorizontal(1); }

  void _tryHorizontal(int dx) {
    if (_endExploding || gameOver || current == null) return;
    final m = current!.moved(dx, 0);
    if (_canPlace(m)) {
      current = m;
      if (_touchingGround) _lockDelayLeftMs = Rules.lockDelayMs; // reset lock delay
    }
  }

  void rotateCW() { _tryRotate(clockwise: true); }
  void rotateCCW() { _tryRotate(clockwise: false); }

  void _tryRotate({required bool clockwise}) {
    if (_endExploding || gameOver || current == null) return;
    final r = clockwise ? current!.rotatedCW() : current!.rotatedCCW();
    if (_canPlace(r)) {
      current = r;
      if (_touchingGround) _lockDelayLeftMs = Rules.lockDelayMs;
      return;
    }
    if (_canPlace(r.moved(-1, 0))) { current = r.moved(-1, 0); if (_touchingGround) _lockDelayLeftMs = Rules.lockDelayMs; return; }
    if (_canPlace(r.moved(1, 0)))  { current = r.moved(1, 0);  if (_touchingGround) _lockDelayLeftMs = Rules.lockDelayMs; return; }
  }

  void softDropToFloor() {
    if (_endExploding || gameOver || current == null) return;
    while (true) {
      final m = current!.moved(0, 1);
      if (_canPlace(m)) current = m; else break;
    }
    _lockNow();
  }

  // ---------- résolution ----------
  void _resolveAll() {
    chain = 0;
    while (true) {
      final toClear = _findExplosions();
      if (toClear.isEmpty) break;
      chain++;

      // ✅ Squash/flash uniquement quand ça détruit
      squashAtMs = DateTime.now().millisecondsSinceEpoch;

      score += toClear.length * Rules.pointsPerBlock * chain;

      final now = DateTime.now().millisecondsSinceEpoch;
      for (final (x,y) in toClear) {
        _flashCells.add(((x,y), now));
        grid[y][x] = const Cell.empty();
      }
      _applyGravity();
    }
  }

  void _applyGravity() {
    for (int x = 0; x < cols; x++) {
      int write = rows - 1;
      for (int y = rows - 1; y >= 0; y--) {
        if (!grid[y][x].isEmpty) {
          if (write != y) {
            grid[write][x] = grid[y][x];
            grid[y][x] = const Cell.empty();
          }
          write--;
        }
      }
    }
  }

  Set<(int x, int y)> _findExplosions() {
    final visited = List.generate(rows, (_) => List.generate(cols, (_) => false));
    final toClear = <(int, int)>{};
    const dirs = <(int,int)>[(1,0),(-1,0),(0,1),(0,-1)];

    for (int y=0;y<rows;y++) {
      for (int x=0;x<cols;x++) {
        final c = grid[y][x];
        if (c.isEmpty || visited[y][x]) continue;

        final color = c.color;
        int specials=0, normals=0;
        final comp = <(int,int)>[];

        final stack = <(int,int)>[(x,y)];
        visited[y][x]=true;

        while (stack.isNotEmpty) {
          final (cx,cy)=stack.removeLast();
          final cc = grid[cy][cx];
          comp.add((cx,cy));
          if (cc.isSpecial) specials++; else normals++;

          for (final (dx,dy) in dirs) {
            final nx=cx+dx, ny=cy+dy;
            if (nx<0||nx>=cols||ny<0||ny>=rows||visited[ny][nx]) continue;
            final n = grid[ny][nx];
            if (!n.isEmpty && n.color==color) {
              visited[ny][nx]=true;
              stack.add((nx,ny));
            }
          }
        }

        // Règle: au moins 1 spécial + au moins 3 normaux de la même couleur
        if (specials>=1 && normals>=3) {
          toClear.addAll(comp);
        }
      }
    }
    return toClear;
  }

  // ----- Garbage (VS) -----

  /// Appelé par le réseau : on **empile** les lignes à appliquer.
  void queueGarbage(int n) {
    if (n <= 0) return;
    _pendingGarbage += n;
  }

  /// Applique toutes les lignes en attente **une fois** après les résolutions.
  void _applyPendingGarbageNow() {
    if (_pendingGarbage <= 0) return;
    final n = _pendingGarbage;
    _pendingGarbage = 0;
    for (int i = 0; i < n; i++) {
      _insertGarbageLineWithHole();
    }
  }

  void _insertGarbageLineWithHole() {
    // Si déjà plein en haut, on peut tomber K.O.
    final topHasBlocks = grid[0].any((c) => !c.isEmpty);
    // Pousse toute la pile vers le haut
    for (int y = 0; y < rows - 1; y++) {
      for (int x = 0; x < cols; x++) {
        grid[y][x] = grid[y + 1][x];
      }
    }
    // Construit une ligne de malus avec un trou aléatoire
    final holeX = rng.nextInt(cols);
    for (int x = 0; x < cols; x++) {
      if (x == holeX) {
        grid[rows - 1][x] = const Cell.empty();
      } else {
        final col = 1 + rng.nextInt(colorCount);
        grid[rows - 1][x] = Cell.normal(col); // malus = blocs normaux, jamais spéciaux
      }
    }
    if (topHasBlocks) {
      // pousser en haut alors que le haut est occupé -> K.O.
      gameOver = true;
    }
  }

  // ----- Explosion finale -----

  /// Déclenche l’explosion visuelle de **toutes** les cases, puis vidage après délai.
  /// Appelle ça quand tu gagnes (réception "opponent_game_over") ou perds (quand tu te mets KO).
  void explodeAll() {
    if (_endExploding) return;
    _endExploding = true;
    _endExplodeStartMs = DateTime.now().millisecondsSinceEpoch;

    // Empêche tout nouveau mouvement
    current = null;

    // Marque tout en "flashant" pour l’effet (BoardPainter lit isFlashing).
    final now = DateTime.now().millisecondsSinceEpoch;
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        if (!grid[y][x].isEmpty) {
          _flashCells.add(((x,y), now));
        }
      }
    }
  }

  // ----- API painter / feedback -----
  double squashScaleY() {
    if (squashAtMs == null) return 1.0;
    final dt = DateTime.now().millisecondsSinceEpoch - squashAtMs!;
    if (dt < 0 || dt > Rules.squashMs) return 1.0;
    final t = dt / Rules.squashMs;
    return 0.9 + 0.1 * t;
  }

  bool isFlashing(int x, int y) {
    // Si explosion finale, on "flash" toute case non vide en continu pendant la séquence
    if (_endExploding && !grid[y][x].isEmpty) return true;

    final now = DateTime.now().millisecondsSinceEpoch;
    _flashCells.removeWhere((e) => now - e.$2 > Rules.flashMs);
    return _flashCells.any((e) => e.$1.$1 == x && e.$1.$2 == y);
  }

  bool get isInLockDelay => _touchingGround && _lockDelayLeftMs > 0;
}
