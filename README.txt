# Godot 4 Idle Clicker Template

A simple, clean, and ready-to-use foundation for your incremental/clicker games in Godot 4.

## Features
- **Clicking System**: Basic click button with counter.
- **Shop & Upgrades**: Exponential price scaling for upgrades (e.g., +1 to click power).
- **Scene Management**: Separate scenes for the main game and the shop.
- **Mobile Ready**: Configured for portrait mobile screens (1080x1920) with responsive anchors.

## How to use
1. Clone the repository.
2. On a fresh clone (before running headless tests or Web export), import Godot resources first:
   ```bash
   godot --headless --path . --import
   ```
3. Open Godot 4.8 (`project.godot`) and run the game (F5), or run headless QA suites under `tools/test_*_headless.gd`.

## Built with
- **Engine:** Godot 4.8 (Compatibility renderer, Single-threaded Web Export, 540x960 portrait)
- **Language:** GDScript

## License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.