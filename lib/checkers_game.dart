// Local English/American checkers: positive pieces are red; 2 means king.
class CheckersGame {
  List<int> board = List.filled(64, 0);
  int turn = 1;
  int? selected, forced, winner;
  CheckersGame() {
    reset();
  }
  void reset() {
    board = List.generate(
      64,
      (i) => (i ~/ 8 + i % 8).isOdd
          ? (i < 24
                ? -1
                : i >= 40
                ? 1
                : 0)
          : 0,
    );
    turn = 1;
    selected = forced = winner = null;
  }

  Map<int, int?> moves(int from, {bool jumpsOnly = false}) {
    final piece = board[from];
    final result = <int, int?>{};
    if (piece == 0) return result;
    for (final dy in piece.abs() == 2 ? [-1, 1] : [-piece.sign]) {
      for (final dx in [-1, 1]) {
        final x = from % 8 + dx, y = from ~/ 8 + dy;
        if (x < 0 || x > 7 || y < 0 || y > 7) continue;
        final near = y * 8 + x;
        if (board[near] == 0 && !jumpsOnly) result[near] = null;
        final xx = x + dx, yy = y + dy;
        if (board[near] * piece < 0 &&
            xx >= 0 &&
            xx < 8 &&
            yy >= 0 &&
            yy < 8 &&
            board[yy * 8 + xx] == 0) {
          result[yy * 8 + xx] = near;
        }
      }
    }
    return result;
  }

  Map<int, Map<int, int?>> get legal {
    final all = <int, Map<int, int?>>{};
    for (var i = 0; i < 64; i++) {
      if (board[i] * turn > 0 && (forced == null || forced == i)) {
        final options = moves(i, jumpsOnly: forced != null);
        if (options.isNotEmpty) all[i] = options;
      }
    }
    final mustJump = all.values.any((m) => m.values.any((v) => v != null));
    if (mustJump) {
      for (final m in all.values) {
        m.removeWhere((key, value) => value == null);
      }
      all.removeWhere((key, value) => value.isEmpty);
    }
    return all;
  }

  void tap(int cell) {
    if (winner != null) return;
    final options = legal;
    if (selected != null && (options[selected]?.containsKey(cell) ?? false)) {
      final from = selected!;
      final captured = options[from]![cell];
      final piece = board[from];
      board[cell] = piece;
      board[from] = 0;
      if (captured != null) board[captured] = 0;
      final crowned = piece.abs() == 1 && (cell ~/ 8 == (turn == 1 ? 0 : 7));
      if (crowned) board[cell] = turn * 2;
      if (captured != null &&
          !crowned &&
          moves(cell, jumpsOnly: true).isNotEmpty) {
        selected = forced = cell;
        return;
      }
      turn = -turn;
      selected = forced = null;
      if (legal.isEmpty) winner = -turn;
    } else if (options.containsKey(cell)) {
      selected = cell;
    } else if (forced == null) {
      selected = null;
    }
  }
}
