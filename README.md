# Cat Pet for phones
A cel-shaded cat that lives on your phone. Free game for Android and iPhone; it also runs on Windows for development. The why and the business side are in [PLAN.md](PLAN.md).

## Play it
- **Windows:** open `dist/CatPet.exe`. The mouse is your finger.
- **Android:** copy `dist/CatPet.apk` to a phone and open it. Android will ask you to allow installs from that source.
- **iPhone:** needs a Mac. Open the project in `build/ios/` with Xcode, pick your team, connect the phone, press Run.

`dist/` and `build/` are made by the export steps below and aren't stored in git.

### Keys on Windows
| Key | Stands in for |
|---|---|
| Arrow keys | Tilting |
| R | Shaking or swinging |
| V | Voice |
| C | Clapping, while the microphone is on |
| Paw Duel | Space and Down for one player, W and S for the other |

## Build it again
Paths are set in `tools/env.sh`. The Android step expects the private engine copy in `build/godot` (see DECISIONS.md).

    . tools/env.sh
    "$GODOT" --headless --import
    "$GODOT" --headless --path . --export-release Windows dist/CatPet.exe
    build/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release Android build/unsigned.apk
    "$PY" tools/sign_android.py
    "$GODOT" --headless --path . --export-release iOS build/ios/CatPet.ipa

**Back up the `keys/` folder.** It holds the Android signing key and password and is not in git. Without it you can't update an installed copy.

## Find your way
| Folder | What |
|---|---|
| `src/` | The game. `src/screens/` one file per screen, `src/games/` one file per mini game |
| `shaders/` | The cel shading |
| `assets/` | Models, music, sounds and icons, all generated from the recipes in `tools/` |
| `tests/` | Automatic checks; see `tests/README.md` |
| `evidence/` | Pictures from the running game |

## Add a mini game
Make `src/games/NAME.gd` that extends `Game`, fill in `build`, `play` and `bot`, and add a line to the list in `src/screens/games.gd`.

## Credits
Font: Lilita One, SIL Open Font License (`assets/fonts/OFL.txt`). Engine: Godot, MIT licence. Weather: Open-Meteo, CC BY 4.0. Art, music and sounds come from the original Cat Pet recipes.
