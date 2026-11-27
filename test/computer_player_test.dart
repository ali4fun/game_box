import 'package:flutter_test/flutter_test.dart';
import 'package:gamebox/computer_player.dart';

void main() {
  test('System takes a win, blocks a loss, and preserves the input', () {
    final board = ['O', 'O', '', 'X', 'X', '', 'X', '', ''];
    final original = List<String>.of(board);
    expect(chooseComputerMove(board), 2);
    expect(board, original);
    expect(chooseComputerMove(['X', 'X', '', '', 'O', '', '', '', '']), 2);
    expect(
      chooseComputerMove(['X', 'X', 'X', '', 'O', '', 'O', '', '']),
      isNull,
    );
  });

  test('System never loses against any sequence of human moves', () {
    void explore(List<String> board) {
      for (final line in winningLines) {
        final mark = board[line.first];
        if (mark.isNotEmpty && line.every((cell) => board[cell] == mark)) {
          expect(mark, 'O');
          return;
        }
      }
      for (var cell = 0; cell < 9; cell++) {
        if (board[cell].isNotEmpty) continue;
        final next = List<String>.of(board)..[cell] = 'X';
        for (final line in winningLines) {
          expect(line.every((index) => next[index] == 'X'), isFalse);
        }
        final move = chooseComputerMove(next);
        if (move != null) {
          expect(next[move], isEmpty);
          next[move] = 'O';
          explore(next);
        }
      }
    }

    explore(List<String>.filled(9, ''));
  });
}
