import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamebox/main.dart';
import 'package:gamebox/snake_game.dart';
import 'package:gamebox/snake_page.dart';

void main() {
  test('Eating grows snake, scores, and spawns food off the body', () {
    final game = SnakeGame(random: Random(1))..restart();
    for (var i = 0; i < 5; i++) {
      game.tick();
    }
    expect(game.score, 1);
    expect(game.snake.length, 4);
    expect(game.snake.contains(game.food), false);
    game.restart();
    expect(game.score, 0);
    expect(game.best, 1);
  });
  test('Wall collision, reverse protection, one turn per tick, and pause', () {
    final game = SnakeGame()..restart();
    game.turn(const Point(-1, 0));
    game.tick();
    expect(game.direction, const Point(1, 0));
    game.turn(const Point(0, -1));
    game.turn(const Point(-1, 0));
    game.tick();
    expect(game.direction, const Point(0, -1));
    game.status = SnakeStatus.paused;
    final head = game.snake.first;
    game.tick();
    expect(game.snake.first, head);
    game.status = SnakeStatus.running;
    for (var i = 0; i < 20; i++) {
      game.tick();
    }
    expect(game.status, SnakeStatus.lost);
  });
  test('Body collision ends round and departing tail is safe', () {
    final game = SnakeGame()..restart();
    game.snake = [
      const Point(2, 2),
      const Point(2, 3),
      const Point(3, 3),
      const Point(3, 2),
    ];
    game.tick();
    expect(game.status, SnakeStatus.running);
    game.snake = [
      const Point(2, 2),
      const Point(3, 2),
      const Point(3, 3),
      const Point(2, 3),
    ];
    game.tick();
    expect(game.status, SnakeStatus.lost);
  });
  testWidgets('Game menu opens Snake and returns', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Snake'));
    await tester.pumpAndSettle();
    expect(find.text('Start game'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Pick your next game'), findsOneWidget);
  });
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(568, 320),
  ]) {
    testWidgets('Snake fits $size and supports start and pause', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(const MaterialApp(home: SnakePage()));
      await tester.tap(find.text('Start game'));
      await tester.pump();
      expect(find.byTooltip('Down'), findsNothing);
      final board = find.byKey(const ValueKey('snake-board'));
      final gesture = await tester.startGesture(tester.getCenter(board));
      await gesture.moveBy(const Offset(0, 24));
      await gesture.moveBy(const Offset(0, 24));
      await tester.pump(const Duration(milliseconds: 180));
      List<Point<int>> body() =>
          (tester
                          .widget<CustomPaint>(
                            find.descendant(
                              of: board,
                              matching: find.byType(CustomPaint),
                            ),
                          )
                          .painter
                      as dynamic)
                  .snake
              as List<Point<int>>;
      expect(body().first, const Point(9, 11));
      // Turn again without lifting the finger.
      await gesture.moveBy(const Offset(-24, 0));
      await tester.pump(const Duration(milliseconds: 180));
      expect(body().first, const Point(8, 11));
      await gesture.up();
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(find.text('Paused'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
