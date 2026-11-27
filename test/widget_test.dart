import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamebox/main.dart';

Future<void> play(WidgetTester tester, List<int> moves) async {
  for (final cell in moves) {
    await tester.tap(find.byKey(ValueKey('cell-$cell')));
    await tester.pumpAndSettle();
  }
}

String score(WidgetTester tester, String player) =>
    tester.widget<Text>(find.byKey(ValueKey('score-$player'))).data!;

void main() {
  testWidgets('System replies automatically and mode changes reset the game', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TicTacToePage()));
    await tester.tap(find.byKey(const ValueKey('game-mode')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<bool>, 'Play with system'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your turn • X'), findsOneWidget);
    await play(tester, [0]);
    expect(find.text('X'), findsOneWidget);
    expect(find.text('O'), findsOneWidget);
    expect(find.text('Your turn • X'), findsOneWidget);
    await tester.tap(find.text('Restart round'));
    await tester.pumpAndSettle();
    expect(find.text('O'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('game-mode')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<bool>, 'Two players'),
    );
    await tester.pumpAndSettle();
    await play(tester, [0]);
    expect(find.text('Player O’s turn'), findsOneWidget);
    expect(find.text('O'), findsNothing);
  });
  testWidgets('Turns alternate and occupied cells cannot be overwritten', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TicTacToePage()));
    expect(find.text('Player X’s turn'), findsOneWidget);
    await play(tester, [0, 0]);
    expect(find.text('Player O’s turn'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
    await play(tester, [1]);
    expect(find.text('Player X’s turn'), findsOneWidget);
  });

  for (final game in <String, List<int>>{
    'row': [0, 3, 1, 4, 2],
    'column': [0, 1, 3, 2, 6],
    'diagonal': [0, 1, 4, 2, 8],
    'other diagonal': [2, 0, 4, 1, 6],
  }.entries) {
    testWidgets('X wins by ${game.key} and the board locks', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: TicTacToePage()));
      await play(tester, game.value);
      expect(find.text('Player X wins!'), findsOneWidget);
      expect(score(tester, 'X'), '1');
      for (var cell = 0; cell < 9; cell++) {
        expect(
          tester
              .widget<FilledButton>(find.byKey(ValueKey('cell-$cell')))
              .onPressed,
          isNull,
        );
      }
    });
  }

  testWidgets('O wins, next round preserves scores, reset clears scores', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TicTacToePage()));
    await play(tester, [0, 3, 1, 4, 8, 5]);
    expect(find.text('Player O wins!'), findsOneWidget);
    expect(score(tester, 'O'), '1');
    await tester.ensureVisible(find.text('Next round'));
    await tester.tap(find.text('Next round'));
    await tester.pumpAndSettle();
    expect(find.text('Player X’s turn'), findsOneWidget);
    expect(find.text('X'), findsNothing);
    expect(find.text('O'), findsNothing);
    expect(score(tester, 'O'), '1');
    await tester.ensureVisible(find.text('Reset scores'));
    await tester.tap(find.text('Reset scores'));
    await tester.pumpAndSettle();
    expect(score(tester, 'O'), '0');
  });

  testWidgets('Full board without a winner is a draw', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TicTacToePage()));
    await play(tester, [0, 1, 2, 4, 3, 5, 7, 6, 8]);
    expect(find.text('It’s a draw!'), findsOneWidget);
    expect(score(tester, 'Draws'), '1');
    expect(score(tester, 'X'), '0');
    expect(score(tester, 'O'), '0');
  });

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(390, 844),
    const Size(568, 320),
    const Size(844, 390),
  ]) {
    testWidgets('All controls fit without scrolling at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(const MaterialApp(home: TicTacToePage()));
      expect(find.byType(SingleChildScrollView), findsNothing);
      for (var cell = 0; cell < 9; cell++) {
        final finder = find.byKey(ValueKey('cell-$cell'));
        final rect = tester.getRect(finder);
        expect(rect.top, greaterThanOrEqualTo(24));
        expect(rect.bottom, lessThanOrEqualTo(size.height - 20));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        expect(finder.hitTestable(), findsOneWidget);
      }
      expect(find.text('Restart round').hitTestable(), findsOneWidget);
      expect(find.text('Reset scores').hitTestable(), findsOneWidget);
      await play(tester, [0, 3, 1, 4, 2]);
      expect(find.text('Player X wins!'), findsOneWidget);
      expect(find.text('Next round').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Next round'));
      await tester.pumpAndSettle();
      expect(find.text('X'), findsNothing);
      expect(find.text('Player X’s turn'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('game-mode')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<bool>, 'Play with system'),
      );
      await tester.pumpAndSettle();
      await play(tester, [0]);
      expect(find.text('Your turn • X'), findsOneWidget);
      expect(find.text('Reset scores').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
