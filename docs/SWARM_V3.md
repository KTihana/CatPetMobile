# Working in parallel on v3

The brief is `docs/OVERHAUL_V3_BRIEF.md`: read your sections of it word for word. Nobody commits, stashes, checks out or resets. Everything in `docs/SWARM.md` about keeping the game loading, the 8 GB PC, `tools/heavy.sh`, `tools/look.sh`, how props are made and how to judge pictures still holds. The house look: painted gouache, bold #0e0a14 ink, warm light, cool plum shade. Look at `evidence/*.jpg` to see the standard; v3 must be better.

## Who owns what (only the owner edits)
| Helper | Files |
|---|---|
| icons | `tools/make_ui_icons.py`, `assets/icons/ic_*`, `assets/icons/st_*`, `src/ui.gd`; `tools/paint_surfaces.py`, new `tools/paint_art.py`, `tools/catalog/decor3.json`, all posters (old and new) and wallpapers |
| fit | `src/cat.gd`, `src/rig.gd`, `src/poses.gd`, `shaders/cat.gdshader`, `tools/blender/garment.py`, `props_wear.py`, `cat_shape.py`, `tools/build_clothes.sh`, `tools/catalog/wear.json`, `tests/qa_wear.gd` |
| outfits | new `tools/blender/garment3.py`, `props_wear3.py`, `tools/catalog/wear3.json`, `src/screens/wear.gd` |
| cars | new `tools/blender/props_cars.py`, `tools/catalog/cars.json`, `gacha.json` (cars, packs, minis, trophies, medals, plaque, companion star, and the gachapon machine model `gachapon` + `capsule_top`, `capsule_bottom`) |
| tech | new `tools/blender/props_tech.py`, `tools/catalog/tech.json`, `src/live.gd` (moving parts of any prop), and from furn3.json: `clock_gear`, `orrery`, `telescope`, `lamp_edison`, `chair_leather`, `rug_gear` |
| furn | new `tools/blender/props_furn3.py`, `tools/catalog/furn3.json` (all the rest of it), `props_home.py`, `props_room.py` |
| rooms | `src/room.gd`, `src/screens/decorate.gd`, `src/screen.gd`, `src/data.gd`, all shaders except cat/sky, `project.godot`, `tests/qa_room.gd`, balcony shell models in new `props_nook.py` |
| care | `src/pet.gd`, `src/screens/home.gd`, `src/bubble.gd`, `src/life/*`, `src/state.gd`, `src/screens/settings.gd`, `props_food.py`, `tools/catalog/food3.json`, `tests/logic.gd`, `tests/qa_life.gd` |
| fun | new `src/v3/*.gd`, `src/screens/camera.gd`, `friends.gd`, `study.gd`, `src/sparks.gd`, `src/sfx.gd`, new `tests/v3_rules.gd` |
| world | `src/screens/shop.gd`, `town.gd`, new `src/screens/gacha.gd`, `props_town.py`, `tests/qa_world.gd` |
| games | `src/games/*`, `src/game.gd`, `src/screens/games.gd`, `hatch.gd`, `meet.gd`, `src/net.gd`, `props_games.py`, their tests |
| lead | everything else |

Small, careful additions to a file you do not own are fine (Edit tool, right after re-reading the spot). Bigger wishes go in your report.

## Shared agreements
- **Items.** All ids of v3 are fixed in `tools/catalog/*.json`. An item stays out of shops until its model exists (`Data.finished`). `"mesh"` = shares another item's model with its own `paint_<id>.png`. `"only"`: gacha, trophy, badge = never sold and never a random present; rain, night = sold only then. After editing a list: `python tools/curate.py`.
- **Icons of items**: `assets/icons/<id>.png`, made by `--test=make_icons --ids=a,b` (through heavy.sh), then import. The maker of the model makes its icon and looks at it.
- **Levels.** `"top"` = one flat top. `"tiers"` = `[[y, x0, x1, z0, z1], ...]` in model units, one flat place per level, lowest first. Builders fill in measured numbers; `rooms` makes things snap to them.
- **Card packs** (`cat: "card"`) hang on a wall when their saved entry has `"y"` and `"wall": 1`, and stand on a shelf or floor otherwise.
- **Lamps**: item field `"lamp": [colour, radius in metres]`. Saved entry `"on"`: 1 or 0 (default 1). The glow starts at the bulb: builders add `"bulb": [x, y, z]` in model units.
- **Beds and seats**: add the resting place to `Room.BEDS` / `Room.PERCH` in `src/room.gd` (small addition).
- **Rooms**: `State.here()` is the room on screen, `State.all_rooms()` all three, `State.s.where` is room, den or nook. Only code that really means the first room uses `State.s.room`.
- **Events**: call `State.note(what, info)` when something happens; listen to `State.did`. The list of names is above `signal did` in `src/state.gd`. Whoever owns the place where it happens adds the call.
- **Save fields**: all new ones are in `State.new_fields()`. Old v2 saves must keep loading.
- **Feature API** (`fun` writes these as static functions, others may call them as soon as they exist): `Wishes.today() -> Array`, `Tricks`, `Badges.list()`, `Trophies.check(game, score)`, `Stickers`, `Gacha.pull() -> {id, rarity, new}` (rules and odds; `world` makes the machine screen).
- **Money**: coins only. Nothing new costs real money.

- **One heavy job at a time** (`tools/heavy.sh` sees to it): the handheld project is building on this PC as well. Keep one `.glb`, `paint_<id>.png` and `looks.json` entry per item; that project reads them.

## Taste and rights
Everything drawn from scratch. Real car shapes and the names in the brief are wanted, but draw no real brand logos, no studio logos and no traced art: our packs are called "HOT PAWS", house crests are our own animals, the dragon hood is our own design.

## Checking
- One picture per batch, large enough to judge, in `evidence/qa_v3_<topic>_*.png`. Look at every one. Fix what is wrong and look again. Judge like an art director: floating parts, ragged edges, blotches, clipping, dull or muddy colour, unreadable shapes.
- Keep commands under two minutes; long ones in the background. Save folder `--save=build/<yourname>`. The rules test runs with a window: `--path . --resolution 270x480 -- --save=build/<yourname> --test=logic`.
- Aim for the best craft, not the fastest finish. Don't stop with known flaws in your own area. Report at the end: what is done and checked, which boxes of `OVERHAUL_V3_TODO.md` it covers, and honestly what is still weak.
Put wishes for another helper's file in your report, or make the small edit yourself.

## The queue (new, 7:30)
Too many builds ran at once and the PC began to swap. `tools/heavy.sh` is now a real lock. Everything with Blender, a model build or a Godot window goes through it; every other Python preview or painter goes through `bash tools/heavy.sh light <command>`. `build_assets.py`, `still.py`, `paint_surfaces.py` and `make_ui_icons.py` queue by themselves. Waiting is normal: put the command in the background and do code or design work meanwhile. Group ids into one build, use small preview sizes first, never start a second preview while one of yours is waiting, and never build again what has not changed.

**Queue update, 8:06:** the queue is now first come, first served, and imports go first. `build/gate/heavy.txt` shows who has the slot, `build/gate/queue` who is waiting. Keep one turn in the slot under about five minutes: split long lists, leave out runs you no longer need, and stop your own old jobs before you report. Batch your Godot pictures into one start of the game where you can.
