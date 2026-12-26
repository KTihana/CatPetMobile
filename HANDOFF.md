# Picking up Cat Pet
Cat Pet is a virtual cat for Android and iPhone that looks drawn by hand, with four mini games: Crashy Cats, Icy Tower, Zoomies and Paw Duel. It's playable from start to finish on Windows. Version 2 was tried on a real Android phone, and version 3 fixes what that turned up. **Version 3 itself has not run on a real phone yet**, so that's the best place to begin.

## Set up
1. Install **Godot 4.7.2, standard version** (not the .NET one): https://godotengine.org/download/archive/
2. In Godot choose **Import**, pick `project.godot` in this folder, and wait for the first import to finish. It prepares about 2,000 files, so give it a few minutes. If Godot closes by itself at the end, just open the project again: nothing is lost.
3. Press **F5** to play. The mouse is your finger, arrow keys tilt, R shakes the treat box.

That's enough to change the game. You need the rest only for these jobs:

| To do this | Install |
|---|---|
| Export builds | **Editor > Manage Export Templates**, then download |
| Put it on an Android phone | Android Studio (for the SDK) and JDK 17. Set both paths in **Editor Settings > Export > Android**, then export the **Android dev** preset with **Export With Debug** ticked |
| Put it on an iPhone | A Mac with Xcode. Export the **iOS** preset, open the project, choose your own team |
| Run the test scripts on Windows | Git Bash, which comes with Git for Windows |
| Rebuild models or paint | Python 3 with `pip install -r tools/requirements.txt`, and Blender 5 |
| Rebuild sounds | The same Python, plus ffmpeg |

If the scripts can't find Godot or Python, `tools/env.sh` says how to point them there.

"Cat Pet Dev" installs beside the release app and has its own save.

## Where things are
| Want to change | Look in |
|---|---|
| A screen | `src/screens/` |
| A mini game | `src/games/`, with shared rules in `src/game.gd` |
| How cats look and move | `src/cat.gd`, `src/poses.gd`, `shaders/cat.gdshader` |
| How cats walk, pass each other and choose what to do | `src/pet.gd` |
| Feeding, bathing, pouring | `src/life/` |
| Rooms, lamps, shelves and where things may stand | `src/room.gd` |
| Wishes, tricks, surprises, trophies, badges, gachapon, scrapbook | `src/v3/` |
| Needs, coins, saving, purchases | `src/state.gd` |
| Tilt, shake, camera, vibration | `src/phone.gd` |
| Item names and prices | `tools/catalog/`, then `python tools/curate.py` |
| Props and furniture | `tools/blender/props_*.py`, then `python tools/build_assets.py NAME` |
| Clothes | `tools/blender/garment.py` and `garment3.py`, then `tools/build_clothes.sh`. Read [docs/WEAR_V3.md](docs/WEAR_V3.md) first |
| Interface icons and stickers | `tools/make_ui_icons.py` |
| Posters and wallpapers | `tools/paint_art.py`, `tools/paint_surfaces.py` |
| The cats | `tools/blender/cat_shape.py`, `tools/paint_cats.py`, then `tools/build_cats.sh` |
| Item icons | Run the game with `--test=make_icons`, then import |
| A quick look at a model | `bash tools/look.sh NAME,NAME` puts a picture in `evidence/` |

Read next: [PLAN.md](PLAN.md) for the why and the money, [DECISIONS.md](DECISIONS.md) for choices already made, [tests/README.md](tests/README.md) for the checks.

## Not finished or not proven
1. **Real phones.** Version 3 has only been tried on a PC. Check speed with full shelves and all lamps lit, tilt, shake, camera, vibration, Wi-Fi play, and how Icy Tower, Paw Duel and the tricks feel under a thumb. Both phones need version 3 to duel each other.
2. **Real-money shop.** It's hidden for now, and its payments are pretend. `State.purchase` in `src/state.gd` is where real store payments go. Don't release before this is done.
3. **Google Play** wants an `.aab` file. That needs Godot's Gradle build and the Android SDK.
4. **Weather.** Open-Meteo is free for non-commercial use only. Pay for it or change service before selling.
5. **Rights.** Written permission from whoever designed the eight cats is still needed. The five racing helmets use real drivers' names, numbers and colours, and "Icy Tower" and "Crashy Cats" are names of existing games. Version 3 adds more borrowed names and looks: the four Hogwarts houses, five real car models, the ThinkPad X220t, a vault suit, a black dragon hoodie and the POLYBIUS cabinet. Get permission or change them all before a store release. The names are in `tools/catalog/`.
6. **Difficulty.** Bots checked that the games work, not that they're fun or fair. Play them.
7. **The Glagolitic words** should be checked by someone who reads the script.
8. **App size.** The new art makes the app far bigger than before. Google Play limits how big the first download can be, so check that before a store release.
9. **iPhone visits.** Finding friends automatically needs Apple's multicast permission. "Join by code" is the way round it.

## Keep safe
- **The release key isn't in this package.** The project owner has it. You don't need it for development. An official update must be signed with it.
- Never commit `keys/`, passwords or store logins.
- Pass `--save=build/x` when running tests, or they'll use your own cat's save.
