import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamebox/checkers_game.dart';
import 'package:gamebox/checkers_page.dart';

void main() {
  CheckersGame position(Map<int, int> pieces) {
    final g = CheckersGame()..board = List.filled(64, 0);
    pieces.forEach((i, p) => g.board[i] = p);
    return g;
  }

  test('Initial setup and alternating legal moves', () {
    final g = CheckersGame();
    expect(g.board.where((p) => p == 1).length, 12);
    expect(g.board.where((p) => p == -1).length, 12);
    g.tap(40);
    g.tap(33);
    expect(g.board[33], 1);
    expect(g.turn, -1);
  });
  test('Captures are mandatory and multi-jump locks the piece', () {
    final g = position({42: 1, 46: 1, 35: -1, 21: -1, 1: -1});
    expect(g.legal.keys, [42]);
    g.tap(42);
    g.tap(28);
    expect(g.board[35], 0);
    expect(g.forced, 28);
    g.tap(46);
    expect(g.selected, 28);
    g.tap(14);
    expect(g.board[21], 0);
    expect(g.turn, -1);
    expect(g.forced, isNull);
  });
  test('Crowning ends capture turn; kings can move backwards', () {
    final g = position({17: 1, 10: -1, 12: -1});
    g.tap(17);
    g.tap(3);
    expect(g.board[3], 2);
    expect(g.turn, -1);
    expect(g.forced, isNull);
    expect(g.moves(3).containsKey(21), true);
  });
  test('No pieces or no legal moves loses; reset restores board', () {
    final g = position({17: 1, 10: -1});
    g.tap(17);
    g.tap(3);
    expect(g.winner, 1);
    g.reset();
    expect(g.winner, isNull);
    expect(g.turn, 1);
    expect(g.board.where((p) => p != 0).length, 24);
    final blocked = position({42: 1, 56: -1});
    blocked.tap(42);
    blocked.tap(33);
    expect(blocked.winner, 1);
  });
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(568, 320),
  ]) {
    testWidgets('Checkers plays without scrolling at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(const MaterialApp(home: CheckersPage()));
      await tester.tap(find.byKey(const ValueKey('checker-40')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('checker-33')));
      await tester.pump();
      expect(find.text('Teal’s turn'), findsOneWidget);
      expect(find.text('New game').hitTestable(), findsOneWidget);
      await tester.tap(find.text('New game'));
      await tester.pump();
      expect(find.text('Red’s turn'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
