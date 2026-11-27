import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'snake_game.dart';

class SnakePage extends StatefulWidget {
  const SnakePage({super.key});
  @override
  State<SnakePage> createState() => _SnakePageState();
}

class _SnakePageState extends State<SnakePage> with WidgetsBindingObserver {
  final game = SnakeGame();
  Timer? timer;
  Offset swipe = Offset.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void start() {
    timer?.cancel();
    setState(game.restart);
    timer = Timer.periodic(const Duration(milliseconds: 180), (_) {
      if (!mounted) return;
      setState(game.tick);
      if (game.status == SnakeStatus.lost || game.status == SnakeStatus.won) {
        timer?.cancel();
      }
    });
  }

  void pause() => setState(() {
    if (game.status == SnakeStatus.running) {
      game.status = SnakeStatus.paused;
    } else if (game.status == SnakeStatus.paused) {
      game.status = SnakeStatus.running;
    }
  });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        game.status == SnakeStatus.running) {
      setState(() => game.status = SnakeStatus.paused);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    _focusNode.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = game.status == SnakeStatus.running;
    final paused = game.status == SnakeStatus.paused;
    final board = Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: GestureDetector(
          key: const ValueKey('snake-board'),
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) => swipe = Offset.zero,
          onPanUpdate: (details) {
            if (!active) return;
            swipe += details.delta;
            if (swipe.distance < 12) return;
            game.turn(
              swipe.dx.abs() > swipe.dy.abs()
                  ? Point(swipe.dx > 0 ? 1 : -1, 0)
                  : Point(0, swipe.dy > 0 ? 1 : -1),
            );
            swipe = Offset.zero;
          },
          onPanEnd: (_) => swipe = Offset.zero,
          onPanCancel: () => swipe = Offset.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  label:
                      'Snake board. Score ${game.score}. Drag on the board to steer.',
                  child: CustomPaint(
                    painter: _SnakePainter(game.snake.toList(), game.food),
                  ),
                ),
                if (!active)
                  ColoredBox(
                    color: Colors.black54,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            switch (game.status) {
                              SnakeStatus.ready => 'Ready to eat?',
                              SnakeStatus.paused => 'Paused',
                              SnakeStatus.won => 'You filled the board!',
                              _ => 'Game over',
                            },
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: paused ? pause : start,
                            child: Text(
                              paused
                                  ? 'Resume'
                                  : game.status == SnakeStatus.ready
                                  ? 'Start game'
                                  : 'Play again',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    const controls = Text(
      'Drag on the board to steer',
      textAlign: TextAlign.center,
      style: TextStyle(color: Colors.white60, fontSize: 12),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Snake'),
        actions: [
          IconButton(
            onPressed: active || paused ? pause : null,
            tooltip: paused ? 'Resume' : 'Pause',
            icon: Icon(paused ? Icons.play_arrow : Icons.pause),
          ),
        ],
      ),
      body: KeyboardListener(
        autofocus: true,
        focusNode: _focusNode,
        onKeyEvent: (event) {
          if (event is! KeyDownEvent) return;
          final keys = {
            LogicalKeyboardKey.arrowUp: const Point(0, -1),
            LogicalKeyboardKey.arrowDown: const Point(0, 1),
            LogicalKeyboardKey.arrowLeft: const Point(-1, 0),
            LogicalKeyboardKey.arrowRight: const Point(1, 0),
          };
          if (keys.containsKey(event.logicalKey)) {
            game.turn(keys[event.logicalKey]!);
          }
          if (event.logicalKey == LogicalKeyboardKey.space) pause();
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scores = FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(
                        'Score  ${game.score}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Best  ${game.best}',
                        style: const TextStyle(
                          color: Color(0xFF58DDD0),
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                );
                if (constraints.maxWidth > constraints.maxHeight) {
                  return Row(
                    children: [
                      Expanded(child: board),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            scores,
                            const SizedBox(height: 12),
                            controls,
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    scores,
                    const SizedBox(height: 12),
                    Expanded(child: board),
                    const SizedBox(height: 12),
                    controls,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  final _focusNode = FocusNode();
}

class _SnakePainter extends CustomPainter {
  _SnakePainter(this.snake, this.food);
  final List<Point<int>> snake;
  final Point<int> food;
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / SnakeGame.size;
    canvas.drawColor(const Color(0xFF202538), BlendMode.src);
    final paint = Paint();
    for (var y = 0; y < SnakeGame.size; y++) {
      for (var x = 0; x < SnakeGame.size; x++) {
        if ((x + y).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            paint..color = Colors.white.withValues(alpha: 0.025),
          );
        }
      }
    }
    canvas.drawCircle(
      Offset((food.x + .5) * cell, (food.y + .5) * cell),
      cell * .35,
      paint..color = const Color(0xFFFF829E),
    );
    if (snake.isEmpty) return;
    final points = snake
        .map((part) => Offset((part.x + .5) * cell, (part.y + .5) * cell))
        .toList();
    final body = Path()..moveTo(points.first.dx, points.first.dy);
    // Round each bend through the midpoints of neighboring cells.
    for (var i = 1; i < points.length - 1; i++) {
      final midpoint = (points[i] + points[i + 1]) / 2;
      body.quadraticBezierTo(
        points[i].dx,
        points[i].dy,
        midpoint.dx,
        midpoint.dy,
      );
    }
    if (points.length > 1) body.lineTo(points.last.dx, points.last.dy);
    final bodyPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = cell * .7
      ..color = const Color(0xFF269F83);
    canvas.drawPath(
      body.shift(Offset(0, cell * .08)),
      bodyPaint..color = Colors.black26,
    );
    canvas.drawPath(body, bodyPaint..color = const Color(0xFF269F83));
    canvas.drawPath(
      body,
      bodyPaint
        ..strokeWidth = cell * .42
        ..color = const Color(0xFF58DDD0),
    );
    // A slender tip extends toward the vacated cell behind the tail.
    if (points.length > 1) {
      final tail = points.last;
      final tangent = tail - points[points.length - 2];
      final forward = tangent / tangent.distance;
      final normal = Offset(-forward.dy, forward.dx);
      final tip = tail + forward * cell * .43;
      final tailPath = Path()
        ..moveTo(
          (tail + normal * cell * .32).dx,
          (tail + normal * cell * .32).dy,
        )
        ..quadraticBezierTo(tip.dx, tip.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(
          tail.dx,
          tail.dy,
          (tail - normal * cell * .32).dx,
          (tail - normal * cell * .32).dy,
        )
        ..close();
      canvas.drawPath(tailPath, Paint()..color = const Color(0xFF38BDA1));
    }
    // Draw the head and face in the direction of travel.
    final heading = points.length > 1
        ? points.first - points[1]
        : const Offset(1, 0);
    canvas.save();
    canvas.translate(points.first.dx, points.first.dy);
    canvas.rotate(atan2(heading.dy, heading.dx));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cell * .04, 0),
        width: cell * .94,
        height: cell * .84,
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFACF5C7), Color(0xFF50CEAA)],
        ).createShader(Rect.fromLTWH(-cell * .5, -cell * .5, cell, cell)),
    );
    for (final side in [-1, 1]) {
      final eye = Offset(cell * .19, side * cell * .24);
      canvas.drawCircle(
        eye,
        cell * .145,
        Paint()..color = const Color(0xFFFFFBE6),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: eye + Offset(cell * .035, 0),
          width: cell * .075,
          height: cell * .19,
        ),
        Paint()..color = const Color(0xFF12382F),
      );
      canvas.drawCircle(
        eye + Offset(cell * .025, -cell * .035),
        cell * .025,
        Paint()..color = Colors.white,
      );
    }
    canvas.drawCircle(
      Offset(cell * .36, -cell * .09),
      cell * .025,
      Paint()..color = const Color(0xFF26886C),
    );
    canvas.drawCircle(
      Offset(cell * .36, cell * .09),
      cell * .025,
      Paint()..color = const Color(0xFF26886C),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SnakePainter oldDelegate) => true;
}
