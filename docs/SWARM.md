# Working in parallel on the overhaul

Everyone works in this one folder and branch. Nobody commits, stashes, checks out or resets. The brief is `docs/OVERHAUL_BRIEF.md`.

## Who owns which files (only the owner edits them)
- **wear**: `tools/blender/props_wear.py`, `tools/blender/garment.py`, `tools/build_clothes.sh`, `tools/catalog/wear.json`, `src/cat.gd`, `src/rig.gd`, `src/poses.gd`, `src/screens/wear.gd`, `shaders/cat.gdshader`, `tests/qa_wear.gd`
- **room**: `tools/blender/props_home.py`, `props_room.py`, `tools/paint_surfaces.py`, `tools/catalog/home.json`, `src/room.gd`, `src/screens/decorate.gd`, `shaders/surface.gdshader`, `shaft`, `shaders/sky.gdshader`, `tests/qa_room.gd`
- **life**: `props_food.py`, `props_life.py`, `tools/catalog/food.json`, `src/pet.gd`, `src/screens/home.gd`, `src/state.gd`, `src/screens/settings.gd`, `friends.gd`, `camera.gd`, `study.gd`, `src/ui.gd`, `src/sparks.gd`, `tests/logic.gd`, `tests/qa_life.gd`
- **world**: `props_town.py`, `src/screens/shop.gd`, `town.gd`, `tests/qa_world.gd`
- **games**: `props_games.py`, `src/games/*`, `src/game.gd`, `src/screens/games.gd`, `hatch.gd`, `meet.gd`, `splash.gd`, `src/net.gd`, `tests/bots.gd`, `tests/qa_games.gd`
- **lead**: everything else (`prop.py`, `paint.py`, `sdf.py`, `src/data.gd`, `src/screen.gd`, `src/main.gd`, `src/sfx.gd`, `src/phone.gd`, `project.godot`, `tests/qa_shots.gd`, `tests/monkey.gd`, docs, export)
Need a change in a file you do not own? Small additions (a new function at the end, a new optional parameter) are fine with the Edit tool, straight after re-reading the spot. Never rewrite someone else's function; put bigger wishes in your report.

## Keep the game loading at all times
A script that does not parse breaks everyone. Save whole, working files, and check right away. If an error is in a file you do not own, wait a minute and retry: its owner is mid-edit.

## The PC has 8 GB
- Anything with Blender, `tools/build_assets.py`, `tools/build_clothes.sh` or a windowed Godot goes through `bash tools/heavy.sh <command>` (two slots). Import only with `bash tools/heavy.sh import`. `tools/look.sh ids [size] [picture name]` already does both; always give your own picture name.
- Commands under two minutes each: build in groups of about 8. Long builds run in the background.
- Stop only programs you started, by their own process id.

## Making and checking things
- Props: `Prop` in `prop.py`. `part` = melted clay (`hard=False` for anything round, `fine=` for small parts), `sheet` = leaves, cloth, `tube(..., wrap=True)`, `loft` = exact flat solids (discs, boards, plates). A `fn` pattern stays sharp under the brush. Look at `props_home.py` for the house style.
- Look at every picture yourself, large enough to judge, and fix what is wrong: floating parts, ragged edges, blotches, clipping, false shadow, dull colour. Judge it against "seamlessly hand-drawn, black ink, painted, cool indie".
- Evidence pictures: `evidence/qa_<name>.png`. Use a save folder of your own: `--save=build/<yourname>`.
- Original designs only; no logos; no other game's art. Never write personal details anywhere.
- Item ids are fixed by `tools/catalog/*.json`. After editing a list run `python tools/curate.py`.
- Report at the end: what is finished and checked, which boxes of `OVERHAUL_TODO.md` it covers (the lead ticks them), what is still weak.
