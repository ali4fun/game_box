import 'dart:math';

enum SnakeStatus { ready, running, paused, lost, won }

class SnakeGame {
  SnakeGame({Random? random}) : _random = random ?? Random();
  static const size = 20;
  final Random _random;
  List<Point<int>> snake = [
    const Point(9, 10),
    const Point(8, 10),
    const Point(7, 10),
  ];
  Point<int> direction = const Point(1, 0);
  Point<int>? _pending;
  Point<int> food = const Point(14, 10);
  SnakeStatus status = SnakeStatus.ready;
  int score = 0;
  int best = 0;

  void restart() {
    snake = [const Point(9, 10), const Point(8, 10), const Point(7, 10)];
    direction = const Point(1, 0);
    _pending = null;
    food = const Point(14, 10);
    score = 0;
    status = SnakeStatus.running;
  }

  void turn(Point<int> next) {
    if (status != SnakeStatus.running || _pending != null) return;
    if (next.x.abs() + next.y.abs() != 1 ||
        next == direction ||
        next == Point(-direction.x, -direction.y)) {
      return;
    }
    _pending = next;
  }

  void tick() {
    if (status != SnakeStatus.running) return;
    direction = _pending ?? direction;
    _pending = null;
    final head = snake.first + direction;
    final eating = head == food;
    final body = eating ? snake : snake.take(snake.length - 1);
    if (head.x < 0 ||
        head.y < 0 ||
        head.x >= size ||
        head.y >= size ||
        body.contains(head)) {
      status = SnakeStatus.lost;
      return;
    }
    snake.insert(0, head);
    if (!eating) {
      snake.removeLast();
      return;
    }
    score++;
    best = max(best, score);
    final empty = [
      for (var y = 0; y < size; y++)
        for (var x = 0; x < size; x++)
          if (!snake.contains(Point(x, y))) Point(x, y),
    ];
    if (empty.isEmpty) {
      status = SnakeStatus.won;
    } else {
      food = empty[_random.nextInt(empty.length)];
    }
  }
}
