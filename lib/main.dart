import 'package:flutter/material.dart';
import 'computer_player.dart';
import 'snake_page.dart';
import 'checkers_page.dart';
import 'beads_page.dart';
import 'ludo_page.dart';
import 'trex_page.dart';
import 'sudoku_page.dart';
import 'block_page.dart';
import 'arrow_page.dart';
import 'prism_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Gamebox',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF938BFF),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF101321),
    ),
    home: const GameboxPage(),
  );
}

class GameboxPage extends StatelessWidget {
  const GameboxPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Gamebox')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 700 ? 4 : box.maxWidth >= 480 ? 3 : 2;
        return GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _game(context, 'Tic Tac Toe', const Color(0xFF9D98FF), const TicTacToePage()),
            _game(context, 'Snake', const Color(0xFF58DDD0), const SnakePage()),
            _game(context, 'Checkers', const Color(0xFFF37F89), const CheckersPage()),
            _game(context, '12 Beads', const Color(0xFFF1C64E), const BeadsPage()),
            _game(context, 'Ludo', const Color(0xFF5593DF), const LudoPage()),
            _game(context, 'T-Rex Runner', Colors.white70, const TrexPage()),
            _game(context, 'Sudoku', const Color(0xFFB8A5FF), const SudokuPage()),
            _game(context, 'Block Bloom', const Color(0xFF51D6B2), const BlockPage()),
            _game(context, 'Wayward Arrows', const Color(0xFF76C9B3), const ArrowPage()),
            _game(context, 'Prism Pop', const Color(0xFFFA7794), const PrismPage()),
          ],
        );
      }),
    ))),
  );
  Widget _game(BuildContext context, String name, Color color, Widget page) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Expanded(child: Center(child: FittedBox(child: SizedBox(width:96,height:96,
            child:CustomPaint(painter:_GameIconPainter(name,color)))))),
          const SizedBox(height: 12),
          Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        ]),
      ),
    ),
  );
}

class _GameIconPainter extends CustomPainter {
  const _GameIconPainter(this.game,this.accent);
  final String game;
  final Color accent;
  @override
  void paint(Canvas canvas,Size size) {
    canvas.save();
    canvas.scale(size.width/100,size.height/100);
    final paint=Paint()..isAntiAlias=true;
    const red=Color(0xFFF37F89), teal=Color(0xFF58DDD0), ink=Color(0xFF202538);
    void line(Offset a,Offset b,Color color,[double width=3]) {
      canvas.drawLine(a,b,paint..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeWidth=width..color=color);
    }
    void bead(Offset at,double radius,Color color) {
      canvas.drawCircle(at+const Offset(0,2),radius,paint..style=PaintingStyle.fill..color=Colors.black38);
      canvas.drawCircle(at,radius,paint..color=color);
      canvas.drawCircle(at-Offset(radius*.25,radius*.25),radius*.24,paint..color=Colors.white60);
    }
    if(game=='T-Rex Runner') {
      paintRunnerEmoji(canvas, '🐉', const Rect.fromLTWH(8,8,84,78), flip: true);
      line(const Offset(8,86),const Offset(92,86),accent,2);
    } else if(game=='Wayward Arrows') {
      for(final arrow in [(25.0,25.0,0.0,teal),(75.0,25.0,1.0,red),
          (25.0,75.0,3.0,accent),(75.0,75.0,2.0,const Color(0xFFF1C64E))]) {
        canvas.save();
        canvas.translate(arrow.$1,arrow.$2);
        canvas.rotate(arrow.$3*1.57079632679);
        line(const Offset(0,14),const Offset(0,-14),arrow.$4,5);
        line(const Offset(-9,-4),const Offset(0,-14),arrow.$4,5);
        line(const Offset(0,-14),const Offset(9,-4),arrow.$4,5);
        canvas.restore();
      }
    } else if(game=='Prism Pop') {
      for(final candy in [(24.0,24.0,red),(73.0,24.0,teal),
          (24.0,73.0,const Color(0xFFF1C64E)),(73.0,73.0,const Color(0xFF9D98FF))]) {
        canvas.save();
        canvas.translate(candy.$1,candy.$2);
        if(candy.$3==teal) canvas.rotate(.78539816339);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-17,-17,34,34),
          Radius.circular(candy.$3==teal ? 5 : 11)),paint..style=PaintingStyle.fill..color=candy.$3);
        canvas.drawOval(const Rect.fromLTWH(-10,-11,14,7),paint..color=Colors.white54);
        canvas.restore();
      }
      line(const Offset(61,70),const Offset(85,70),Colors.white70,3);
      line(const Offset(61,79),const Offset(85,79),Colors.white70,3);
    } else if(game=='Block Bloom') {
      for(final block in [(0,0,teal),(1,0,teal),(0,1,teal),(2,1,accent),(2,2,accent),(3,2,accent),
          (0,3,red),(1,3,red),(2,3,red)]) {
        final rect=Rect.fromLTWH(7+block.$1*22.0,7+block.$2*22.0,19,19);
        canvas.drawRRect(RRect.fromRectAndRadius(rect,const Radius.circular(4)),
          paint..style=PaintingStyle.fill..color=block.$3);
      }
    } else if(game=='Sudoku') {
      for(var i=0;i<=9;i++) {
        final at=5+i*10.0;
        line(Offset(at,5),Offset(at,95),accent,i%3==0 ? 2.5 : .6);
        line(Offset(5,at),Offset(95,at),accent,i%3==0 ? 2.5 : .6);
      }
      final label=TextPainter(
        text:TextSpan(text:'1  2  3\n4  5  6\n7  8  9',
          style:TextStyle(color:accent,fontSize:19,height:1.55)),
        textDirection:TextDirection.ltr,
      )..layout();
      label.paint(canvas,const Offset(15,5));
      label.dispose();
    } else if(game=='Snake') {
      final body=Path()..moveTo(17,80)..cubicTo(65,85,72,64,45,60)
        ..cubicTo(10,55,15,26,51,29)..cubicTo(70,31,77,43,81,35);
      canvas.drawPath(body,paint..style=PaintingStyle.stroke..strokeWidth=15..strokeCap=StrokeCap.round..color=const Color(0xFF279D83));
      canvas.drawPath(body,paint..strokeWidth=9..color=teal);
      canvas.drawOval(const Rect.fromLTWH(67,19,26,24),paint..style=PaintingStyle.fill..color=const Color(0xFF9DEAC1));
      canvas.drawCircle(const Offset(84,24),4,paint..color=Colors.white);
      canvas.drawCircle(const Offset(85,24),2,paint..color=ink);
      canvas.drawCircle(const Offset(85,37),3.5,paint..color=Colors.white);
      canvas.drawCircle(const Offset(86,37),1.8,paint..color=ink);
      bead(const Offset(25,14),6,red);
    } else if(game=='Checkers') {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(6,6,88,88),const Radius.circular(7)));
      for(var y=0;y<8;y++) {
        for(var x=0;x<8;x++) {
          canvas.drawRect(Rect.fromLTWH(6+x*11.0,6+y*11.0,11,11),paint..style=PaintingStyle.fill..color=(x+y).isOdd ? const Color(0xFF45516B) : const Color(0xFFD7D7CC));
        }
      }
      canvas.restore();
      for(final at in [const Offset(22.5,11.5),const Offset(66.5,33.5),const Offset(44.5,33.5)]) { bead(at,8,red); }
      for(final at in [const Offset(33.5,66.5),const Offset(77.5,66.5),const Offset(55.5,88.5)]) { bead(at,8,teal); }
    } else if(game=='12 Beads') {
      Offset point(int x,int y)=>Offset(12+x*19.0,12+y*19.0);
      for(var i=0;i<5;i++) {
        line(point(0,i),point(4,i),accent,1.8);
        line(point(i,0),point(i,4),accent,1.8);
      }
      line(point(0,0),point(4,4),accent,1.8);
      line(point(4,0),point(0,4),accent,1.8);
      final diamond=[point(2,0),point(4,2),point(2,4),point(0,2),point(2,0)];
      for(var i=1;i<diamond.length;i++) { line(diamond[i-1],diamond[i],accent,1.8); }
      for(var y=0;y<5;y++) {
        for(var x=0;x<5;x++) {
          if(x==2 && y==2) continue;
          bead(point(x,y),5.7,y*5+x<12 ? teal : red);
        }
      }
    } else if(game=='Ludo') {
      canvas.translate(50,50);
      canvas.rotate(-.15);
      final rect=RRect.fromRectAndRadius(const Rect.fromLTWH(-36,-36,72,72),const Radius.circular(15));
      canvas.drawRRect(rect.shift(const Offset(0,5)),paint..style=PaintingStyle.fill..color=accent.withValues(alpha:.6));
      canvas.drawRRect(rect,paint..color=const Color(0xFFF7F4EB));
      for(final at in [const Offset(-19,-19),const Offset(19,-19),Offset.zero,const Offset(-19,19),const Offset(19,19)]) {
        canvas.drawCircle(at,6,paint..color=ink);
      }
    } else {
      for(final n in [36.0,64.0]) {
        line(Offset(n,10),Offset(n,90),accent);
        line(Offset(10,n),Offset(90,n),accent);
      }
      for(final at in [const Offset(21,21),const Offset(50,50),const Offset(79,79)]) {
        line(at-const Offset(7,7),at+const Offset(7,7),accent,4);
        line(at+const Offset(7,-7),at+const Offset(-7,7),accent,4);
      }
      for(final at in [const Offset(79,21),const Offset(21,79)]) {
        canvas.drawCircle(at,9,paint..style=PaintingStyle.stroke..strokeWidth=4..color=teal);
      }
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _GameIconPainter oldDelegate)=>game!=oldDelegate.game || accent!=oldDelegate.accent;
}

class TicTacToePage extends StatefulWidget {
  const TicTacToePage({super.key});
  @override
  State<TicTacToePage> createState() => _TicTacToePageState();
}

class _TicTacToePageState extends State<TicTacToePage> {
  bool _againstSystem = false;
  static const _xColor = Color(0xFF9D98FF);
  static const _oColor = Color(0xFF58DDD0);
  final _board = List<String>.filled(9, '');
  final _scores = {'X': 0, 'O': 0, 'Draws': 0};
  String _turn = 'X';
  String? _winner;
  List<int> _winningCells = [];
  bool get _finished => _winner != null || !_board.contains('');

  void _play(int index) {
    if (_finished || _board[index].isNotEmpty) return;
    setState(() {
      _placeMark(index);
      if (_againstSystem && !_finished && _turn == 'O') {
        final move = chooseComputerMove(_board);
        if (move != null) _placeMark(move);
      }
    });
  }

  void _placeMark(int index) {
    _board[index] = _turn;
    for (final line in winningLines) {
      if (line.every((cell) => _board[cell] == _turn)) {
        _winner = _turn;
        _winningCells = line;
        _scores[_turn] = _scores[_turn]! + 1;
        return;
      }
    }
    if (!_board.contains('')) {
      _scores['Draws'] = _scores['Draws']! + 1;
    } else {
      _turn = _turn == 'X' ? 'O' : 'X';
    }
  }

  void _restart({bool resetScores = false}) {
    setState(() {
      _board.fillRange(0, 9, '');
      _turn = 'X';
      _winner = null;
      _winningCells = [];
      if (resetScores) _scores.updateAll((key, value) => 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = _winner != null
        ? (_againstSystem
              ? (_winner == 'X' ? 'You win!' : 'System wins!')
              : 'Player $_winner wins!')
        : _finished
        ? 'It’s a draw!'
        : (_againstSystem ? 'Your turn • X' : 'Player $_turn’s turn');
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            final compact = landscape || constraints.maxHeight < 740;
            final gap = landscape ? 2.0 : (compact ? 8.0 : 16.0);
            final details = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!compact) ...[
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sports_esports_outlined, color: _xColor),
                      SizedBox(width: 8),
                      Text(
                        'GAMEBOX',
                        style: TextStyle(
                          letterSpacing: 4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: gap),
                ],
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Tic Tac Toe',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: compact ? 26 : 38,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                    ),
                    PopupMenuButton<bool>(
                      key: const ValueKey('game-mode'),
                      tooltip: 'Game mode',
                      icon: Icon(
                        _againstSystem
                            ? Icons.smart_toy_outlined
                            : Icons.people_outline,
                      ),
                      initialValue: _againstSystem,
                      onSelected: (value) {
                        if (value == _againstSystem) return;
                        _againstSystem = value;
                        _restart(resetScores: true);
                      },
                      itemBuilder: (context) => [
                        CheckedPopupMenuItem(
                          value: false,
                          checked: !_againstSystem,
                          child: const Text('Two players'),
                        ),
                        CheckedPopupMenuItem(
                          value: true,
                          checked: _againstSystem,
                          child: const Text('Play with system'),
                        ),
                      ],
                    ),
                  ],
                ),
                if (!compact) ...[
                  const SizedBox(height: 8),
                  Text(
                    _againstSystem
                        ? 'You are X. System is O.'
                        : 'Two players. One board. Your move.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60),
                  ),
                ],
                SizedBox(height: gap),
                Row(
                  children: [
                    _score('X', _xColor, compact: compact),
                    const SizedBox(width: 8),
                    _score('Draws', Colors.white60, compact: compact),
                    const SizedBox(width: 8),
                    _score('O', _oColor, compact: compact),
                  ],
                ),
                SizedBox(height: gap),
                Semantics(
                  liveRegion: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: compact ? 18 : 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 6),
                  Text(
                    _finished
                        ? 'Play another round to keep the rivalry going.'
                        : 'Get three in a row to win.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ],
            );
            final controls = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: _restart,
                  icon: const Icon(Icons.refresh),
                  label: Text(_finished ? 'Next round' : 'Restart round'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7269F6),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _restart(resetScores: true),
                  child: const Text('Reset scores'),
                ),
                if (!compact)
                  Text(
                    _againstSystem
                        ? 'You start each round • System plays O'
                        : 'Pass the device • X starts each round',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
              ],
            );
            return Padding(
              padding: EdgeInsets.all(compact ? 12 : 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: landscape ? 900 : 440),
                  child: landscape
                      ? Row(
                          children: [
                            Expanded(child: Center(child: _buildBoard())),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  details,
                                  SizedBox(height: gap),
                                  controls,
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            details,
                            SizedBox(height: gap),
                            Expanded(child: Center(child: _buildBoard())),
                            SizedBox(height: gap),
                            controls,
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBoard() => AspectRatio(
    aspectRatio: 1,
    child: GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: 9,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final mark = _board[index];
        final color = mark == 'O' ? _oColor : _xColor;
        final winning = _winningCells.contains(index);
        return Semantics(
          label:
              'Row ${index ~/ 3 + 1}, column ${index % 3 + 1}, ${mark.isEmpty ? 'empty' : mark}',
          child: FilledButton(
            key: ValueKey('cell-$index'),
            onPressed: !_finished && mark.isEmpty ? () => _play(index) : null,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: const Color(0xFF202538),
              disabledBackgroundColor: winning
                  ? color.withValues(alpha: 0.22)
                  : const Color(0xFF202538),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: winning ? color : Colors.white.withValues(alpha: 0.04),
                  width: 2,
                ),
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                mark,
                key: ValueKey(mark),
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
  Widget _score(String player, Color color, {bool compact = false}) {
    final active = !_finished && _turn == player;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: compact ? 4 : 14),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.12)
              : const Color(0xFF191D2D),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? color : Colors.transparent),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                player == 'Draws'
                    ? player
                    : (_againstSystem
                          ? (player == 'X' ? 'You (X)' : 'System (O)')
                          : 'Player $player'),
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${_scores[player]}',
              key: ValueKey('score-$player'),
              style: TextStyle(
                fontSize: compact ? 22 : 28,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
