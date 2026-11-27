# Gamebox

A collection of 10 classic, arcade, and puzzle games built with Flutter and Dart. Pick a game from one home screen, play solo, or challenge someone on the same device.

## Games

| Game | What to expect |
| --- | --- |
| **Tic Tac Toe** | Play against the computer or a second player, with round scores and highlighted winning lines. |
| **Snake** | Steer around a 20 × 20 board, eat food, and avoid walls and your own tail. |
| **Checkers** | Local two-player English/American checkers with mandatory captures, chained jumps, and kings. |
| **12 Beads** | A two-player strategy game: move along connected points and jump opposing beads to capture them. |
| **Ludo** | Roll the dice and race your tokens home against the computer or with 2–4 local players. |
| **T-Rex Runner** | An endless runner with a dragon character. Jump over obstacles and duck to survive. |
| **Sudoku** | Generated puzzles across Easy, Medium, Hard, and Expert difficulties, with pencil notes and undo. |
| **Block Bloom** | Drag shapes onto the board and complete rows or columns to clear space and score points. |
| **Wayward Arrows** | Clear arrows from a 6 × 6 board by finding unobstructed paths to the edge across 50 levels. |
| **Prism Pop** | A match-3 puzzle with 20 levels, special candies, cascades, hints, and move-limited score targets. |

## Features

- Offline gameplay with no account required.
- A dark Material 3 interface with a responsive game selection grid.
- Touch and mouse interaction, plus keyboard controls in selected games.
- Custom-painted game boards, pieces, and menu icons using Flutter Canvas.
- Local multiplayer in Tic Tac Toe, Checkers, 12 Beads, and Ludo.

Scores and progress are held in memory; they are not saved between app launches. Some game state also resets when leaving its screen.

## Getting started

Install Flutter with a bundled Dart SDK compatible with `^3.8.1`, and configure the development tools for your target platform.

From the project directory, install dependencies and launch the app:

```sh
flutter pub get
flutter run
```

To choose a target device:

```sh
flutter devices
flutter run -d <device-id>
```

The repository includes Android, iOS, web, Windows, macOS, and Linux platform projects. Running or building each target requires its platform toolchain; inclusion here does not imply every platform has been tested.

## Controls

Choose a game from the home screen to begin.

- **Board games:** select a piece or cell, then choose a legal destination or action.
- **Snake:** drag on the board or use the arrow keys to steer. Use the pause button or Space to pause and resume.
- **T-Rex Runner:** tap or press Space to start, jump, or restart. Hold Arrow Down or the on-screen Duck area to duck.
- **Block Bloom:** drag a shape from the tray onto empty cells.
- **Wayward Arrows:** tap an arrow to send it toward the edge; another arrow in its path blocks it.
- **Prism Pop:** tap two neighboring candies or drag one toward a neighbor. Match at least three to score; only valid swaps spend a move. Larger matches create special candies.

## Development

Run the existing tests and static analysis:

```sh
flutter test
flutter analyze
```

The test suite covers Tic Tac Toe widgets and computer moves, Snake logic, and Checkers rules.

### Project structure

```text
lib/
  main.dart             App theme, game selection, and Tic Tac Toe
  computer_player.dart  Tic Tac Toe computer opponent
  *_page.dart           Game screens, input, and rendering
  *_game.dart           Game logic for games with separate models
test/                   Widget and game logic tests
assets/branding/        Master app icon
tools/                  Launcher icon generation script
android/                Android platform project
ios/                    iOS platform project
web/                    Web platform project
windows/                Windows platform project
macos/                  macOS platform project
linux/                  Linux platform project
```

### Launcher icons

To regenerate platform launcher icons from `assets/branding/gamebox-icon.png`, run this command in PowerShell on Windows:

```powershell
./tools/generate-icons.ps1
```
