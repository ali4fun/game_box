import 'dart:math';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'block_game.dart';

const _blockColors = [
  Color(0xFF8C83FF), Color(0xFF51D6B2), Color(0xFFFFB95D),
  Color(0xFFFF7C9E), Color(0xFF61B7FF), Color(0xFFB9DA68),
];

class BlockPage extends StatefulWidget {
  const BlockPage({super.key});
  @override
  State<BlockPage> createState() => _BlockPageState();
}

class _BlockPageState extends State<BlockPage> with WidgetsBindingObserver {
  final _game = BlockGame();
  final _boardKey = GlobalKey();
  final _surfaceKey = GlobalKey();
  final _pieceKeys = List.generate(3, (_) => GlobalKey());
  int? _dragSlot, _row, _column;
  Offset _grab = Offset.zero;
  Offset? _preview;
  double _dragCell = 0;
  bool _touch = false;
  String? _message;

  BlockPiece? get _dragPiece => _dragSlot == null ? null : _game.pieces[_dragSlot!];
  bool get _valid => _dragPiece != null && _row != null && _column != null &&
      _game.canPlace(_dragPiece!, _row!, _column!);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _clearDrag() {
    _dragSlot = _row = _column = null;
    _preview = null;
  }

  void _cancel() {
    if (_dragSlot != null && mounted) setState(_clearDrag);
  }

  void _reset({bool newGame = false}) => setState(() {
    _clearDrag();
    _message = null;
    _game.reset(newGame: newGame);
  });

  void _start(int slot, DragStartDetails details) {
    final piece = _game.pieces[slot];
    if (_game.over || piece == null || _dragSlot != null) return;
    final source = _pieceKeys[slot].currentContext?.findRenderObject() as RenderBox?;
    if (source == null || !source.hasSize || source.size.width == 0) return;
    final local = source.globalToLocal(details.globalPosition);
    final unit = source.size.width / piece.width;
    _grab = Offset((local.dx / unit).clamp(0.0, piece.width.toDouble()).toDouble(),
        (local.dy / unit).clamp(0.0, piece.height.toDouble()).toDouble());
    _touch = details.kind != PointerDeviceKind.mouse;
    _dragSlot = slot;
    _updateDrag(details.globalPosition);
  }

  void _updateDrag(Offset global) {
    final piece = _dragPiece;
    final board = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    final surface = _surfaceKey.currentContext?.findRenderObject() as RenderBox?;
    if (piece == null || board == null || surface == null || !board.hasSize || board.size.width == 0) {
      _cancel();
      return;
    }
    final cell = board.size.width / 8;
    final lift = _touch ? (piece.height - _grab.dy) * cell + 24 : 0.0;
    final origin = global - _grab * cell - Offset(0, lift);
    final target = board.globalToLocal(origin);
    setState(() {
      _dragCell = cell;
      _preview = surface.globalToLocal(origin);
      _column = (target.dx / cell).round();
      _row = (target.dy / cell).round();
    });
  }

  void _drop() {
    if (_dragSlot == null) return;
    setState(() {
      if (_row != null && _column != null && _game.place(_dragSlot!, _row!, _column!)) {
        _message = '+${_game.lastGain}'
            '${_game.lastLines > 0 ? '  ·  ${_game.lastLines} ${_game.lastLines == 1 ? 'line' : 'lines'} cleared' : ''}'
            '${_game.combo > 1 ? '  ·  Combo ×${_game.combo}' : ''}';
      } else {
        _message = 'Choose an empty space inside the board';
      }
      _clearDrag();
    });
  }

  @override
  void didChangeMetrics() => _cancel();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _score(String label, int value, Color color) => Expanded(child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(label, style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: color)),
      const SizedBox(height: 2),
      AnimatedSwitcher(duration: const Duration(milliseconds: 160),
        child: Text('$value', key: ValueKey(value),
          style: const TextStyle(fontSize: 26, height: 1.1, fontWeight: FontWeight.w800))),
    ],
  ));

  Widget _tray(double height) => SizedBox(height: height, child: Row(children: [
    for (var slot = 0; slot < 3; slot++) ...[
      if (slot > 0) const SizedBox(width: 10),
      Expanded(child: LayoutBuilder(builder: (context, box) {
        final piece = _game.pieces[slot];
        final cell = max(0.0, min((box.maxWidth - 16) / 5, (box.maxHeight - 16) / 5));
        return MouseRegion(cursor: piece == null || _game.over
            ? SystemMouseCursors.basic : _dragSlot == slot ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (details) => _start(slot, details),
            onPanUpdate: (details) {
              if (_dragSlot == slot) _updateDrag(details.globalPosition);
            },
            onPanEnd: (_) { if (_dragSlot == slot) _drop(); },
            onPanCancel: () { if (_dragSlot == slot) _cancel(); },
            child: Semantics(
              label: piece == null ? 'Shape ${slot + 1}, used'
                  : 'Drag shape ${slot + 1}, ${piece.cells.length} cells, ${piece.width} by ${piece.height}',
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                decoration: BoxDecoration(
                  color: piece == null ? const Color(0xFF151A2C) : const Color(0xFF20273F),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _dragSlot == slot ? const Color(0xFF8C83FF) : Colors.white10),
                ),
                child: Center(child: piece == null
                    ? const Icon(Icons.check_rounded, color: Colors.white24, size: 22)
                    : AnimatedOpacity(opacity: _dragSlot == slot ? .18 : 1,
                        duration: const Duration(milliseconds: 100),
                        child: SizedBox(key: _pieceKeys[slot],
                          width: piece.width * cell, height: piece.height * cell,
                          child: CustomPaint(painter: _PiecePainter(piece)))),
                ),
              ),
            ),
          ),
        );
      })),
    ],
  ]));

  Widget _board(double side) => SizedBox(key: _boardKey, width: side, height: side,
    child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _BoardPainter(
        _game.board, _dragPiece, _row, _column, _valid))),
      if (_game.over) Positioned.fill(child: Container(
        color: const Color(0xEE12172A),
        child: Center(child: Padding(padding: const EdgeInsets.all(16), child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.extension_rounded, size: 42, color: Color(0xFFFFB95D)),
            const SizedBox(height: 12),
            const Text('Game Over', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Final score: ${_game.score}', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: () => _reset(newGame: true),
              icon: const Icon(Icons.play_arrow_rounded), label: const Text('Play Again')),
          ]),
        ))),
      )),
    ])),
  );

  @override
  Widget build(BuildContext context) {
    final piece = _dragPiece;
    return Scaffold(
      backgroundColor: const Color(0xFF101527),
      appBar: AppBar(backgroundColor: const Color(0xFF101527),
        title: const Text('Block Bloom', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [IconButton(tooltip: 'How to play', icon: const Icon(Icons.help_outline_rounded),
          onPressed: () => showDialog<void>(context: context, builder: (context) => AlertDialog(
            scrollable: true,
            title: const Text('Make room to bloom'),
            content: const Text('Drag shapes onto empty cells. Fill a row or column to clear it. '
                'Clear several lines together for extra points, and clear lines on consecutive moves for combos.\n\n'
                'Each cell scores 10 points. Each line scores 100, plus multi-line and combo bonuses. '
                'Use all three shapes to get a new set. Shapes cannot rotate.\n\n'
                'Restart replays the same opening. New Game starts a fresh sequence. '
                'Your best score stays for this app session.'),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Let’s play'))],
          )))],
      ),
      body: SafeArea(child: Stack(key: _surfaceKey, clipBehavior: Clip.none, children: [
        Positioned.fill(child: DecoratedBox(
          decoration: const BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF101527), Color(0xFF1B2040)],
          )),
          child: Padding(padding: const EdgeInsets.all(12),
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 660),
              child: LayoutBuilder(builder: (context, box) {
                final scale = min(1.0, box.maxHeight / 430);
                final gap = 10 * scale;
                return Column(children: [
                  SizedBox(height: 60 * scale, child: FittedBox(fit: BoxFit.scaleDown,
                    child: SizedBox(width: min(430.0, box.maxWidth), height: 60,
                      child: Row(children: [
                        _score('SCORE', _game.score, const Color(0xFFB5ADFF)),
                        _score('BEST', BlockGame.highScore, const Color(0xFFFFD080)),
                        _score('COMBO', _game.combo, const Color(0xFF76E8CA)),
                      ])),
                  )),
                  SizedBox(height: gap),
                  Expanded(child: LayoutBuilder(builder: (context, space) => Center(
                    child: _board(max(0.0, min(space.maxWidth, space.maxHeight))),
                  ))),
                  SizedBox(height: gap),
                  SizedBox(height: 26 * scale, child: Center(child: Semantics(liveRegion: true,
                    child: Text(_game.over ? 'No remaining shapes fit' : _message ?? 'Drag a shape onto the board',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFB6C0DB), fontSize: 13)),
                  ))),
                  _tray(112 * scale),
                  SizedBox(height: gap),
                  SizedBox(height: 40 * scale, child: Row(children: [
                    Expanded(child: FilledButton.icon(onPressed: () => _reset(newGame: true),
                      icon: const Icon(Icons.add_rounded, size: 18), label: const Text('New Game'))),
                    const SizedBox(width: 10),
                    Expanded(child: OutlinedButton.icon(onPressed: _reset,
                      icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('Restart'))),
                  ])),
                ]);
              }),
            )),
          ),
        )),
        if (piece != null && _preview != null) Positioned(
          left: _preview!.dx, top: _preview!.dy,
          width: piece.width * _dragCell, height: piece.height * _dragCell,
          child: IgnorePointer(child: Opacity(opacity: .9, child: CustomPaint(
            painter: _PiecePainter(piece, outline: _valid ? const Color(0xFF7DFFBA) : const Color(0xFFFF727D)),
          ))),
        ),
      ])),
    );
  }
}

void _tile(Canvas canvas, Rect rect, Color color, {Color? outline}) {
  final radius = Radius.circular(rect.width * .17);
  final rounded = RRect.fromRectAndRadius(rect, radius);
  final paint = Paint()..shader = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color.lerp(color, Colors.white, .12)!, color, Color.lerp(color, Colors.black, .15)!],
  ).createShader(rect);
  canvas.drawRRect(rounded, paint);
  paint.shader = null;
  paint..color = outline ?? Colors.white.withValues(alpha: .16)
    ..style = PaintingStyle.stroke..strokeWidth = outline == null ? 1 : 2;
  canvas.drawRRect(rounded.deflate(.7), paint);
}

class _PiecePainter extends CustomPainter {
  const _PiecePainter(this.piece, {this.outline});
  final BlockPiece piece;
  final Color? outline;
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / piece.width;
    if (cell <= 0) return;
    for (final p in piece.cells) {
      _tile(canvas, Rect.fromLTWH(p.x * cell, p.y * cell, cell, cell).deflate(cell * .055),
        _blockColors[piece.color - 1], outline: outline);
    }
  }
  @override
  bool shouldRepaint(covariant _PiecePainter old) => old.piece != piece || old.outline != outline;
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.board, this.piece, this.row, this.column, this.valid);
  final List<List<int>> board;
  final BlockPiece? piece;
  final int? row, column;
  final bool valid;
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    if (cell <= 0) return;
    canvas.drawColor(const Color(0xFF0B1021), BlendMode.src);
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(cell * .055);
        if (board[r][c] == 0) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(cell * .14)),
            Paint()..color = const Color(0xFF222B46));
        } else {
          _tile(canvas, rect, _blockColors[board[r][c] - 1]);
        }
      }
    }
    if (piece != null && row != null && column != null) {
      final color = valid ? const Color(0xFF7DFFBA) : const Color(0xFFFF727D);
      for (final p in piece!.cells) {
        final r = row! + p.y, c = column! + p.x;
        if (r < 0 || r >= 8 || c < 0 || c >= 8) continue;
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(cell * .055);
        _tile(canvas, rect, color.withValues(alpha: .65), outline: color);
      }
    }
  }
  @override
  bool shouldRepaint(covariant _BoardPainter old) => true;
}
