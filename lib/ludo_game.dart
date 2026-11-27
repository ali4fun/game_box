import 'dart:math';

class LudoGame {
  final random = Random();
  List<int> players = [0, 2];
  Set<int> computers = {2};
  List<List<int>> tokens = List.generate(4, (_) => List.filled(4, -1));
  int turn = 0, dice = 0, sixes = 0;
  int? winner;
  bool waiting = false;
  String message = 'Roll the dice to start.';
  static const safe = {0, 8, 13, 21, 26, 34, 39, 47};
  int get player => players[turn];
  bool get ai => computers.contains(player);
  void reset(int mode) {
    players = mode < 2 ? [0, 2] : mode == 2 ? [0, 1, 2] : [0, 1, 2, 3];
    computers = mode == 0 ? {2} : <int>{};
    tokens = List.generate(4, (_) => List.filled(4, -1));
    turn = dice = sixes = 0;
    winner = null;
    waiting = false;
    message = 'Roll the dice to start.';
  }
  int track(int p, int progress) => (p * 13 + progress) % 52;
  int destination(int token) => tokens[player][token] < 0 ? 0 : tokens[player][token] + dice;
  List<int> get legal => !waiting || winner != null ? [] : [
    for (var i = 0; i < 4; i++)
      if (tokens[player][i] < 0 ? dice == 6 : tokens[player][i] < 56 && destination(i) <= 56) i,
  ];
  void next() {
    turn = (turn + 1) % players.length;
    sixes = 0;
    waiting = false;
  }
  void roll({int? result}) {
    if (waiting || winner != null) return;
    dice = result ?? random.nextInt(6) + 1;
    sixes = dice == 6 ? sixes + 1 : 0;
    if (sixes == 3) {
      message = 'Three sixes: turn cancelled. Earlier moves stand.';
      next();
      return;
    }
    waiting = true;
    if (legal.isEmpty) {
      message = 'No legal move. ${dice == 6 ? 'Roll again.' : 'Next player.'}';
      waiting = false;
      if (dice != 6) next();
    } else {
      message = 'Choose a highlighted token.';
    }
  }
  int captures(int p, int progress) {
    if (progress > 50 || safe.contains(track(p, progress))) return 0;
    return [for (final other in players) if (other != p)
      for (final step in tokens[other])
        if (step >= 0 && step <= 50 && track(other, step) == track(p, progress)) step].length;
  }
  void move(int token) {
    if (!legal.contains(token)) return;
    final p = player, to = destination(token);
    var captured = false;
    tokens[p][token] = to;
    if (to <= 50 && !safe.contains(track(p, to))) {
      for (final other in players) {
        if (other == p) continue;
        for (var i = 0; i < 4; i++) {
          final step = tokens[other][i];
          if (step >= 0 && step <= 50 && track(other, step) == track(p, to)) {
            tokens[other][i] = -1;
            captured = true;
          }
        }
      }
    }
    waiting = false;
    if (tokens[p].every((step) => step == 56)) {
      winner = p;
      message = 'All four tokens finished!';
    } else if (dice == 6 || captured) {
      message = captured ? 'Capture! Roll again.' : 'Six! Roll again.';
    } else {
      message = 'Next player: roll the dice.';
      next();
    }
  }
  int danger(int p, int step) {
    if (step < 0 || step > 50 || safe.contains(track(p, step))) return 0;
    var threats = 0;
    for (final other in players) {
      if (other == p) continue;
      for (final enemy in tokens[other]) {
        if (enemy < 0 || enemy > 50) continue;
        final distance = (track(p, step) - track(other, enemy) + 52) % 52;
        if (distance >= 1 && distance <= 6 && enemy + distance <= 50) threats++;
      }
    }
    return threats;
  }
  int chooseMove() {
    var best = -100000;
    final choices = <int>[];
    for (final i in legal) {
      final to = destination(i), from = tokens[player][i];
      final score = (to == 56 ? 10000 : 0) + captures(player, to) * 1000
          + (danger(player, from) - danger(player, to)) * 100
          + (from < 0 ? 60 : 0) + to;
      if (score > best) { best = score; choices.clear(); }
      if (score == best) choices.add(i);
    }
    return choices[random.nextInt(choices.length)];
  }
}
