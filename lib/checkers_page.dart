import 'package:flutter/material.dart';
import 'checkers_game.dart';

class CheckersPage extends StatefulWidget {
  const CheckersPage({super.key});
  @override
  State<CheckersPage> createState() => _CheckersPageState();
}

class _CheckersPageState extends State<CheckersPage> {
  final game = CheckersGame();
  String name(int player) => player == 1 ? 'Red' : 'Teal';
  @override
  Widget build(BuildContext context) {
    final legal = game.legal;
    final targets = legal[game.selected] ?? {};
    final status = game.winner != null
        ? '${name(game.winner!)} wins!'
        : game.forced != null
        ? '${name(game.turn)}: keep jumping'
        : '${name(game.turn)}’s turn';
    final board = Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: GridView.builder(
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 64,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
            ),
            itemBuilder: (context, i) {
              final piece = game.board[i];
              final selected = game.selected == i;
              return Semantics(
                label:
                    'Row ${i ~/ 8 + 1}, column ${i % 8 + 1}, ${piece == 0 ? 'empty' : '${name(piece.sign)} ${piece.abs() == 2 ? 'king' : 'piece'}'}',
                button: true,
                selected: selected,
                child: Material(
                  color: selected
                      ? const Color(0xFF7161A8)
                      : (i ~/ 8 + i % 8).isOdd
                      ? const Color(0xFF30394C)
                      : const Color(0xFFCAD1D8),
                  child: InkWell(
                    key: ValueKey('checker-$i'),
                    onTap: () => setState(() => game.tap(i)),
                    child: Center(
                      child: piece != 0
                          ? FractionallySizedBox(
                              widthFactor: .78,
                              heightFactor: .78,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: piece > 0
                                      ? const Color(0xFFF37F89)
                                      : const Color(0xFF58DDD0),
                                  border: Border.all(
                                    color: selected
                                        ? Colors.white
                                        : Colors.black26,
                                    width: selected ? 3 : 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black38,
                                      offset: Offset(0, 2),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                                child: piece.abs() == 2
                                    ? const FittedBox(
                                        child: Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.star,
                                            color: Color(0xFF202538),
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            )
                          : targets.containsKey(i)
                          ? FractionallySizedBox(
                              widthFactor: .3,
                              heightFactor: .3,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Color(0xFFB8F5BA),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    final info = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            status,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Red: ${game.board.where((p) => p > 0).length}    Teal: ${game.board.where((p) => p < 0).length}',
        ),
        const SizedBox(height: 8),
        Text(
          game.winner != null
              ? 'Start a new game to play again.'
              : legal.values.any((m) => m.values.any((v) => v != null))
              ? 'Capture required • tap a piece, then a dot'
              : 'Tap a piece, then a highlighted square',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: Colors.white60),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => setState(game.reset),
          icon: const Icon(Icons.refresh),
          label: const Text('New game'),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkers'),
        actions: [
          IconButton(
            tooltip: 'Rules',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('How to play'),
                content: const Text(
                  'Two players share this device. Red starts. Move diagonally forward on dark squares. Jump opponents to capture; captures and continuing jumps are compulsory. Reach the far edge to become a king (★) and end your turn. Kings move and jump in both directions. Win when the opponent has no legal move. For a drawn position, agree to start a new game.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth > box.maxHeight
                ? Row(
                    children: [
                      Expanded(child: board),
                      const SizedBox(width: 16),
                      Expanded(child: info),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: board),
                      const SizedBox(height: 12),
                      info,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
