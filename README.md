# Gamebox

## Prism Pop

An offline Classic Match-3 puzzle with 20 levels. Tap two neighboring candies or drag one toward a neighbor. Match 3 or more to score; only valid swaps spend a move. Reach the target before running out of moves. Four in a line creates a stripe that clears its row or column, five creates a color bomb, and an L or T creates a wrapped 3×3 burst. Match specials to activate them; swap a color bomb with a candy to clear that color. Special effects can trigger other specials, and cascades multiply points. Boards with no legal moves remix automatically.

Use Pause, Restart, Hint, or the level picker. Levels unlock after a win; unlocks last for the current app session. All candies are painted with Flutter Canvas, with no added packages or assets. Timed and Collection modes are deferred from this initial Classic version.

A Flutter game collection. Choose Tic Tac Toe or Snake from the home screen.

## Tic Tac Toe

Play on the same device with two players, or use the mode icon beside the title to select Play with system. You play X against the system (O). Switching modes clears the game and scores.

## Snake

Tap Start game, then drag your finger on the board to steer, or press keyboard arrow keys. Eat pink food to grow and score. Hitting a wall or your body ends the round. Use Pause/Resume (or Space on a keyboard); the game also pauses when the app goes into the background. Filling the 20 by 20 board wins. Best score lasts while the Snake screen stays open.

Both games fit mobile portrait and landscape screens without scrolling.

Run with `flutter run`. Validate with `flutter test` and `flutter analyze`.

Regenerate launcher icons on Windows with `./tools/generate-icons.ps1`.


## Checkers

Choose Checkers for a local two-player game. Red starts. Tap a piece and a highlighted destination. Captures and chained jumps are mandatory. Reaching the far edge crowns a king and ends the turn. Kings move and capture diagonally in either direction. A player with no legal moves loses. Use the Rules button for instructions. Draws are agreed by the players; New game resets the board. The game uses English/American movement rules with no extra packages.

