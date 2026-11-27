import 'dart:math';

enum PrismSpecial { row, column, wrapped, bomb }

class PrismLevel {
  const PrismLevel(this.target, this.moves, this.colors);
  final int target, moves, colors;
}

const prismLevels = [
  PrismLevel(1200, 24, 5), PrismLevel(1500, 24, 5),
  PrismLevel(1800, 24, 5), PrismLevel(2100, 23, 5),
  PrismLevel(2400, 23, 5), PrismLevel(2600, 25, 6),
  PrismLevel(2800, 25, 6), PrismLevel(3000, 25, 6),
  PrismLevel(3200, 24, 6), PrismLevel(3400, 24, 6),
  PrismLevel(3600, 24, 6), PrismLevel(3800, 23, 6),
  PrismLevel(4000, 23, 6), PrismLevel(4200, 23, 6),
  PrismLevel(4400, 22, 6), PrismLevel(4600, 22, 6),
  PrismLevel(4800, 22, 6), PrismLevel(5000, 21, 6),
  PrismLevel(5200, 21, 6), PrismLevel(5500, 21, 6),
];

class PrismPiece {
  const PrismPiece(this.id, this.cell, this.color, this.special);
  final int id, cell, color;
  final PrismSpecial? special;
}

class PrismClear {
  const PrismClear(this.cells, this.created, this.points);
  final Set<int> cells;
  final Map<int, PrismSpecial> created;
  final int points;
}

class PrismGame {
  PrismGame({Random? random}) : _random = random ?? Random() { load(0); }

  static int unlocked = 0;
  static const size = 8;
  final Random _random;
  final board = List.generate(size, (_) => List.filled(size, -1));
  final _ids = List.generate(size, (_) => List.filled(size, 0));
  final specials = <int, PrismSpecial>{};
  int level = 0, score = 0, moves = 0, _nextId = 0;
  PrismLevel get settings => prismLevels[level];
  bool get won => score >= settings.target;
  bool get lost => moves == 0 && !won;
  int colorAt(int cell) => board[cell ~/ size][cell % size];
  void _set(int cell, int color) => board[cell ~/ size][cell % size] = color;

  void load(int index) {
    level = index.clamp(0, prismLevels.length - 1).toInt();
    score = 0;
    moves = settings.moves;
    _freshBoard();
  }

  void _freshBoard() {
    specials.clear();
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final choices = List.generate(settings.colors, (i) => i);
        if (c >= 2 && board[r][c - 1] == board[r][c - 2]) {
          choices.remove(board[r][c - 1]);
        }
        if (r >= 2 && board[r - 1][c] == board[r - 2][c]) {
          choices.remove(board[r - 1][c]);
        }
        board[r][c] = choices[_random.nextInt(choices.length)];
        _ids[r][c] = _nextId++;
      }
    }
    // A guaranteed legal swap without introducing an initial match.
    board[0][0] = 0; board[0][1] = 1; board[0][2] = 0;
    board[1][1] = 0;
    for (final cell in [3, 8, 10, 16, 17, 18, 25]) {
      _set(cell, 2 + _random.nextInt(settings.colors - 2));
    }
    // The fixed opening can touch other runs; repair outside its four cells.
    for (var pass = 0; pass < 64; pass++) {
      final matches = runs();
      if (matches.isEmpty && hasMove) return;
      for (final run in matches) {
        final cell = run.lastWhere((p) => !{0, 1, 2, 9}.contains(p));
        final old = colorAt(cell);
        _set(cell, (old + 1 + _random.nextInt(settings.colors - 1)) % settings.colors);
      }
    }
    // Deterministic fallback: a match-free pattern with the same legal opening.
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        board[r][c] = (r * 2 + c) % settings.colors;
      }
    }
    board[0][0] = 0; board[0][1] = 1; board[0][2] = 0;
    board[1][1] = 0;
  }

  bool adjacent(int a, int b) =>
      a >= 0 && a < 64 && b >= 0 && b < 64 &&
      (a ~/ size - b ~/ size).abs() + (a % size - b % size).abs() == 1;

  void swap(int a, int b) {
    final color = colorAt(a), id = _ids[a ~/ size][a % size];
    _set(a, colorAt(b)); _set(b, color);
    _ids[a ~/ size][a % size] = _ids[b ~/ size][b % size];
    _ids[b ~/ size][b % size] = id;
    final sa = specials.remove(a), sb = specials.remove(b);
    if (sa != null) specials[b] = sa;
    if (sb != null) specials[a] = sb;
  }

  bool legal(int a, int b) {
    if (!adjacent(a, b)) return false;
    if (specials[a] == PrismSpecial.bomb || specials[b] == PrismSpecial.bomb) return true;
    swap(a, b);
    final valid = runs().any((run) => run.contains(a) || run.contains(b));
    swap(a, b);
    return valid;
  }

  (int, int)? get hint {
    for (var cell = 0; cell < 64; cell++) {
      for (final other in [cell + 1, cell + size]) {
        if (legal(cell, other)) return (cell, other);
      }
    }
    return null;
  }

  bool get hasMove => hint != null;

  List<Set<int>> runs() {
    final result = <Set<int>>[];
    for (var axis = 0; axis < 2; axis++) {
      for (var line = 0; line < size; line++) {
        var start = 0;
        int cell(int at) => axis == 0 ? line * size + at : at * size + line;
        while (start < size) {
          final color = colorAt(cell(start));
          var end = start + 1;
          while (end < size && color >= 0 && colorAt(cell(end)) == color) { end++; }
          if (color >= 0 && end - start >= 3) {
            result.add({for (var i = start; i < end; i++) cell(i)});
          }
          start = end;
        }
      }
    }
    return result;
  }

  PrismClear plan({int? first, int? second, bool bombSwap = false, int cascade = 1}) {
    final cells = <int>{};
    final created = <int, PrismSpecial>{};
    var bonus = 0;
    if (bombSwap && first != null && second != null) {
      final both = specials[first] == PrismSpecial.bomb && specials[second] == PrismSpecial.bomb;
      final bomb = specials[first] == PrismSpecial.bomb ? first : second;
      final other = bomb == first ? second : first;
      final color = colorAt(other);
      cells.addAll({first, second});
      for (var p = 0; p < 64; p++) {
        if (both || colorAt(p) == color) cells.add(p);
      }
    } else {
      final matches = runs();
      final pending = List<Set<int>>.of(matches);
      while (pending.isNotEmpty) {
        final groupRuns = [pending.removeLast()];
        final group = {...groupRuns.first};
        var expanded = true;
        while (expanded) {
          expanded = false;
          for (var i = pending.length - 1; i >= 0; i--) {
            if (pending[i].any(group.contains)) {
              final run = pending.removeAt(i);
              groupRuns.add(run); group.addAll(run); expanded = true;
            }
          }
        }
        cells.addAll(group);
        final longest = groupRuns.reduce((a, b) => a.length >= b.length ? a : b);
        PrismSpecial? special;
        if (longest.length >= 5) {
          special = PrismSpecial.bomb;
        } else if (groupRuns.length > 1) {
          special = PrismSpecial.wrapped;
        } else if (longest.length == 4) {
          special = longest.first ~/ size == longest.last ~/ size
              ? PrismSpecial.row : PrismSpecial.column;
        }
        if (special != null) {
          final candidates = group.where((p) => !specials.containsKey(p)).toList()..sort();
          if (candidates.isNotEmpty) {
            final crossing = group.where((p) => groupRuns.where((r) => r.contains(p)).length > 1);
            final preferred = [second, first, ...crossing, ...candidates];
            final at = preferred.whereType<int>().firstWhere(candidates.contains);
            created[at] = special;
            cells.remove(at);
            bonus += special == PrismSpecial.bomb ? 200 : 100;
          }
        }
      }
    }

    final queue = cells.toList();
    final activated = <int>{};
    for (var i = 0; i < queue.length; i++) {
      final cell = queue[i], special = specials[cell];
      if (special == null || !activated.add(cell)) continue;
      bonus += 100;
      if (bombSwap && special == PrismSpecial.bomb && (cell == first || cell == second)) continue;
      final color = colorAt(cell);
      final targets = <int>{};
      for (var p = 0; p < 64; p++) {
        final dr = (p ~/ size - cell ~/ size).abs();
        final dc = (p % size - cell % size).abs();
        if ((special == PrismSpecial.row && dr == 0) ||
            (special == PrismSpecial.column && dc == 0) ||
            (special == PrismSpecial.wrapped && dr <= 1 && dc <= 1) ||
            (special == PrismSpecial.bomb && colorAt(p) == color)) {
          targets.add(p);
        }
      }
      for (final p in targets) {
        if (cells.add(p)) queue.add(p);
        created.remove(p);
      }
    }
    return PrismClear(cells, created, (cells.length * 40 + bonus) * cascade);
  }

  void clear(PrismClear match) {
    score += match.points;
    for (final p in match.cells) { _set(p, -1); specials.remove(p); }
    specials.addAll(match.created);
  }

  void refill() {
    for (var c = 0; c < size; c++) {
      var dest = size - 1;
      for (var r = size - 1; r >= 0; r--) {
        if (board[r][c] < 0) continue;
        if (r != dest) {
          board[dest][c] = board[r][c];
          _ids[dest][c] = _ids[r][c];
          board[r][c] = -1;
          final special = specials.remove(r * size + c);
          if (special != null) specials[dest * size + c] = special;
        }
        dest--;
      }
      while (dest >= 0) {
        board[dest][c] = _random.nextInt(settings.colors);
        _ids[dest][c] = _nextId++;
        dest--;
      }
    }
  }

  void reshuffle() {
    final pieces = snapshot()..shuffle(_random);
    for (var attempt = 0; attempt < 120; attempt++) {
      pieces.shuffle(_random);
      specials.clear();
      for (var p = 0; p < 64; p++) {
        _set(p, pieces[p].color);
        _ids[p ~/ size][p % size] = pieces[p].id;
        if (pieces[p].special != null) specials[p] = pieces[p].special!;
      }
      if (runs().isEmpty && hasMove) return;
    }
    _freshBoard();
  }

  void finishMove() {
    if (won && level < prismLevels.length - 1) {
      unlocked = max(unlocked, level + 1);
    }
  }

  List<PrismPiece> snapshot() => [
    for (var p = 0; p < 64; p++)
      if (colorAt(p) >= 0) PrismPiece(_ids[p ~/ size][p % size], p, colorAt(p), specials[p]),
  ];
}
