import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show TickerCanceled;
import 'prism_game.dart';

const _prismColors = [
  Color(0xFFFF3978), Color(0xFF20DCA0), Color(0xFFFFBD23),
  Color(0xFF9255FF), Color(0xFF21BFFF), Color(0xFFF04ED6),
];
const _prismNames = ['rose', 'mint', 'gold', 'violet', 'sky', 'orchid'];

class PrismPage extends StatefulWidget {
  const PrismPage({super.key});
  @override
  State<PrismPage> createState() => _PrismPageState();
}

class _PrismPageState extends State<PrismPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _game = PrismGame();
  late final AnimationController _animation;
  List<PrismPiece> _from = [], _to = [];
  int? _selected, _dragCell;
  Offset? _dragStart;
  Set<int> _hints = {};
  bool _busy = false, _paused = false;
  int _epoch = 0;
  Completer<void>? _resume;
  String _message = 'Swap neighbors. Match 3. Let the colors flow.';
  bool get _blocked => _busy || _paused || _game.won || _game.lost;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animation = AnimationController(vsync: this, value: 1,
      duration: const Duration(milliseconds: 220));
    _from = _to = _game.snapshot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_paused && !_game.won && !_game.lost) {
      _pause();
    }
  }

  void _pause() {
    setState(() {
      _paused = !_paused;
      _selected = null;
      _dragStart = null;
      _dragCell = null;
      if (_paused) {
        _resume = Completer<void>();
      } else {
        _resume?.complete();
        _resume = null;
      }
    });
  }

  void _load(int level) {
    _epoch++;
    _animation.stop();
    _resume?.complete();
    _resume = null;
    setState(() {
      _game.load(level);
      _from = _to = _game.snapshot();
      _animation.value = 1;
      _busy = _paused = false;
      _selected = _dragCell = null;
      _dragStart = null;
      _hints = {};
      _message = 'Swap neighbors. Match 3. Let the colors flow.';
    });
  }

  Future<bool> _animate(int epoch, void Function() action, {int milliseconds = 220}) async {
    if (!mounted || epoch != _epoch) return false;
    setState(() {
      _from = _game.snapshot();
      action();
      _to = _game.snapshot();
      _animation.duration = Duration(milliseconds: milliseconds);
    });
    await _animation.forward(from: 0).orCancel;
    if (_paused) await _resume?.future;
    return mounted && epoch == _epoch;
  }

  Future<void> _swap(int a, int b) async {
    if (_blocked || !_game.adjacent(a, b)) return;
    final epoch = _epoch;
    final valid = _game.legal(a, b);
    final bomb = _game.specials[a] == PrismSpecial.bomb ||
        _game.specials[b] == PrismSpecial.bomb;
    setState(() { _busy = true; _selected = null; _hints = {}; });
    try {
      if (!await _animate(epoch, () => _game.swap(a, b))) return;
      if (!valid) {
        if (!await _animate(epoch, () => _game.swap(a, b))) return;
        setState(() => _message = 'Make a match of 3. That swap costs no move.');
        return;
      }
      setState(() => _game.moves--);
      var cascade = 1;
      var match = _game.plan(first: a, second: b, bombSwap: bomb);
      while (match.cells.isNotEmpty) {
        final current = match;
        setState(() => _message = cascade == 1
            ? '+${current.points} · A little sparkle!'
            : 'Cascade ×$cascade · +${current.points}');
        if (!await _animate(epoch, () => _game.clear(current), milliseconds: 190)) return;
        if (!await _animate(epoch, _game.refill, milliseconds: 320)) return;
        cascade++;
        if (cascade > 64) {
          if (!await _animate(epoch, _game.reshuffle, milliseconds: 360)) return;
          setState(() => _message = 'A fresh mix to keep things moving.');
          break;
        }
        match = _game.plan(cascade: cascade);
      }
      _game.finishMove();
      if (!_game.won && !_game.lost && !_game.hasMove) {
        setState(() => _message = 'No moves left on the board. Mixing the colors…');
        if (!await _animate(epoch, _game.reshuffle, milliseconds: 420)) return;
        setState(() => _message = 'Freshly mixed. Your moves are unchanged.');
      }
    } on TickerCanceled {
      // Restarting or leaving the page cancels the current animation.
    } finally {
      if (mounted && epoch == _epoch) {
        setState(() { _busy = false; _from = _to = _game.snapshot(); });
      }
    }
  }

  int? _cell(Offset at, double side) {
    if (side <= 0 || at.dx < 0 || at.dy < 0 || at.dx >= side || at.dy >= side) return null;
    return (at.dy * 8 / side).floor() * 8 + (at.dx * 8 / side).floor();
  }

  void _tap(Offset at, double side) {
    if (_blocked) return;
    final cell = _cell(at, side);
    if (cell == null) return;
    if (_selected != null && _game.adjacent(_selected!, cell)) {
      _swap(_selected!, cell);
    } else {
      setState(() { _selected = _selected == cell ? null : cell; _hints = {}; });
    }
  }

  void _hint() {
    if (_blocked) return;
    final pair = _game.hint;
    if (pair != null) {
      setState(() {
        _selected = null;
        _hints = {pair.$1, pair.$2};
        _message = 'The two glowing candies can make a match.';
      });
    }
  }

  @override
  void dispose() {
    _epoch++;
    WidgetsBinding.instance.removeObserver(this);
    _resume?.complete();
    _animation.dispose();
    super.dispose();
  }

  Widget _stat(String label, String value, Color color) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
    decoration: BoxDecoration(color: const Color(0xFF22263D), borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60, letterSpacing: 1)),
      const SizedBox(height: 5),
      FittedBox(child: Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color))),
    ]),
  ));

  Widget _details() => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('CLASSIC · MATCH 3', textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFF62DBBF), fontSize: 11, letterSpacing: 3, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Prism Pop', textAlign: TextAlign.center,
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1)),
      const SizedBox(height: 16),
      Row(children: [
        _stat('SCORE', '${_game.score}', _prismColors[1]),
        const SizedBox(width: 8),
        _stat('TARGET', '${_game.settings.target}', _prismColors[2]),
        const SizedBox(width: 8),
        _stat('MOVES', '${_game.moves}', _prismColors[0]),
      ]),
      const SizedBox(height: 12),
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
        value: (_game.score / _game.settings.target).clamp(0.0, 1.0).toDouble(),
        minHeight: 6, color: _prismColors[1], backgroundColor: const Color(0xFF30344C))),
      const SizedBox(height: 12),
      Semantics(liveRegion: true, child: Text(_paused ? 'Paused. Take a little breather.' : _message,
        textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.4))),
    ]);

  Widget _controls() => Column(mainAxisSize: MainAxisSize.min, children: [
    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 6, children: [
      OutlinedButton.icon(onPressed: _game.won || _game.lost ? null : _pause,
        icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
        label: Text(_paused ? 'Resume' : 'Pause')),
      OutlinedButton.icon(onPressed: () => _load(_game.level),
        icon: const Icon(Icons.refresh_rounded), label: const Text('Restart')),
      OutlinedButton.icon(onPressed: _blocked ? null : _hint,
        icon: const Icon(Icons.lightbulb_outline_rounded), label: const Text('Hint')),
    ]),
    const SizedBox(height: 12),
    const Text('4 in a line → stripe · 5 → color bomb\nL or T → wrapped burst',
      textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.white54, height: 1.6)),
  ]);

  Widget _overlay() {
    final won = _game.won && !_busy;
    return Positioned.fill(child: Container(
      decoration: BoxDecoration(color: const Color(0xF21A1E32), borderRadius: BorderRadius.circular(20)),
      child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(_paused ? Icons.pause_circle_outline : won ? Icons.auto_awesome : Icons.refresh_rounded,
            color: _prismColors[won ? 2 : 1], size: 44),
          const SizedBox(height: 12),
          Text(_paused ? 'On a sweet break' : won ? 'Level Complete!' : 'Game Over',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(_paused ? 'Your board is waiting for you.' : won
              ? _game.level == 19 ? 'All 20 levels complete. Brilliant!' : 'A sparkling finish. The next level is unlocked.'
              : 'Every fresh board is a new chance.',
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          if (_paused)
            FilledButton(onPressed: _pause, child: const Text('Resume game'))
          else ...[
            if (won && _game.level < 19)
              FilledButton(onPressed: () => _load(_game.level + 1), child: const Text('Next Level')),
            TextButton(onPressed: () => _load(_game.level), child: const Text('Restart Level')),
          ],
        ]),
      )),
    ));
  }

  Widget _board(double side) => SizedBox(width: side, height: side, child: Stack(children: [
    Positioned.fill(child: MouseRegion(
      cursor: _blocked ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => _tap(d.localPosition, side),
        onPanDown: (d) {
          if (_blocked) return;
          _dragCell = _cell(d.localPosition, side);
          _dragStart = d.localPosition;
        },
        onPanUpdate: (d) {
          if (_blocked || _dragStart == null || _dragCell == null) return;
          final delta = d.localPosition - _dragStart!;
          if (delta.distance < side / 8 * .28) return;
          final a = _dragCell!;
          final b = delta.dx.abs() > delta.dy.abs()
              ? a + (delta.dx > 0 ? 1 : -1) : a + (delta.dy > 0 ? 8 : -8);
          _dragStart = null; _dragCell = null;
          if (_game.adjacent(a, b)) _swap(a, b);
        },
        onPanEnd: (_) { _dragStart = null; _dragCell = null; },
        onPanCancel: () { _dragStart = null; _dragCell = null; },
        child: ClipRRect(borderRadius: BorderRadius.circular(20), child: AnimatedBuilder(
          animation: _animation,
          builder: (context, _) => CustomPaint(painter: _PrismPainter(
            _from, _to, Curves.easeInOutCubic.transform(_animation.value), _selected, _hints)),
        )),
      ),
    )),
    // Semantic cells share the same tap behavior without intercepting drags.
    Positioned.fill(child: LayoutBuilder(builder: (context, box) => Stack(children: [
      for (final piece in _game.snapshot()) Positioned(
        left: piece.cell % 8 * box.maxWidth / 8, top: piece.cell ~/ 8 * box.maxHeight / 8,
        width: box.maxWidth / 8, height: box.maxHeight / 8,
        child: Semantics(button: true, enabled: !_blocked, selected: piece.cell == _selected,
          label: 'Row ${piece.cell ~/ 8 + 1}, column ${piece.cell % 8 + 1}, '
            '${_prismNames[piece.color]} ${piece.special?.name ?? 'candy'}',
          onTap: _blocked ? null : () => _tap(Offset(
            (piece.cell % 8 + .5) * side / 8, (piece.cell ~/ 8 + .5) * side / 8), side),
          child: const SizedBox.expand()),
      ),
    ]))),
    if (_paused || (!_busy && (_game.won || _game.lost))) _overlay(),
  ]));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF14182B),
    appBar: AppBar(backgroundColor: const Color(0xFF14182B),
      title: Text('Prism Pop · Level ${_game.level + 1}'),
      actions: [PopupMenuButton<int>(
        tooltip: 'Choose level (progress lasts this session)',
        icon: const Icon(Icons.grid_view_rounded),
        onSelected: _load,
        itemBuilder: (_) => [for (var i = 0; i < prismLevels.length; i++) PopupMenuItem(
          value: i, enabled: i <= PrismGame.unlocked,
          child: Text('Level ${i + 1}${i > PrismGame.unlocked ? ' · Locked' : ''}'),
        )],
      )],
    ),
    body: SafeArea(child: LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 700 && box.maxHeight >= 340;
      if (wide) {
        final side = max(0.0, min(box.maxHeight - 32, min(560.0, box.maxWidth * .57 - 32)));
        return Center(child: Padding(padding: const EdgeInsets.all(16), child: Row(
          mainAxisAlignment: MainAxisAlignment.center, children: [
            _board(side), const SizedBox(width: 24),
            Flexible(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360),
              child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
                _details(), const SizedBox(height: 24), _controls(),
              ])))),
          ],
        )));
      }
      final side = max(0.0, min(480.0, box.maxWidth - 24));
      return SingleChildScrollView(padding: const EdgeInsets.all(12), child: Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: Column(children: [
          _details(), const SizedBox(height: 16), _board(side),
          const SizedBox(height: 16), _controls(), const SizedBox(height: 8),
        ])),
      ));
    })),
  );
}

class _PrismPainter extends CustomPainter {
  const _PrismPainter(this.from, this.to, this.t, this.selected, this.hints);
  final List<PrismPiece> from, to;
  final double t;
  final int? selected;
  final Set<int> hints;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 8;
    final paint = Paint()..isAntiAlias = true;
    canvas.drawRect(Offset.zero & size, paint..color = const Color(0xFF22263D));
    for (var p = 0; p < 64; p++) {
      final rect = Rect.fromLTWH(p % 8 * unit + 2, p ~/ 8 * unit + 2, unit - 4, unit - 4);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(unit * .18)),
        paint..style = PaintingStyle.fill..color = (p ~/ 8 + p % 8).isEven
          ? const Color(0xFF2B304B) : const Color(0xFF262B44));
      if (p == selected || hints.contains(p)) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(unit * .18)),
          paint..style = PaintingStyle.stroke..strokeWidth = 2.5
            ..color = p == selected ? Colors.white : const Color(0xFFFFCB66));
        paint.style = PaintingStyle.fill;
      }
    }
    final old = {for (final p in from) p.id: p};
    final next = {for (final p in to) p.id: p};
    for (final id in {...old.keys, ...next.keys}) {
      final a = old[id], b = next[id];
      final piece = b ?? a!;
      final start = a == null ? Offset(piece.cell % 8 + .5, piece.cell ~/ 8 - 7.5)
          : Offset(a.cell % 8 + .5, a.cell ~/ 8 + .5);
      final end = b == null ? start : Offset(b.cell % 8 + .5, b.cell ~/ 8 + .5);
      final at = Offset.lerp(start, end, t)! * unit;
      final opacity = b == null ? 1 - t : 1.0;
      final scale = b == null ? 1 - .7 * t : 1.0;
      if (opacity <= 0) continue;
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.scale(unit / 64 * scale);
      final display = t < .5 && a != null ? a : piece;
      _candy(canvas, display.color, display.special, opacity);
      canvas.restore();
    }
  }

  static void _candy(Canvas canvas, int color, PrismSpecial? special, double opacity) {
    final paint = Paint()..isAntiAlias = true;
    final path = Path();
    switch (color) {
      case 0:
        path.addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-21, -18, 42, 36), const Radius.circular(12)));
        break;
      case 1:
        path.moveTo(0, -23); path.lineTo(22, 0); path.lineTo(0, 23); path.lineTo(-22, 0); path.close();
        break;
      case 2:
        for (var i = 0; i < 10; i++) {
          final angle = i * pi / 5 - pi / 2, radius = i.isEven ? 23.0 : 12.0;
          if (i == 0) { path.moveTo(cos(angle) * radius, sin(angle) * radius); }
          else { path.lineTo(cos(angle) * radius, sin(angle) * radius); }
        }
        path.close();
        break;
      case 3:
        path.addOval(const Rect.fromLTWH(-21, -21, 42, 42));
        break;
      case 4:
        for (var i = 0; i < 6; i++) {
          final angle = i * pi / 3 - pi / 6;
          if (i == 0) { path.moveTo(cos(angle) * 23, sin(angle) * 23); }
          else { path.lineTo(cos(angle) * 23, sin(angle) * 23); }
        }
        path.close();
        break;
      default:
        path.moveTo(0, -23);
        path.cubicTo(11, -14, 23, 0, 20, 12);
        path.cubicTo(15, 29, -15, 29, -20, 12);
        path.cubicTo(-23, 0, -11, -14, 0, -23);
        path.close();
    }
    final base = _prismColors[color];
    const bounds = Rect.fromLTWH(-24, -24, 48, 48);
    Color ink(Color value, [double alpha = 1]) => value.withValues(alpha: opacity * alpha);
    final light = Color.lerp(base, Colors.white, .68)!;
    final dark = Color.lerp(base, const Color(0xFF180D41), .58)!;

    canvas.drawPath(path.shift(const Offset(1, 6)), paint
      ..color = ink(Colors.black, .42)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));
    paint.maskFilter = null;
    // Layered edges give each silhouette thickness beneath the glossy face.
    for (var depth = 4; depth >= 1; depth--) {
      canvas.drawPath(path.shift(Offset(0, depth.toDouble())), paint
        ..color = ink(Color.lerp(dark, base, (4 - depth) * .13)!));
    }
    canvas.drawPath(path, paint..color = Colors.white..shader = RadialGradient(
      center: const Alignment(-.45, -.65), radius: 1.25,
      colors: [ink(light), ink(Color.lerp(base, Colors.white, .22)!), ink(base), ink(dark)],
      stops: const [0, .32, .62, 1],
    ).createShader(bounds));
    canvas.drawPath(path, paint
      ..shader = null..style = PaintingStyle.stroke..strokeWidth = 1.2..color = ink(dark, .75));
    paint.style = PaintingStyle.fill;

    canvas.save();
    canvas.clipPath(path);
    if (special == PrismSpecial.row || special == PrismSpecial.column) {
      canvas.save();
      if (special == PrismSpecial.column) canvas.rotate(pi / 2);
      for (final y in [-11.0, 0.0, 11.0]) {
        final stripe = Path()..moveTo(-26, y + 3)..quadraticBezierTo(0, y - 4, 26, y + 3);
        canvas.drawPath(stripe.shift(const Offset(0, 1.5)), paint
          ..style = PaintingStyle.stroke..strokeWidth = 5.5..color = ink(dark, .38));
        canvas.drawPath(stripe, paint
          ..strokeWidth = 4..color = Colors.white..shader = LinearGradient(
            colors: [ink(Colors.white, .98), ink(light, .8), ink(Colors.white, .6)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ).createShader(bounds));
        paint.shader = null;
      }
      canvas.restore();
    } else if (special == PrismSpecial.wrapped) {
      for (var axis = 0; axis < 2; axis++) {
        canvas.save();
        if (axis == 1) canvas.rotate(pi / 2);
        canvas.drawRect(const Rect.fromLTWH(-26, -4, 52, 10), paint..color = ink(dark, .35));
        canvas.drawRect(const Rect.fromLTWH(-26, -5, 52, 8), paint..color = Colors.white..shader = LinearGradient(
          colors: [ink(Colors.white), ink(const Color(0xFFFFE7A7)), ink(const Color(0xFFEBAF45))],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
        ).createShader(const Rect.fromLTWH(-26, -5, 52, 8)));
        paint.shader = null;
        canvas.restore();
      }
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -6, 12, 12), const Radius.circular(3)),
        paint..color = Colors.white..shader = RadialGradient(center: const Alignment(-.5, -.6),
          colors: [ink(Colors.white), ink(light), ink(base)],
        ).createShader(const Rect.fromLTWH(-6, -6, 12, 12)));
      paint.shader = null;
    } else if (special == PrismSpecial.bomb) {
      canvas.drawCircle(const Offset(0, 1), 19, paint..color = Colors.white..shader = RadialGradient(
        center: const Alignment(-.4, -.6), radius: 1.1,
        colors: [ink(const Color(0xFF8E77B3)), ink(const Color(0xFF3D245C)), ink(const Color(0xFF130D26))],
        stops: const [0, .45, 1],
      ).createShader(const Rect.fromLTWH(-19, -18, 38, 38)));
      paint.shader = null;
      for (var i = 0; i < 9; i++) {
        final angle = i * pi * 2 / 9;
        final at = Offset(cos(angle) * 12, sin(angle) * 12 + 1);
        final sprinkle = _prismColors[i % _prismColors.length];
        canvas.drawCircle(at + const Offset(0, 1), 3.2, paint..color = ink(Colors.black, .5));
        canvas.drawCircle(at, 3, paint..color = Colors.white..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          colors: [ink(Color.lerp(sprinkle, Colors.white, .65)!), ink(sprinkle)],
        ).createShader(Rect.fromCircle(center: at, radius: 3)));
        paint.shader = null;
      }
      canvas.drawCircle(const Offset(-1, 0), 3.5, paint..color = ink(const Color(0xFFFFE79A)));
    }
    // Reflections sit above the decorations, like a clear sugar shell.
    paint..shader = null..style = PaintingStyle.fill;
    canvas.drawOval(const Rect.fromLTWH(-18, -20, 34, 22), paint..color = Colors.white..shader = LinearGradient(
      colors: [ink(Colors.white, .72), ink(Colors.white, .04)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ).createShader(const Rect.fromLTWH(-18, -20, 34, 22)));
    paint.shader = null;
    canvas.save();
    canvas.translate(-9, -12);
    canvas.rotate(-.45);
    canvas.drawOval(const Rect.fromLTWH(-7, -2.5, 14, 5), paint..color = ink(Colors.white, .92));
    canvas.restore();
    canvas.drawCircle(const Offset(8, -13), 1.7, paint..color = ink(Colors.white, .8));
    canvas.save();
    canvas.scale(.88, .86);
    canvas.drawPath(path, paint
      ..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white..shader = LinearGradient(
        colors: [ink(Colors.white, .55), ink(Colors.white, 0), ink(light, .35)],
        stops: const [0, .55, 1], begin: Alignment.topLeft, end: Alignment.bottomRight,
      ).createShader(bounds));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PrismPainter oldDelegate) => true;
}
