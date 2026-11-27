const winningLines = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6],
];

/// Chooses O's best move without changing the caller's board.
int? chooseComputerMove(List<String> position) {
  final board = List<String>.of(position);
  if (_winner(board) != null) return null;
  int? bestMove;
  var bestScore = -100;
  for (final cell in [4, 0, 2, 6, 8, 1, 3, 5, 7]) {
    if (board[cell].isNotEmpty) continue;
    board[cell] = 'O';
    final score = _search(board, false, 0);
    board[cell] = '';
    if (score > bestScore) {
      bestScore = score;
      bestMove = cell;
    }
  }
  return bestMove;
}

String? _winner(List<String> board) {
  for (final line in winningLines) {
    final mark = board[line.first];
    if (mark.isNotEmpty && line.every((cell) => board[cell] == mark)) {
      return mark;
    }
  }
  return null;
}

int _search(List<String> board, bool computerTurn, int depth) {
  final winner = _winner(board);
  if (winner == 'O') return 10 - depth;
  if (winner == 'X') return depth - 10;
  if (!board.contains('')) return 0;
  var best = computerTurn ? -100 : 100;
  for (var cell = 0; cell < 9; cell++) {
    if (board[cell].isNotEmpty) continue;
    board[cell] = computerTurn ? 'O' : 'X';
    final score = _search(board, !computerTurn, depth + 1);
    board[cell] = '';
    if (computerTurn ? score > best : score < best) best = score;
  }
  return best;
}
