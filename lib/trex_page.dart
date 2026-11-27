import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

enum _Phase { ready, running, paused, over }

class _Obstacle {
  _Obstacle(this.x, this.height, this.bird);
  double x;
  final double height;
  final bool bird;

  Rect bounds(double time) => bird
      ? Rect.fromLTWH(x, _Runner.ground - height - 6 + sin(time * 14 + height - .5) * 1.5, 38, 30)
      : Rect.fromLTWH(x, _Runner.ground - height, 36, height);

  List<Rect> shapes(double time) {
    final box = bounds(time);
    if (bird) return [box.deflate(6)];
    return [
      Rect.fromLTWH(box.left + 5, box.top + 4, 26, box.height * .6),
      Rect.fromLTWH(box.left + 14, box.top + box.height * .5, 8, box.height * .5),
    ];
  }
}

class _Runner {
  static const ground = 240.0;
  static int highScore = 0;
  final random = Random();
  final obstacles = <_Obstacle>[];
  _Phase phase = _Phase.ready;
  double distance = 0, time = 0, jumpHeight = 0, velocity = 0;
  double spawnIn = 1.8;
  bool keyboardDuck = false, touchDuck = false;

  int get score => (distance / 10).floor();
  double get speed => min(460.0, 240 + distance / 220);
  bool get ducking => (keyboardDuck || touchDuck) && jumpHeight == 0;

  void start() {
    obstacles.clear();
    distance = time = jumpHeight = velocity = 0;
    spawnIn = 1.8;
    keyboardDuck = touchDuck = false;
    phase = _Phase.running;
  }

  void jump() {
    if (jumpHeight == 0 && !ducking) velocity = 540;
  }

  Rect get runnerBounds {
    final bounce = jumpHeight == 0 && !ducking
        ? (1 - cos(distance / 80 * pi * 4)) * .9 : 0.0;
    final height = ducking ? 28.0 : 54.0;
    return Rect.fromLTWH(58, ground - jumpHeight - height - bounce,
        ducking ? 66 : 56, height);
  }

  List<Rect> dinosaur() {
    final box = runnerBounds;
    return [
      Rect.fromLTWH(box.left + box.width * .25, box.top + box.height * .2,
          box.width * .6, box.height * .65),
      Rect.fromLTWH(box.left + box.width * .6, box.top + box.height * .08,
          box.width * .3, box.height * .4),
    ];
  }

  void update(double dt, double worldWidth) {
    // Small steps prevent tunneling and keep jumping consistent across frames.
    while (dt > 0 && phase == _Phase.running) {
      final step = min(dt, 1 / 120);
      dt -= step;
      time += step;
      distance += speed * step;
      jumpHeight += velocity * step - 750 * step * step;
      velocity -= 1500 * step;
      if (jumpHeight <= 0) {
        jumpHeight = velocity = 0;
      }
      for (final obstacle in obstacles) {
        obstacle.x -= speed * step;
      }
      obstacles.removeWhere((obstacle) => obstacle.x < -50);
      spawnIn -= step;
      if (spawnIn <= 0) {
        final bird = score >= 150 && random.nextDouble() < .3;
        obstacles.add(_Obstacle(worldWidth + 40,
            bird ? (random.nextBool() ? 58.0 : 88.0)
                : 34.0 + random.nextInt(3) * 9, bird));
        spawnIn = 1.25 + random.nextDouble() * .8;
      }
      final body = dinosaur();
      for (final obstacle in obstacles) {
        if (obstacle.shapes(time).any((part) => body.any(
            (rect) => rect.deflate(.8).overlaps(part.deflate(.8))))) {
          phase = _Phase.over;
          break;
        }
      }
      highScore = max(highScore, score);
    }
  }
}

class TrexPage extends StatefulWidget {
  const TrexPage({super.key});

  @override
  State<TrexPage> createState() => _TrexPageState();
}

class _TrexPageState extends State<TrexPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _game = _Runner();
  final _focus = FocusNode();
  late final Ticker _ticker;
  Duration? _previous;
  double _worldWidth = 600;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick);
  }

  void _tick(Duration elapsed) {
    final previous = _previous;
    _previous = elapsed;
    if (previous == null) return;
    setState(() => _game.update(
        min(.05, (elapsed - previous).inMicroseconds / 1000000), _worldWidth));
    if (_game.phase != _Phase.running) _ticker.stop();
  }

  void _action() {
    _focus.requestFocus();
    setState(() {
      if (_game.phase == _Phase.running) {
        _game.jump();
      } else {
        if (_game.phase == _Phase.paused) {
          _game.phase = _Phase.running;
        } else {
          _game.start();
        }
        _previous = null;
        _ticker.start();
      }
    });
  }

  void _pause() {
    _game.keyboardDuck = _game.touchDuck = false;
    if (_game.phase != _Phase.running) return;
    _ticker.stop();
    _previous = null;
    setState(() => _game.phase = _Phase.paused);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => _game.keyboardDuck = event is! KeyUpEvent);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.arrowUp) {
      if (event is KeyDownEvent) _action();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF5F5F0),
    appBar: AppBar(
      title: const Text('T-Rex Runner'),
      backgroundColor: const Color(0xFFF5F5F0),
      foregroundColor: const Color(0xFF252525),
    ),
    body: SafeArea(
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _key,
        onFocusChange: (focused) { if (!focused) _pause(); },
        child: LayoutBuilder(builder: (context, box) {
          final scale = min(1.5, min(box.maxWidth / 480, box.maxHeight / 320));
          if (scale <= 0) return const SizedBox.shrink();
          _worldWidth = box.maxWidth / scale;
          final top = (box.maxHeight - 320 * scale) / 2;
          return Semantics(
            label: 'T-Rex Runner. ${_game.phase.name}. '
                'Tap or press Space to start, jump, or restart. '
                'Hold Arrow Down or the Duck area to duck.',
            onTap: _action,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) {
                final point = Offset(details.localPosition.dx / scale,
                    (details.localPosition.dy - top) / scale);
                if (_game.phase == _Phase.running &&
                    _RunnerPainter.duckButton(_worldWidth).contains(point)) {
                  _focus.requestFocus();
                  setState(() => _game.touchDuck = true);
                } else {
                  _action();
                }
              },
              onTapUp: (_) => setState(() => _game.touchDuck = false),
              onTapCancel: () => setState(() => _game.touchDuck = false),
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size(box.maxWidth, box.maxHeight),
                  painter: _RunnerPainter(_game, scale, top, _worldWidth),
                ),
              ),
            ),
          );
        }),
      ),
    ),
  );
}

class _RunnerPainter extends CustomPainter {
  const _RunnerPainter(this.game, this.scale, this.top, this.width);
  final _Runner game;
  final double scale, top, width;

  static Rect duckButton(double width) => Rect.fromLTWH(width - 124, 266, 108, 44);

  @override
  void paint(Canvas canvas, Size size) {
    final night = (game.score ~/ 500).isOdd;
    final paper = night ? const Color(0xFF252525) : const Color(0xFFF5F5F0);
    final ink = night ? const Color(0xFFF5F5F0) : const Color(0xFF252525);
    final paint = Paint()..color = ink..isAntiAlias = false;
    canvas.drawColor(paper, BlendMode.src);
    canvas.save();
    canvas.translate(0, top);
    canvas.scale(scale);
    void block(Rect rect) => canvas.drawRect(rect, paint);
    void text(String value, Offset at, double fontSize, {bool centered = false}) {
      final label = TextPainter(
        text: TextSpan(text: value, style: TextStyle(
          color: ink, fontFamily: 'monospace', fontSize: fontSize,
          fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width - 24);
      label.paint(canvas, centered ? at - Offset(label.width / 2, 0) : at);
    }

    text('HI ${_Runner.highScore.toString().padLeft(5, '0')}   '
        '${game.score.toString().padLeft(5, '0')}', const Offset(18, 16), 18);
    _paintClouds(canvas, night);
    paint.color = ink;
    block(Rect.fromLTWH(0, _Runner.ground, width, 2));
    for (var i = 0; i < width / 38 + 2; i++) {
      final x = i * 38 - game.distance % 38;
      block(Rect.fromLTWH(x, 248.0 + (i % 2) * 5, 7, 2));
    }
    _paintDragon(canvas);
    for (final obstacle in game.obstacles) {
      if (obstacle.bird) {
        _paintBird(canvas, obstacle);
      } else {
        paintRunnerEmoji(canvas, '🌳', obstacle.bounds(game.time));
      }
    }

    if (game.phase == _Phase.running) {
      text('TAP / SPACE: JUMP', const Offset(18, 282), 13);
      final button = duckButton(width);
      canvas.drawRect(button, Paint()..color = ink..style = PaintingStyle.stroke
        ..strokeWidth = game.ducking ? 3 : 1);
      text('HOLD: DUCK', Offset(button.center.dx, 280), 13, centered: true);
    } else {
      final title = switch (game.phase) {
        _Phase.ready => 'T-REX RUNNER',
        _Phase.over => 'GAME OVER',
        _Phase.paused => 'PAUSED',
        _Phase.running => '',
      };
      paint.color = paper.withValues(alpha: .94);
      block(Rect.fromLTWH(0, 90, width, 95));
      text(title, Offset(width / 2, 101), 26, centered: true);
      final action = game.phase == _Phase.ready ? 'START'
          : game.phase == _Phase.over ? 'RESTART' : 'RESUME';
      text('TAP OR PRESS SPACE TO $action', Offset(width / 2, 145), 14,
          centered: true);
      text('SPACE / UP: JUMP    DOWN: DUCK', Offset(width / 2, 280), 13,
          centered: true);
    }
    canvas.restore();
  }

  void _paintClouds(Canvas canvas, bool night) {
    final brush = Paint()..isAntiAlias = true;
    for (var i = 0; i < 6; i++) {
      final depth = .65 + (i % 3) * .2;
      final span = width + 180;
      final x = (i * span / 6 - game.distance * (.06 + i % 3 * .025)) % span - 100;
      final y = 65.0 + (i * 29 % 65);
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(depth);
      final cloud = Path()..moveTo(10, 30)
        ..cubicTo(-6, 30, -3, 10, 13, 12)
        ..cubicTo(12, -3, 35, -8, 43, 7)
        ..cubicTo(53, -4, 74, 1, 75, 16)
        ..cubicTo(96, 12, 101, 32, 82, 34)
        ..cubicTo(59, 37, 29, 35, 10, 30)..close();
      brush.shader = LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: night
            ? [const Color(0xFF626975), const Color(0xFF393F49)]
            : [Colors.white, const Color(0xFFDDE4E7)],
      ).createShader(const Rect.fromLTWH(0, -5, 98, 42));
      canvas.drawPath(cloud, brush);
      brush.shader = null;
      canvas.restore();
    }
  }

  void _paintDragon(Canvas canvas) {
    final box = game.runnerBounds;
    final cycle = game.distance / 80;
    final stride = cycle * pi * 2;
    final airborne = game.jumpHeight > 0;
    final tilt = airborne ? (game.velocity / 540).clamp(-1.0, 1.0) * -.08
        : sin(stride) * .025;
    final brush = Paint()..isAntiAlias = true;
    canvas.save();
    canvas.translate(box.left, box.top);
    canvas.scale(box.width / 56, box.height / 54);
    final floor = (_Runner.ground - game.jumpHeight - box.top) * 54 / box.height;

    Offset attached(Offset point) {
      final relative = point - const Offset(29, 29);
      return Offset(relative.dx * cos(tilt) - relative.dy * sin(tilt),
          relative.dx * sin(tilt) + relative.dy * cos(tilt)) + const Offset(29, 29);
    }

    void leg(double hipX, double phase, Color color) {
      final hip = attached(Offset(hipX, 29));
      final p = phase % 1;
      // Planted feet travel backward at ground speed; recovery lifts in an arc.
      final planted = p < .5;
      final t = planted ? p * 2 : (p - .5) * 2;
      final travel = planted ? 20 - 40 * t
          : -20 + 40 * (t - sin(2 * pi * t) / (2 * pi));
      final lift = planted ? 0.0 : 11 * pow(sin(pi * t), 2).toDouble();
      final foot = airborne ? Offset(hipX - 7, 44)
          : Offset(hipX + travel, floor - 2 - lift);
      final delta = foot - hip;
      final length = delta.distance;
      // Two equal bones meet at the knee, keeping it connected to hip and ankle.
      final bend = sqrt(max(0.0, 17 * 17 - length * length / 4));
      final knee = (hip + foot) / 2 + Offset(delta.dy, -delta.dx) / length * bend;
      final limb = Path()..moveTo(hip.dx, hip.dy)
        ..lineTo(knee.dx, knee.dy)..lineTo(foot.dx, foot.dy);
      canvas.drawPath(limb, brush..color = color..style = PaintingStyle.stroke
        ..strokeWidth = 5..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
      canvas.drawLine(foot, foot + Offset(5, airborne ? -2 : 0), brush..strokeWidth = 3);
      brush.style = PaintingStyle.fill;
      canvas.drawCircle(knee, 2.2, brush..color = Color.lerp(color, Colors.white, .18)!);
      for (var toe = 0; toe < 2; toe++) {
        canvas.drawOval(Rect.fromLTWH(foot.dx + 3 + toe * 1.5, foot.dy - 1, 2, 1.5),
            brush..color = const Color(0xFFFFE9B6));
      }
    }

    leg(26, cycle + .5, const Color(0xFF337344));
    canvas.save();
    canvas.translate(29, 29);
    canvas.rotate(tilt);
    canvas.translate(-29, -29);
    final tail = Path()..moveTo(22, 27)
      ..cubicTo(10, 35, 2, 29, -5, 22 + sin(stride - .6) * 3)
      ..cubicTo(0, 40, 15, 41, 27, 34)..close();
    brush.shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF94DC64), Color(0xFF32864B)],
    ).createShader(const Rect.fromLTWH(-5, 20, 32, 22));
    canvas.drawPath(tail, brush);
    brush.shader = null;
    final body = Path()..moveTo(15, 29)
      ..cubicTo(17, 18, 30, 18, 34, 19)
      ..cubicTo(34, 15, 32, 5, 40, 5)
      ..cubicTo(49, 2, 54, 9, 51, 15)
      ..cubicTo(59, 14, 59, 24, 45, 24)
      ..cubicTo(44, 38, 23, 42, 16, 34)..close();
    brush.shader = const RadialGradient(
      center: Alignment(-.35, -.5), radius: 1.1,
      colors: [Color(0xFFB2ED76), Color(0xFF67BD52), Color(0xFF287A43)],
      stops: [0, .5, 1],
    ).createShader(const Rect.fromLTWH(12, 5, 44, 35));
    canvas.drawPath(body, brush);
    brush.shader = null;
    canvas.drawOval(const Rect.fromLTWH(24, 26, 17, 10),
        brush..color = const Color(0xFFFFE7A0));
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(Rect.fromLTWH(26, 27.0 + i * 2, 13, 3), 0, pi, false,
          brush..color = const Color(0xFFD5B96E)..style = PaintingStyle.stroke
            ..strokeWidth = .6);
    }
    brush.style = PaintingStyle.fill;
    for (var i = 0; i < 3; i++) {
      final x = 19.0 + i * 6;
      final spine = Path()..moveTo(x, 22)..lineTo(x + 3, 16 - i * 1.5)
        ..lineTo(x + 6, 21)..close();
      canvas.drawPath(spine, brush..color = const Color(0xFFE6B85E));
    }
    final horn = Path()..moveTo(36, 9)..quadraticBezierTo(33, 4, 36, 0)
      ..quadraticBezierTo(38, 5, 41, 6)..close();
    canvas.drawPath(horn, brush..color = const Color(0xFFF0DBA5));
    canvas.drawOval(const Rect.fromLTWH(42, 8, 8, 9), brush..color = Colors.white);
    canvas.drawOval(const Rect.fromLTWH(46, 10, 3.5, 5),
        brush..color = const Color(0xFF173D2E));
    canvas.drawCircle(const Offset(47, 11), .9, brush..color = Colors.white);
    canvas.drawOval(const Rect.fromLTWH(45, 17, 11, 5),
        brush..color = const Color(0xFFB8DC79));
    canvas.drawCircle(const Offset(53, 18), .8, brush..color = const Color(0xFF39794A));
    canvas.drawOval(const Rect.fromLTWH(40, 18, 4, 2.5),
        brush..color = const Color(0xFFEDB888));
    final smile = Path()..moveTo(46, 22)..quadraticBezierTo(50, 25, 54, 22);
    canvas.drawPath(smile, brush..color = const Color(0xFF39794A)
      ..style = PaintingStyle.stroke..strokeWidth = .8);
    brush.style = PaintingStyle.fill;
    canvas.restore();
    leg(30, cycle, const Color(0xFF64A957));
    canvas.restore();
  }

  void _paintBird(Canvas canvas, _Obstacle bird) {
    final box = bird.bounds(game.time);
    final phase = game.time * 14 + bird.height;
    final brush = Paint()..isAntiAlias = true;
    canvas.save();
    canvas.translate(box.left + 20, box.top + 15);
    canvas.rotate(sin(phase - .4) * .025);

    void wing(bool far) {
      final angle = sin(phase + (far ? .18 : 0));
      final elbow = Offset(7, -angle * (far ? 10 : 13));
      final tip = Offset(far ? 15 : 19, -sin(phase - .22) * (far ? 15 : 20));
      final path = Path()..moveTo(-2, -2)
        ..quadraticBezierTo(1, elbow.dy - 4, elbow.dx, elbow.dy - 3)
        ..quadraticBezierTo(tip.dx - 4, tip.dy - 3, tip.dx, tip.dy)
        ..quadraticBezierTo(tip.dx - 1, tip.dy + 4, elbow.dx + 2, elbow.dy + 5)
        ..quadraticBezierTo(3, 7, -2, 3)..close();
      brush.shader = LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: far
            ? [const Color(0xFF64B1E5), const Color(0xFF285EAD)]
            : [const Color(0xFFB3E9FF), const Color(0xFF5AAFE9), const Color(0xFF347AC3)],
      ).createShader(path.getBounds().inflate(1));
      canvas.drawPath(path, brush);
      brush.shader = null;
      canvas.drawLine(Offset(3, 1), elbow,
          brush..color = const Color(0xFF508CAA)..strokeWidth = 1);
    }

    wing(true);
    final tail = Path()..moveTo(9, 1)..lineTo(20, -3)
      ..lineTo(17, 4)..lineTo(20, 7)..lineTo(7, 5)..close();
    canvas.drawPath(tail, brush..color = const Color(0xFF427C9D));
    brush.shader = const RadialGradient(
      center: Alignment(-.4, -.5), radius: 1,
      colors: [Color(0xFFACECFF), Color(0xFF53ADEB), Color(0xFF3273BE)],
    ).createShader(const Rect.fromLTWH(-20, -14, 35, 26));
    canvas.drawOval(const Rect.fromLTWH(-13, -8, 28, 19), brush);
    canvas.drawCircle(const Offset(-12, -5), 8, brush);
    brush.shader = null;
    canvas.drawOval(const Rect.fromLTWH(-11, 1, 21, 9),
        brush..color = const Color(0xFFEAF4E6));
    final beak = Path()..moveTo(-17, -6)..lineTo(-23, -3)
      ..lineTo(-17, -1)..close();
    canvas.drawPath(beak, brush..color = const Color(0xFFE3AE4D));
    canvas.drawCircle(const Offset(-14, -6), 3, brush..color = Colors.white);
    canvas.drawCircle(const Offset(-15, -6), 2,
        brush..color = const Color(0xFF172E3C));
    canvas.drawCircle(const Offset(-15.5, -6.8), .7, brush..color = Colors.white);
    canvas.drawOval(const Rect.fromLTWH(-15, -1, 4, 2),
        brush..color = const Color(0xFFF2BE9B));
    wing(false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RunnerPainter oldDelegate) => true;
}

void paintRunnerEmoji(Canvas canvas, String emoji, Rect bounds, {bool flip = false}) {
  final painter = TextPainter(
    text: TextSpan(text: emoji, style: const TextStyle(
      fontSize: 64, color: Colors.white,
      fontFamilyFallback: ['Apple Color Emoji', 'Segoe UI Emoji', 'Noto Color Emoji'],
    )),
    textDirection: TextDirection.ltr,
  )..layout();
  canvas.save();
  canvas.translate(flip ? bounds.right : bounds.left, bounds.top);
  canvas.scale((flip ? -1 : 1) * bounds.width / painter.width,
      bounds.height / painter.height);
  painter.paint(canvas, Offset.zero);
  canvas.restore();
  painter.dispose();
}
