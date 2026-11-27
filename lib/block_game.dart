import 'dart:math';

const _patterns = <List<(int, int)>>[
  [(0, 0)],
  [(0, 0), (1, 0)],
  [(0, 0), (1, 0), (2, 0)],
  [(0, 0), (1, 0), (2, 0), (3, 0)],
  [(0, 0), (1, 0), (2, 0), (3, 0), (4, 0)],
  [(0, 0), (1, 0), (0, 1), (1, 1)],
  [(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, 2), (1, 2), (2, 2)],
  [(0, 0), (0, 1), (1, 1)],
  [(0, 0), (0, 1), (0, 2), (1, 2)],
  [(0, 0), (1, 0), (2, 0), (1, 1)],
  [(0, 0), (1, 0), (1, 1), (2, 1)],
  [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)],
  [(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1)],
];

// Orientations are separate tray shapes; pieces never rotate during play.
final _shapes = <List<Point<int>>>[
  for (final pattern in _patterns)
    for (var turn = 0; turn < (pattern.length == 1 ? 1 : 4); turn++)
      _orient(pattern, turn),
];

List<Point<int>> _orient(List<(int, int)> pattern, int turn) {
  final points = pattern.map((p) => switch (turn) {
    1 => Point(-p.$2, p.$1),
    2 => Point(-p.$1, -p.$2),
    3 => Point(p.$2, -p.$1),
    _ => Point(p.$1, p.$2),
  }).toList();
  final left = points.map((p) => p.x).reduce(min);
  final top = points.map((p) => p.y).reduce(min);
  return [for (final p in points) Point(p.x - left, p.y - top)];
}

class BlockPiece {
  BlockPiece(this.cells, this.color);
  final List<Point<int>> cells;
  final int color;
  int get width => cells.map((p) => p.x).reduce(max) + 1;
  int get height => cells.map((p) => p.y).reduce(max) + 1;
}

class BlockGame {
  BlockGame() { reset(newGame: true); }
  static int highScore = 0;
  late int _seed;
  late Random _random;
  List<List<int>> board = [];
  List<BlockPiece?> pieces = [];
  int score = 0, combo = 0, lastGain = 0, lastLines = 0;
  bool over = false;

  void reset({bool newGame = false}) {
    if (newGame) _seed = Random().nextInt(1 << 31);
    _random = Random(_seed);
    board = List.generate(8, (_) => List.filled(8, 0));
    score = combo = lastGain = lastLines = 0;
    over = false;
    _deal();
  }

  void _deal() {
    // Small pieces are more common; large squares and rectangles remain rare.
    final pool = <List<Point<int>>>[
      for (final shape in _shapes)
        for (var n = 0; n < (shape.length <= 3 ? 5 : shape.length <= 5 ? 3 : 1); n++) shape,
    ];
    pieces = List.generate(3, (_) => BlockPiece(
      pool[_random.nextInt(pool.length)], 1 + _random.nextInt(6)));
  }

  bool canPlace(BlockPiece piece, int row, int column) => piece.cells.every((p) {
    final r = row + p.y, c = column + p.x;
    return r >= 0 && r < 8 && c >= 0 && c < 8 && board[r][c] == 0;
  });

  bool fitsAnywhere(BlockPiece piece) {
    for (var r = 0; r <= 8 - piece.height; r++) {
      for (var c = 0; c <= 8 - piece.width; c++) {
        if (canPlace(piece, r, c)) return true;
      }
    }
    return false;
  }

  int _clearLines() {
    final rows = [for (var r = 0; r < 8; r++)
      if (board[r].every((n) => n != 0)) r];
    final columns = [for (var c = 0; c < 8; c++)
      if (board.every((row) => row[c] != 0)) c];
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (rows.contains(r) || columns.contains(c)) board[r][c] = 0;
      }
    }
    return rows.length + columns.length;
  }

  void _addScore(int cells, int lines) {
    combo = lines > 0 ? combo + 1 : 0;
    lastLines = lines;
    lastGain = cells * 10 + lines * 100 + lines * (lines - 1) * 50 +
        max(0, combo - 1) * lines * 25;
    score += lastGain;
    highScore = max(highScore, score);
  }

  bool place(int slot, int row, int column) {
    if (over || slot < 0 || slot >= pieces.length) return false;
    final piece = pieces[slot];
    if (piece == null || !canPlace(piece, row, column)) return false;
    for (final p in piece.cells) { board[row + p.y][column + p.x] = piece.color; }
    _addScore(piece.cells.length, _clearLines());
    pieces[slot] = null;
    if (pieces.every((p) => p == null)) _deal();
    over = !pieces.whereType<BlockPiece>().any(fitsAnywhere);
    return true;
  }
}
