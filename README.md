# Cat Pet for phones

[![Download for Android](https://img.shields.io/badge/Download_for_Android-CatPet.apk-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/KTihana/CatPetMobile/releases/latest/download/CatPet.apk)

> **Install on Android:** Tap the button above on your phone to download `CatPet.apk`, open it when finished, and allow installs from your browser/files app if prompted. It updates v2 and keeps your cat. You can also view all builds on the [Releases page](https://github.com/KTihana/CatPetMobile/releases).

A hand-drawn-looking 3D cat that lives on your phone, with three rooms to decorate, shops, a town, a gachapon machine and four mini games. Free game for Android and iPhone; it also runs on Windows for development. The why and the business side are in [PLAN.md](PLAN.md).

## Play it
- **Windows:** open `dist/CatPet.exe`. The mouse is your finger.
- **Android:** copy `dist/CatPet.apk` to a phone and open it. Android will ask you to allow installs from that source.
- **iPhone:** needs a Mac. Open the project in `build/ios/` with Xcode, pick your team, connect the phone, press Run.

`dist/` and `build/` are made by the export steps below and aren't stored in git.

### Keys on Windows
| Key | Stands in for |
|---|---|
| Arrow keys | Peeking round the room; moving in Icy Tower |
| R | Shaking the treat box |
| Space and W | Paw Duel: Space for one player, W for the other |

## Work on it
New here? Read [HANDOFF.md](HANDOFF.md) first. It covers setup, what's finished and what isn't.

## Build it
Open the project in Godot 4.7.2 and use **Project > Export**.

| Preset | Makes | Needs |
|---|---|---|
| Windows | `dist/CatPet.exe` | Godot's export templates |
| Android dev | `dist/CatPet-dev.apk`, for your own phone | Android SDK and a JDK, set in Godot's Editor Settings |
| iOS | An Xcode project in `build/ios/` | A Mac to build it |
| Android | `build/unsigned.apk`, which `tools/sign_android.py` signs for release | The release key in `keys/`, which is never in git |

## Find your way
| Folder | What |
|---|---|
| `src/` | The game. `src/screens/` one file per screen, `src/games/` one file per mini game, `src/life/` care scenes, `src/v3/` wishes, tricks, surprises, badges, gachapon and scrapbook |
| `shaders/` | The cel shading |
| `assets/` | Models, music, sounds and icons, all generated from the recipes in `tools/` |
| `tools/blender/` | The models: sculpted in Python, unwrapped in Blender, then painted |
| `tools/catalog/` | Every item's name, price and style. `python tools/curate.py` puts them in the game |
| `docs/` | The tester's version 3 brief and working notes. [WEAR_V3.md](docs/WEAR_V3.md) explains how clothes fit |
| `tests/` | Automatic checks; see `tests/README.md` |
| `evidence/` | Pictures from the running game |

## Add a mini game
Make `src/games/NAME.gd` that extends `Game`, fill in `build`, `play` and `bot`, and add a line to the list in `src/screens/games.gd`.

## Credits
Font: Lilita One, SIL Open Font License (`assets/fonts/OFL.txt`). Engine: Godot, MIT licence. Weather: Open-Meteo, CC BY 4.0. Models and paint are original, made by the recipes in `tools/blender/`. Music and sounds come from the original Cat Pet recipes.
