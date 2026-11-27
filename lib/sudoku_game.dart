import 'dart:math';

enum SudokuDifficulty { easy, medium, hard, expert }

typedef SudokuBoard = List<List<int>>;

SudokuBoard copyBoard(SudokuBoard board) => [
  for (final row in board) List<int>.of(row),
];

final _units = <List<int>>[
  for (var r = 0; r < 9; r++) [for (var c = 0; c < 9; c++) r * 9 + c],
  for (var c = 0; c < 9; c++) [for (var r = 0; r < 9; r++) r * 9 + c],
  for (var b = 0; b < 9; b++)
    [for (var r = 0; r < 3; r++)
      for (var c = 0; c < 3; c++) (b ~/ 3 * 3 + r) * 9 + b % 3 * 3 + c],
];

final _peers = List.generate(81, (i) => <int>{
  for (final unit in _units.where((u) => u.contains(i))) ...unit,
}..remove(i));

bool sudokuRelated(int a, int b) => _peers[a].contains(b);

bool sudokuConflict(SudokuBoard board, int i) {
  final n = board[i ~/ 9][i % 9];
  return n != 0 && _peers[i].any((p) => board[p ~/ 9][p % 9] == n);
}

Set<int> sudokuCandidates(SudokuBoard board, int i) =>
    {1, 2, 3, 4, 5, 6, 7, 8, 9}
      ..removeAll(_peers[i].map((p) => board[p ~/ 9][p % 9]));

bool sudokuValid(SudokuBoard board) {
  for (final unit in _units) {
    final values = unit.map((i) => board[i ~/ 9][i % 9]).where((n) => n != 0);
    if (values.any((n) => n < 1 || n > 9) ||
        values.toSet().length != values.length) return false;
  }
  return true;
}

// Stops at two solutions for uniqueness checks; an optional RNG fills new grids.
int _search(SudokuBoard board, int limit, {Random? random, bool keepSolution = false}) {
  var cell = -1;
  var options = <int>[];
  for (var i = 0; i < 81; i++) {
    if (board[i ~/ 9][i % 9] != 0) continue;
    final candidates = sudokuCandidates(board, i).toList();
    if (candidates.isEmpty) return 0;
    if (cell == -1 || candidates.length < options.length) {
      cell = i;
      options = candidates;
      if (options.length == 1) break;
    }
  }
  if (cell == -1) return 1;
  if (random != null) options.shuffle(random);
  var count = 0;
  for (final n in options) {
    board[cell ~/ 9][cell % 9] = n;
    count += _search(board, limit - count, random: random, keepSolution: keepSolution);
    if (keepSolution && count > 0) return count;
    if (count >= limit) break;
  }
  board[cell ~/ 9][cell % 9] = 0;
  return count;
}

bool solveSudoku(SudokuBoard board) {
  return sudokuValid(board) && _search(board, 1, keepSolution: true) == 1;
}

// Rates the hardest technique needed, always exhausting simpler steps first.
int _rate(SudokuBoard puzzle) {
  final board = copyBoard(puzzle);
  final candidates = List.generate(81, (i) => board[i ~/ 9][i % 9] == 0
      ? sudokuCandidates(board, i) : <int>{});
  var grade = 0;
  void place(int i, int n) {
    board[i ~/ 9][i % 9] = n;
    candidates[i].clear();
    for (final peer in _peers[i]) { candidates[peer].remove(n); }
  }
  while (board.any((row) => row.contains(0))) {
    final single = candidates.indexWhere((s) => s.length == 1);
    if (single >= 0) {
      place(single, candidates[single].first);
      continue;
    }
    var progress = false;
    for (final unit in _units) {
      for (var n = 1; n <= 9; n++) {
        final cells = unit.where((i) => candidates[i].contains(n)).toList();
        if (cells.length == 1) {
          place(cells.first, n);
          grade = max(grade, 1);
          progress = true;
          break;
        }
      }
      if (progress) break;
    }
    if (progress) continue;
    // Locked candidates across intersecting units, then naked pairs.
    for (final unit in _units) {
      for (var n = 1; n <= 9; n++) {
        final cells = unit.where((i) => candidates[i].contains(n)).toList();
        if (cells.length < 2) continue;
        for (final other in _units) {
          if (identical(unit, other) || !cells.every(other.contains)) continue;
          for (final i in other.where((i) => !unit.contains(i))) {
            if (candidates[i].remove(n)) progress = true;
          }
        }
      }
      for (final a in unit.where((i) => candidates[i].length == 2)) {
        final pair = unit.where((i) => candidates[i].length == 2 &&
            candidates[i].containsAll(candidates[a])).toList();
        if (pair.length != 2) continue;
        for (final i in unit.where((i) => !pair.contains(i))) {
          final before = candidates[i].length;
          candidates[i].removeAll(candidates[a]);
          if (before != candidates[i].length) progress = true;
        }
      }
      if (progress) break;
    }
    if (!progress) return 3;
    grade = 2;
  }
  return grade;
}

class SudokuPuzzle {
  const SudokuPuzzle(this.clues, this.solution);
  final SudokuBoard clues, solution;
}

SudokuPuzzle generateSudoku(SudokuDifficulty difficulty) {
  final random = Random();
  while (true) {
    final solution = List.generate(9, (_) => List.filled(9, 0));
    _search(solution, 1, random: random, keepSolution: true);
    final puzzle = copyBoard(solution);
    final order = List.generate(81, (i) => i)..shuffle(random);
    var empty = 0;
    for (final i in order) {
      final value = puzzle[i ~/ 9][i % 9];
      puzzle[i ~/ 9][i % 9] = 0;
      if (_search(copyBoard(puzzle), 2) != 1) {
        puzzle[i ~/ 9][i % 9] = value;
        continue;
      }
      final rating = _rate(puzzle);
      if (rating > difficulty.index) {
        puzzle[i ~/ 9][i % 9] = value;
        continue;
      }
      empty++;
      if (empty >= 36 && rating == difficulty.index) {
        return SudokuPuzzle(puzzle, solution);
      }
    }
  }
}
