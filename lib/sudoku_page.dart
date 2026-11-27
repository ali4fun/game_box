import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sudoku_game.dart';

class SudokuPage extends StatefulWidget {
  const SudokuPage({super.key});
  @override
  State<SudokuPage> createState() => _SudokuPageState();
}

class _SudokuPageState extends State<SudokuPage> with WidgetsBindingObserver {
  final _focus = FocusNode();
  final _clock = Stopwatch();
  Timer? _timer;
  SudokuPuzzle? _puzzle;
  SudokuBoard _board = List.generate(9, (_) => List.filled(9, 0));
  List<Set<int>> _notes = List.generate(81, (_) => <int>{});
  final _history = <({SudokuBoard board, List<Set<int>> notes, int cell})>[];
  SudokuDifficulty _difficulty = SudokuDifficulty.easy;
  int _selected = 0, _mistakes = 0, _request = 0;
  bool _loading = true, _pencil = false, _won = false;
  bool _background = false;
  bool? _dark;
  String? _error;

  bool get _over => _won || _mistakes >= 3;
  bool get _playing => !_loading && _puzzle != null && !_over && !_background;
  bool get _editable => _playing &&
      _puzzle!.clues[_selected ~/ 9][_selected % 9] == 0;
  int get _empty => _board.expand((row) => row).where((n) => n == 0).length;
  String _label(SudokuDifficulty d) =>
      d.name[0].toUpperCase() + d.name.substring(1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_clock.isRunning && mounted) setState(() {});
    });
    _newGame();
  }

  Future<void> _newGame() async {
    final request = ++_request;
    final difficulty = _difficulty;
    _clock.stop();
    setState(() { _loading = true; _error = null; });
    try {
      final puzzle = await compute(generateSudoku, difficulty);
      if (!mounted || request != _request) return;
      setState(() { _puzzle = puzzle; _reset(); _loading = false; });
      if (!_background) _clock.start();
      _focus.requestFocus();
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _puzzle = null;
        _error = 'Could not generate a puzzle. Please try New Game.';
      });
    }
  }

  void _reset() {
    _board = copyBoard(_puzzle!.clues);
    _notes = List.generate(81, (_) => <int>{});
    _history.clear();
    _mistakes = 0;
    _won = _pencil = false;
    _selected = 0;
    _clock..stop()..reset();
  }

  void _restart() {
    setState(_reset);
    if (!_background) _clock.start();
    _focus.requestFocus();
  }

  void _save() => _history.add((
    board: copyBoard(_board),
    notes: [for (final notes in _notes) Set<int>.of(notes)],
    cell: _selected,
  ));

  void _enter(int n, {bool hint = false}) {
    if (!_editable) return;
    final r = _selected ~/ 9, c = _selected % 9;
    if (_pencil && !hint) {
      if (_board[r][c] != 0) return;
      setState(() {
        _save();
        if (!_notes[_selected].remove(n)) _notes[_selected].add(n);
      });
    } else {
      if (_board[r][c] == n) return;
      setState(() {
        _save();
        _board[r][c] = n;
        _notes[_selected].clear();
        if (n != _puzzle!.solution[r][c]) {
          _mistakes++;
        } else {
          for (var i = 0; i < 81; i++) {
            if (sudokuRelated(_selected, i)) _notes[i].remove(n);
          }
        }
        _won = _empty == 0 && sudokuValid(_board);
        if (_over) _clock.stop();
      });
    }
    _focus.requestFocus();
  }

  void _erase() {
    if (!_editable) return;
    final r = _selected ~/ 9, c = _selected % 9;
    if (_board[r][c] == 0 && _notes[_selected].isEmpty) return;
    setState(() {
      _save();
      _board[r][c] = 0;
      _notes[_selected].clear();
    });
    _focus.requestFocus();
  }

  void _undo() {
    if (!_playing || _history.isEmpty) return;
    setState(() {
      final move = _history.removeLast();
      _board = move.board;
      _notes = move.notes;
      _selected = move.cell;
    });
    _focus.requestFocus();
  }

  void _hint() {
    if (!_playing || _empty == 0) return;
    if (_board[_selected ~/ 9][_selected % 9] != 0) {
      _selected = List.generate(81, (i) => i)
          .firstWhere((i) => _board[i ~/ 9][i % 9] == 0);
    }
    _enter(_puzzle!.solution[_selected ~/ 9][_selected % 9], hint: true);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_playing || !_focus.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    const numpad = [LogicalKeyboardKey.numpad1, LogicalKeyboardKey.numpad2,
      LogicalKeyboardKey.numpad3, LogicalKeyboardKey.numpad4, LogicalKeyboardKey.numpad5,
      LogicalKeyboardKey.numpad6, LogicalKeyboardKey.numpad7, LogicalKeyboardKey.numpad8,
      LogicalKeyboardKey.numpad9];
    final digit = numpad.contains(key) ? numpad.indexOf(key) + 1
        : int.tryParse(event.character ?? key.keyLabel);
    if (digit != null && digit >= 1 && digit <= 9) {
      _enter(digit);
    } else if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
      _erase();
    } else if (key == LogicalKeyboardKey.keyN) {
      setState(() => _pencil = !_pencil);
    } else if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown) {
      var r = _selected ~/ 9, c = _selected % 9;
      if (key == LogicalKeyboardKey.arrowLeft) c = (c + 8) % 9;
      if (key == LogicalKeyboardKey.arrowRight) c = (c + 1) % 9;
      if (key == LogicalKeyboardKey.arrowUp) r = (r + 8) % 9;
      if (key == LogicalKeyboardKey.arrowDown) r = (r + 1) % 9;
      setState(() => _selected = r * 9 + c);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _background = state != AppLifecycleState.resumed);
    if (_playing) { _clock.start(); } else { _clock.stop(); }
  }

  @override
  void dispose() {
    _request++;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _clock.stop();
    _focus.dispose();
    super.dispose();
  }

  Widget _grid(ColorScheme colors) => AspectRatio(
    aspectRatio: 1,
    child: Container(
      decoration: BoxDecoration(border: Border.all(color: colors.onSurface, width: 2)),
      child: LayoutBuilder(builder: (context, box) => GridView.builder(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 81,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 9),
        itemBuilder: (context, i) {
          final r = i ~/ 9, c = i % 9, n = _board[i ~/ 9][i % 9];
          final fixed = _puzzle!.clues[r][c] != 0;
          final selected = i == _selected;
          final match = n != 0 && n == _board[_selected ~/ 9][_selected % 9];
          final related = sudokuRelated(i, _selected);
          final conflict = n != 0 && (
            (!fixed && n != _puzzle!.solution[r][c]) ||
            sudokuConflict(_board, i));
          final size = box.maxWidth / 9;
          return Semantics(
            button: true,
            selected: selected,
            label: 'Row ${r + 1}, column ${c + 1}, '
                '${n == 0 ? 'empty, notes ${_notes[i].join(', ')}' : '$n'}'
                '${fixed ? ', fixed' : ''}${conflict ? ', conflict' : ''}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!_playing) return;
                setState(() => _selected = i);
                _focus.requestFocus();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                foregroundDecoration: selected ? BoxDecoration(
                  border: Border.all(color: colors.primary, width: 2),
                ) : null,
                decoration: BoxDecoration(
                  color: selected ? colors.primaryContainer
                      : conflict ? colors.errorContainer
                      : match ? colors.secondaryContainer
                      : related ? colors.surfaceContainerHighest : colors.surface,
                  border: Border(
                    right: BorderSide(color: colors.onSurface.withValues(alpha: c % 3 == 2 ? .8 : .18),
                        width: c == 8 ? 0 : c % 3 == 2 ? 2 : .5),
                    bottom: BorderSide(color: colors.onSurface.withValues(alpha: r % 3 == 2 ? .8 : .18),
                        width: r == 8 ? 0 : r % 3 == 2 ? 2 : .5),
                  ),
                ),
                child: n != 0 ? Center(child: Text('$n', style: TextStyle(
                  fontSize: size * .53,
                  fontWeight: fixed ? FontWeight.w700 : FontWeight.w400,
                  color: conflict ? colors.error : selected ? colors.onPrimaryContainer
                      : fixed ? colors.onSurface : colors.primary,
                ))) : Padding(
                  padding: const EdgeInsets.all(2),
                  child: GridView.count(
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    children: [for (var digit = 1; digit <= 9; digit++)
                      Center(child: Text(_notes[i].contains(digit) ? '$digit' : '',
                        style: TextStyle(fontSize: size * .23,
                          height: 1, color: selected ? colors.onPrimaryContainer : colors.onSurfaceVariant)))],
                  ),
                ),
              ),
            ),
          );
        },
      )),
    ),
  );

  String get _time {
    final seconds = _clock.elapsed.inSeconds;
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
        '${(seconds % 60).toString().padLeft(2, '0')}';
  }

  void _menuAction(String action, bool dark) {
    if (action.startsWith('difficulty:')) {
      final difficulty = SudokuDifficulty.values[int.parse(action.split(':').last)];
      if (difficulty != _difficulty) {
        setState(() => _difficulty = difficulty);
        _newGame();
      }
    } else {
      switch (action) {
        case 'new': _newGame();
        case 'restart': _restart();
        case 'erase': _erase();
        case 'undo': _undo();
        case 'hint': _hint();
        case 'notes': setState(() => _pencil = !_pencil);
        case 'theme': setState(() => _dark = !dark);
        case 'help':
          showDialog<void>(context: context, builder: (context) => AlertDialog(
            title: const Text('How to play'),
            content: const Text('Fill every row, column and 3×3 box with 1–9. '
                'Tap a cell, then a number. Fixed numbers cannot be edited.\n\n'
                'Use the menu for notes, hints, erase and undo. '
                'Three mistakes end the game. Undo restores moves and notes; '
                'mistakes remain counted.\n\n'
                'Keyboard: 1–9 to enter, arrows to move, Backspace to erase, N for notes.'),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it'))],
          ));
          return;
      }
    }
    _focus.requestFocus();
  }

  Widget _menu(bool dark) => PopupMenuButton<String>(
    tooltip: 'Game menu',
    icon: const Icon(Icons.tune_rounded),
    onSelected: (action) => _menuAction(action, dark),
    itemBuilder: (context) {
      PopupMenuItem<String> action(String value, IconData icon, String label, bool enabled) =>
          PopupMenuItem(value: value, enabled: enabled, child: Row(children: [
            Icon(icon, size: 20), const SizedBox(width: 12), Text(label),
          ]));
      return [
        action('new', Icons.add_rounded, 'New game', !_loading),
        action('restart', Icons.refresh_rounded, 'Restart', !_loading && _puzzle != null),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(enabled: false, height: 32, child: Text('DIFFICULTY')),
        for (final d in SudokuDifficulty.values)
          CheckedPopupMenuItem(value: 'difficulty:${d.index}', enabled: !_loading,
            checked: d == _difficulty, child: Text(_label(d))),
        const PopupMenuDivider(),
        CheckedPopupMenuItem(value: 'notes', checked: _pencil, enabled: _playing,
          child: const Text('Pencil notes')),
        action('erase', Icons.backspace_outlined, 'Erase', _editable),
        action('undo', Icons.undo_rounded, 'Undo', _playing && _history.isNotEmpty),
        action('hint', Icons.lightbulb_outline_rounded, 'Hint', _playing && _empty > 0),
        const PopupMenuDivider(),
        action('theme', dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          dark ? 'Light appearance' : 'Dark appearance', true),
        action('help', Icons.help_outline_rounded, 'How to play', true),
      ];
    },
  );

  Widget _stat(ColorScheme colors, IconData icon, String value, String label, {bool alert = false}) =>
      Expanded(child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outlineVariant.withValues(alpha: .4)),
        ),
        child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: alert ? colors.error : colors.primary),
          const SizedBox(width: 4),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
            color: alert ? colors.error : colors.onSurface)),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant)),
        ])),
      ));

  Widget _keypad(ColorScheme colors, double height) => SizedBox(
    height: height,
    child: Column(children: [
      for (var row = 0; row < 3; row++) ...[
        if (row > 0) SizedBox(height: min(6.0, height / 12)),
        Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var n = row * 3 + 1; n <= row * 3 + 3; n++) ...[
            if (n > row * 3 + 1) const SizedBox(width: 6),
            Expanded(child: FilledButton.tonal(
          onPressed: _editable ? () => _enter(n) : null,
          style: FilledButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: _pencil ? colors.tertiaryContainer : colors.primaryContainer,
            foregroundColor: _pencil ? colors.onTertiaryContainer : colors.onPrimaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: SizedBox.expand(child: FittedBox(fit: BoxFit.scaleDown,
            child: Padding(padding: const EdgeInsets.all(3),
              child: Text('$n', style: TextStyle(fontSize: _pencil ? 20 : 25,
                fontWeight: FontWeight.w600))))),
            )),
          ],
        ])),
      ],
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    final theme = ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF7273E8), brightness: dark ? Brightness.dark : Brightness.light));
    final colors = theme.colorScheme;
    final status = _loading ? 'Creating your ${_label(_difficulty).toLowerCase()} puzzle…'
        : _error ?? (_won ? 'Beautifully solved!  ·  $_time'
        : _mistakes >= 3 ? 'Game over · Open the menu to play again'
        : _pencil ? 'Pencil notes on · Tap numbers to add candidates'
        : 'Find your next number');
    return Theme(data: theme, child: Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Sudoku', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.8)),
          Text('${_label(_difficulty).toUpperCase()}${_pencil ? '  ·  PENCIL MODE' : ''}',
            style: TextStyle(fontSize: 10, letterSpacing: 1.8, color: colors.primary,
              fontWeight: FontWeight.w600)),
        ]),
        actions: [_menu(dark), const SizedBox(width: 8)],
      ),
      body: SafeArea(child: Focus(
        focusNode: _focus, autofocus: true, onKeyEvent: _key,
        child: Container(
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [colors.surface, Color.alphaBlend(colors.primary.withValues(alpha: .06), colors.surface)],
          )),
          child: Padding(padding: const EdgeInsets.all(8),
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900),
              child: LayoutBuilder(builder: (context, box) {
                final scale = min(1.0, box.maxHeight / 360);
                final gap = min(20.0, max(6.0, box.maxHeight * .015)) * scale;
                final statsHeight = 42 * scale;
                final keyHeight = min(156.0, max(108.0, box.maxHeight * .2)) * scale;
                final showStatus = _loading || _error != null || _over || _pencil;
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(height: statsHeight, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _stat(colors, Icons.timer_outlined, _loading ? '—' : _time, ''),
                    const SizedBox(width: 6),
                    _stat(colors, Icons.favorite_outline_rounded,
                      _loading ? '—' : '$_mistakes/3', 'mistakes', alert: !_loading && _mistakes > 0),
                    const SizedBox(width: 6),
                    _stat(colors, Icons.grid_view_rounded, _loading ? '—' : '$_empty', 'empty'),
                  ])),
                  Expanded(child: Padding(padding: EdgeInsets.symmetric(vertical: gap),
                    child: LayoutBuilder(builder: (context, space) {
                      final side = max(0.0, min(space.maxWidth, space.maxHeight));
                      return Center(child: Container(width: side, height: side,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: colors.outlineVariant.withValues(alpha: .5)),
                          boxShadow: [BoxShadow(color: colors.primary.withValues(alpha: dark ? .12 : .09),
                            blurRadius: 28, offset: const Offset(0, 10))],
                        ),
                        child: ClipRRect(borderRadius: BorderRadius.circular(10),
                          child: _loading ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                              : _puzzle == null ? const Center(child: Icon(Icons.grid_on_rounded)) : _grid(colors)),
                      ));
                    }),
                  )),
                  if (showStatus)
                    Semantics(liveRegion: true, child: SizedBox(height: 24 * scale,
                      child: Center(child: Text(status, textAlign: TextAlign.center, maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                          color: _over && !_won ? colors.error : colors.onSurfaceVariant))),
                    )),
                  _keypad(colors, keyHeight),
                ]);
              }),
            )),
          ),
        ),
      )),
    ));
  }
}
