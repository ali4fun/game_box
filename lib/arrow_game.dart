enum ArrowDirection { up, right, down, left }

const arrowSteps = [(-1, 0), (0, 1), (1, 0), (0, -1)];

// Every level fills the 6×6 board and has a known escape order.
// Dependency depth and blocker count increase; available starting exits decrease.
const arrowLevels = <List<String>>[
  ['<^^^^>', '<^^^^>', '<<^^>>', '<<vv>>', '<vvvv>', '<vvvvv'],
  ['^^^^^^', '<^^^>>', '<^^^>>', '<<vv>>', '<<vv>>', 'vvvvvv'],
  ['<^^^^^', '<<<^>>', '<<<^>>', '<<<vv>', '<vvv>>', 'vvvvv>'],
  ['<^^^^>', '<>^^>>', '<<^>>>', '<<v>>>', '<vvvv>', 'vvvvvv'],
  ['<^^^^>', '<^^^^>', '<v^^>>', '<<<>>>', '<v>vv>', 'vvvvv>'],
  ['^^^^^^', '<^^<v>', '<<<>>>', '<<v>>>', '<<vv>>', 'vvvvv>'],
  ['<^^^^>', '<<^^^>', '<<^^>>', '<<<v^>', '<<>vv>', 'v<vvvv'],
  ['^^^^^^', '<^>^>>', '<<<^>>', '^vv>>>', '<<vvv>', 'vvvvvv'],
  ['<^^^^^', '<^>^>>', '<<<^>^', '<<v>>>', '<>vv>>', 'vvvvvv'],
  ['^^^^^>', '<^^^^>', '<<^^>>', '<<vv>^', '<<vvv>', '^vvvvv'],
  ['<^^^^^', '<<^^>>', '<<^^>^', '<<<vv>', '<<<vv>', '>vvvv>'],
  ['<^^^^>', '<^^^>>', 'v<^^v>', '<vvv>>', '<<vvv>', '<>vvv>'],
  ['^^^>^^', '<<<>^v', '<<<>>>', '<<<v>>', '<vvv<>', 'vvvvv>'],
  ['^^^^>^', '<<^^>>', '<<<>>>', '^<vv>>', '^vvv^>', '<vvvv>'],
  ['<^^^<^', '<^^^>^', '<<^>>>', '<<<v>>', '^vvv>>', 'vv<vvv'],
  ['<^^^>>', '<<^^>>', 'v^^^>>', 'v<vv>>', '<vvvv>', '<vvvv<'],
  ['<^^<^<', '<<^^>>', '^<^>>>', '<<<>>>', '<vv>v>', 'vv<vv>'],
  ['^<^>^>', '<^^^^>', '<<^>>>', '<<<>>>', '<vv>>>', '<v<<v^'],
  ['<^^^>>', '<^^>>>', '<<v>>^', '<<vv^v', '<>vvvv', '<<vvvv'],
  ['<^^^^^', 'v^^^^>', 'v^^^^>', '<<^v>>', 'v<vvv>', 'v<>vv>'],
  ['<^<^^^', '<<<^<>', '^<<>>>', 'v<>>>>', '<<<>>>', 'v<<vv>'],
  ['^^^>>>', '<^^<^>', '<^^^v>', '<<<>vv', '<<>v>>', '<vv<>>'],
  ['^^^>>>', '<>^>>>', '<v^^vv', '<<<<>>', '<<vv>v', 'vv<vvv'],
  ['<>^>^^', '<>^^^>', '<<<>>^', '<<vv^v', '<<v>v>', '<vv<v>'],
  ['^>^^^^', '<<<^^^', '<^<^>^', '^v<vv>', '^v>vv>', 'vvvvv>'],
  ['v^^^^^', '<^^^>^', '<<^>>>', '<<v^^^', 'v^v>>>', '<vv<>>'],
  ['^>>^^>', '<<>^>>', '<<^>^^', 'v<vv^>', '<<v<vv', 'vvv<vv'],
  ['v^^^^v', '<<^^>v', '<<>>>>', '<<<>>>', 'v^vvvv', 'v<vv>v'],
  ['^^^^^>', 'v^^^^^', 'vv^^^>', '<v>>>>', 'vvvv>>', '<v<<v<'],
  ['^<<^^^', '^<>^^>', '<v^^^^', 'v<v<^^', '<vv>>>', 'vvvvv<'],
  ['^^^<^^', 'v^<^vv', '<<<>>v', '<vvvv>', '<<>v>>', 'v<<v>v'],
  ['^^<^^v', '<^<^>v', '<<>^>v', '^<<^>>', 'v^v>v>', 'vv<vv>'],
  ['>>^^>>', '<^>^^>', 'v<<^>>', '<<<v^<', '<<<v>>', 'vv>v>v'],
  ['<^^^^<', '<^^>>>', '^^<^^>', '<<<v<^', '<<v<<v', 'v>v>>>'],
  ['<<<^^<', '^^^^^>', '<^^^>>', '>v>>>>', 'vvvv^^', 'vvvv<>'],
  ['<^<^^v', 'v^^^^v', 'v<^>>v', '<<<>>>', '<<v^^>', 'vvv>>v'],
  ['<>>^^>', '<<<>>>', '<^v>^^', 'v^v>>>', '<<<<>v', '<v<<^>'],
  ['^^<>^^', '<^<<^>', '^>^>^>', '<<v<^^', 'v>v>>>', 'vvv<>^'],
  ['^<<^^<', '<^<>>v', '<<>>>>', '<<>vv>', 'v>>vvv', '<^^vv>'],
  ['<^^<<<', '^^^^^^', 'v^^<>>', 'vvv^^v', '<<<<v>', '<<>vv>'],
  ['v<>^>^', '<v>^^^', '<<>^v^', '<>>>>>', 'v<v>>>', '<<<^>>'],
  ['^<<<<v', '>^^^>>', '<<<<<<', '^v^^>v', '<<>^vv', '^vvvvv'],
  ['<>>>^>', '<>>>^^', '<>^^^^', '>^>^^v', 'vv>^v>', 'vv<^>>'],
  ['^>>^>>', '^^<<^^', '<<<<v>', '<<<<<v', '<<<<<<', '>^^>>v'],
  ['v^^vv>', '<<<>>v', '>>^v>v', '<<<<>v', '>>>>>>', '>^^v>>'],
  ['<^^vv>', '>^^>>>', '<^^vv<', '>^^vv^', '>^^vv^', '>^^vv^'],
  ['<^v>v^', '>>>>>>', '>^>>>^', '>^>>>^', '>^>>>^', '^^>^>v'],
  ['<<<<<^', '<^^^^^', '<^^^^<', '>^^^^^', '^^^^^<', 'v^^^^^'],
  ['^>v>vv', '<<v<<<', '<<v<<<', '^^v<vv', '<<v<<<', '^<v<<<'],
  ['<<<v<v', '^v<<<<', '^v<<<<', '^v^<^<', '^<<<<<', '<<^<^<'],
];

class EscapeArrow {
  const EscapeArrow(this.row, this.column, this.direction);
  final int row, column;
  final ArrowDirection direction;
}

class ArrowGame {
  ArrowGame() { load(0); }
  static final completedLevels = <int>{};
  int level = 0, hearts = 3;
  List<EscapeArrow> arrows = [];
  final _history = <({List<EscapeArrow> arrows, int hearts})>[];
  int get size => 6;
  String get difficulty => level < 10 ? 'Easy'
      : level < 25 ? 'Medium' : level < 40 ? 'Hard' : 'Expert';
  bool get complete => arrows.isEmpty;
  bool get over => hearts == 0;
  bool get canUndo => _history.isNotEmpty;
  bool get hasNext => level + 1 < arrowLevels.length;

  void load(int index) {
    if (index < 0 || index >= arrowLevels.length) return;
    level = index;
    hearts = 3;
    _history.clear();
    arrows = [
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++)
          if (arrowLevels[level][r][c] != '.') EscapeArrow(r, c,
            ArrowDirection.values['^>v<'.indexOf(arrowLevels[level][r][c])]),
    ];
  }

  bool canEscape(EscapeArrow arrow) {
    if (!arrows.contains(arrow)) return false;
    final step = arrowSteps[arrow.direction.index];
    var r = arrow.row + step.$1, c = arrow.column + step.$2;
    while (r >= 0 && r < size && c >= 0 && c < size) {
      if (arrows.any((a) => a.row == r && a.column == c)) return false;
      r += step.$1;
      c += step.$2;
    }
    return true;
  }

  void _save() => _history.add((arrows: List.of(arrows), hearts: hearts));

  void miss() {
    if (over || complete) return;
    _save();
    hearts--;
  }

  bool escape(EscapeArrow arrow) {
    if (over || !canEscape(arrow)) return false;
    _save();
    arrows.remove(arrow);
    if (complete) completedLevels.add(level);
    return true;
  }

  void undo() {
    if (!canUndo) return;
    final move = _history.removeLast();
    arrows = move.arrows;
    hearts = move.hearts;
  }

  void next() {
    if (complete && hasNext) load(level + 1);
  }
}
