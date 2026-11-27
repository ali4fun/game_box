import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show TickerCanceled;
import 'arrow_game.dart';

const _arrowColors = [Color(0xFF21877D), Color(0xFFD46D50),
  Color(0xFFAB7C27), Color(0xFF7F65B2)];

class ArrowPage extends StatefulWidget {
  const ArrowPage({super.key});
  @override
  State<ArrowPage> createState() => _ArrowPageState();
}

class _ArrowPageState extends State<ArrowPage> with SingleTickerProviderStateMixin {
  final _game = ArrowGame();
  late final AnimationController _slide;
  EscapeArrow? _selected, _moving;
  Set<EscapeArrow> _hints = {};
  bool _dialogOpen = false;
  String _message = 'Trace a clear path, then tap an arrow.';
  bool get _busy => _moving != null || _dialogOpen;
  ThemeData get _theme => ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF21877D), brightness: Brightness.light),
    scaffoldBackgroundColor: const Color(0xFFF6F5F1));

  @override
  void initState() {
    super.initState();
    _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))
      ..addListener(() { if (mounted) setState(() {}); });
  }

  void _clearSelection() {
    _selected = _moving = null;
    _hints = {};
    _message = 'Trace a clear path, then tap an arrow.';
  }

  void _restart() {
    if (_busy) return;
    setState(() { _game.load(_game.level); _clearSelection(); });
  }

  void _undo() {
    if (_busy || !_game.canUndo) return;
    setState(() { _game.undo(); _clearSelection(); });
  }

  void _hint() {
    if (_busy || _game.over || _game.complete) return;
    setState(() {
      _selected = null;
      _hints = _game.arrows.where(_game.canEscape).toSet();
      _message = 'Gold rings mark arrows with a clear exit.';
    });
  }

  void _next() {
    if (_busy || !_game.complete || !_game.hasNext) return;
    setState(() { _game.next(); _clearSelection(); });
  }

  Future<void> _tap(Offset position, double side) async {
    if (_busy || _game.over || _game.complete || side <= 0) return;
    final cell = side / _game.size;
    final row = (position.dy / cell).floor(), column = (position.dx / cell).floor();
    EscapeArrow? arrow;
    for (final candidate in _game.arrows) {
      if (candidate.row == row && candidate.column == column) { arrow = candidate; break; }
    }
    if (arrow == null) return;
    final tapped = arrow;
    if (!_game.canEscape(tapped)) {
      setState(() {
        _selected = tapped;
        _hints = {};
        _game.miss();
        _message = _game.over ? 'No hearts left. Undo or restart to try again.'
            : 'Blocked! Follow the arrow’s direction to the edge.';
      });
      return;
    }
    setState(() {
      _selected = _moving = tapped;
      _hints = {};
      _message = 'Clear path!';
    });
    try {
      await _slide.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    setState(() {
      _game.escape(tapped);
      _selected = _moving = null;
      _message = _game.complete ? 'Every arrow found its way out.' : 'One clear exit at a time.';
    });
    if (_game.complete) await _completion();
  }

  Future<void> _completion() async {
    if (_dialogOpen || !mounted) return;
    setState(() => _dialogOpen = true);
    final last = !_game.hasNext;
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Theme(data: _theme, child: PopScope(canPop: false, child: AlertDialog(
        title: Text(last ? 'All ${arrowLevels.length} paths cleared!' : 'Level ${_game.level + 1} complete!'),
        content: Text('Every arrow escaped.\n'
            '${ArrowGame.completedLevels.length} of ${arrowLevels.length} levels completed this session.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'board'), child: const Text('View board')),
          FilledButton(onPressed: () => Navigator.pop(context, last ? 'again' : 'next'),
            child: Text(last ? 'Play from start' : 'Next Level')),
        ],
      ))),
    );
    if (!mounted) return;
    setState(() {
      _dialogOpen = false;
      if (action == 'next') { _game.next(); _clearSelection(); }
      if (action == 'again') { _game.load(0); _clearSelection(); }
    });
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  Widget _board(double side) => SizedBox(width: side, height: side,
    child: MouseRegion(cursor: _busy || _game.over ? SystemMouseCursors.basic : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _tap(details.localPosition, side),
        child: Semantics(label: '${_game.size} by ${_game.size} arrow board. '
          '${_game.arrows.length} arrows remain. Tap an arrow with a clear path to the edge.',
          child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _ArrowPainter(
              size: _game.size, arrows: _game.arrows, selected: _selected,
              moving: _moving, progress: Curves.easeInCubic.transform(_slide.value),
              hints: _hints,
              blocked: _selected != null && _moving == null && !_game.canEscape(_selected!),
            ))),
            if (_game.over) Positioned.fill(child: Container(
              color: const Color(0xEEF6F5F1),
              child: Center(child: Padding(padding: const EdgeInsets.all(12), child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.favorite_border_rounded, size: 40, color: Color(0xFFD46D50)),
                  const SizedBox(height: 10),
                  const Text('Game Over', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Undo a mistake or start this level again.'),
                  const SizedBox(height: 14),
                  FilledButton(onPressed: _restart, child: const Text('Try Again')),
                ]),
              ))),
            )),
          ])),
        ),
      ),
    ),
  );

  Widget _buttons() => LayoutBuilder(builder: (context, box) {
    final twoRows = box.maxWidth < 480;
    final width = (box.maxWidth - (twoRows ? 8 : 24)) / (twoRows ? 2 : 4);
    Widget button(String label, IconData icon, VoidCallback? action) => SizedBox(
      width: width, height: 42,
      child: OutlinedButton.icon(onPressed: action, icon: Icon(icon, size: 18),
        label: Text(label), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6))),
    );
    return Wrap(spacing: 8, runSpacing: 8, children: [
      button('Restart', Icons.refresh_rounded, _busy ? null : _restart),
      button('Undo', Icons.undo_rounded, !_busy && _game.canUndo ? _undo : null),
      button('Hint', Icons.lightbulb_outline_rounded, !_busy && !_game.over && !_game.complete ? _hint : null),
      button('Next Level', Icons.arrow_forward_rounded,
        !_busy && _game.complete && _game.hasNext ? _next : null),
    ]);
  });

  @override
  Widget build(BuildContext context) {
    return Theme(data: _theme, child: Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFFF6F5F1),
        title: const Text('Wayward Arrows', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [Builder(builder: (context) => IconButton(
          tooltip: 'How to play', icon: const Icon(Icons.help_outline_rounded),
          onPressed: _busy ? null : () => showDialog<void>(context: context, builder: (context) => AlertDialog(
            scrollable: true,
            title: const Text('Find a way out'),
            content: const Text('Tap an arrow to send it straight toward the edge. '
                'Every cell ahead must be empty. A blocked arrow costs one of your three hearts.\n\n'
                'Trace each path before tapping. Hint highlights every arrow that can escape. '
                'Undo restores the previous move, including a lost heart. '
                'Clear the board to unlock the next level. '
                'All 50 levels start with 36 arrows on a full 6×6 board. '
                'Later levels have fewer clear exits and longer chains of blockers.'),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))],
          )),
        ))],
      ),
      body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
          child: LayoutBuilder(builder: (context, box) => Column(children: [
            SizedBox(height: 50, child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('LEVEL ${_game.level + 1} / ${arrowLevels.length}',
                    style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  Text('${_game.difficulty} · 6×6 · ${_game.arrows.length} arrows left',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF666B69))),
                ])),
              Semantics(label: '${_game.hearts} hearts remaining', child: Row(children: [
                for (var i = 0; i < 3; i++) Padding(padding: const EdgeInsets.only(left: 4),
                  child: Icon(i < _game.hearts ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: i < _game.hearts ? const Color(0xFFD46D50) : const Color(0xFFBCBDB6), size: 24)),
              ])),
            ])),
            const SizedBox(height: 8),
            Expanded(child: LayoutBuilder(builder: (context, space) => Center(
              child: _board(max(0.0, min(space.maxWidth, space.maxHeight))),
            ))),
            SizedBox(height: box.maxHeight < 420 ? 4 : 12),
            Semantics(liveRegion: true, child: SizedBox(height: 30, child: Center(
              child: Text(_message, textAlign: TextAlign.center, maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: _game.over
                  ? const Color(0xFFB8523A) : const Color(0xFF666B69))),
            ))),
            const SizedBox(height: 8),
            _buttons(),
          ])),
        )),
      )),
    ));
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.size, required this.arrows, required this.selected,
    required this.moving, required this.progress, required this.hints, required this.blocked});
  final int size;
  final List<EscapeArrow> arrows;
  final EscapeArrow? selected, moving;
  final double progress;
  final Set<EscapeArrow> hints;
  final bool blocked;

  void _drawArrow(Canvas canvas, EscapeArrow arrow, double cell, Offset offset) {
    canvas.save();
    canvas.translate((arrow.column + .5) * cell + offset.dx,
        (arrow.row + .5) * cell + offset.dy);
    canvas.rotate(arrow.direction.index * pi / 2);
    final path = Path()..moveTo(0, cell * .23)..lineTo(0, -cell * .23)
      ..moveTo(-cell * .15, -cell * .07)..lineTo(0, -cell * .23)
      ..lineTo(cell * .15, -cell * .07);
    canvas.drawPath(path, Paint()..color = _arrowColors[arrow.direction.index]
      ..style = PaintingStyle.stroke..strokeWidth = cell * .075
      ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size boardSize) {
    final cell = boardSize.width / size;
    if (cell <= 0) return;
    canvas.drawColor(const Color(0xFFEAECE5), BlendMode.src);
    final occupied = {for (final a in arrows) a.row * size + a.column: a};
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final arrow = occupied[r * size + c];
        final hinted = hints.contains(arrow);
        final tapped = arrow != null && arrow == selected;
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(cell * .055);
        final tile = RRect.fromRectAndRadius(rect, Radius.circular(cell * .18));
        canvas.drawRRect(tile, Paint()..color = hinted ? const Color(0xFFFFF0BB)
            : tapped ? blocked ? const Color(0xFFFFE0D5) : const Color(0xFFD8EAE5)
            : const Color(0xFFFAFAF6));
        if (hinted || tapped) canvas.drawRRect(tile.deflate(1), Paint()
          ..color = hinted ? const Color(0xFFD8A531)
              : blocked ? const Color(0xFFD46D50) : const Color(0xFF21877D)
          ..style = PaintingStyle.stroke..strokeWidth = max(1.0, cell * .035));
        if (arrow == null) canvas.drawCircle(Offset((c + .5) * cell, (r + .5) * cell),
          cell * .025, Paint()..color = const Color(0xFFDADDD4));
        if (arrow != null && arrow != moving) _drawArrow(canvas, arrow, cell, Offset.zero);
      }
    }
    if (moving != null) {
      final arrow = moving!;
      final step = arrowSteps[arrow.direction.index];
      final distance = switch (arrow.direction) {
        ArrowDirection.up => arrow.row + 1,
        ArrowDirection.right => size - arrow.column,
        ArrowDirection.down => size - arrow.row,
        ArrowDirection.left => arrow.column + 1,
      };
      _drawArrow(canvas, arrow, cell,
        Offset(step.$2.toDouble(), step.$1.toDouble()) * (distance * cell * progress));
    }
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) => true;
}
