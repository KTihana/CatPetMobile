# Checks
In Git Bash, from the project folder, run `. tools/env.sh` first, then `"$GODOT" --path . -- --save=build/x --test=NAME`. Always pass `--save`, so your own cat is left alone.

| Name | What it checks |
|---|---|
| `logic` (needs a window) | Hatch odds, saving through power cuts, 60 days of care, coins, purchases, postcards, friendship, old saves |
| `bots` | A bot plays each game until it ends. `--only=tower,crashy` `--runs=2` |
| `monkey` | Random taps, drags, and shakes everywhere. `--seed=1 --secs=110` |
| `tower_rules` (add `--headless`) | Icy Tower's jump, wall and combo rules by number, and its controls by simulated touches |
| `duel_rules` (add `--headless`) | Paw Duel's rules, rivals, simulated touches, and two phones with late or lost messages |
| `net_duel` | Paw Duel between two copies: start one with `--name=A`, one with `--name=B` |
| `net` | Two copies meet. Start one with `--name=A`, one with `--name=B` |
| `speed` | Frames a second on every screen |
| `shot` | Plays a written plan and takes pictures; easiest through `tools/shot.sh` |
| `v3_rules` (add `--headless`) | Wishes, tricks, trophies, badges, gachapon and photo ideas by number |
| `v3_smoke` (add `--headless`) | Walks through the version 3 features: does each start, run and end? |
| `v3_load` (add `--headless`) | Every script in `src/` loads |
| `qa_v3` | The seven sheets of the version 3 brief; easiest through `bash tools/qa_v3.sh` |
| `make_icons`, `appicon` | Draw the item and app icons |
| `qa_wear`, `qa_room`, `qa_world`, `qa_life`, `qa_games`, `qa_shots`, `qa_fit`, `qa_wear3`, `qa_cars`, `qa_tech`, `qa_furn`, `qa_icons`, `qa_art`, `v3_fun` | Pictures for looking at, in `evidence/`. Several also count problems |

With several windows at once, put `bash tools/heavy.sh` in front (or `bash tools/heavy.sh light` for runs without a window). Jobs then take turns, and the PC doesn't run out of memory.

Two checks for models: `python tools/strays.py` finds ones with loose far-away points, `python tools/inside_out.py` finds parts that would show as black.

Bots skip hard-to-lose games after 200 game seconds and print "still going". That's expected.

- `v3_grown` (needs a window): the "grew up" card waits for lessons and visitors, and still comes.
- `v3_lod`: how far away models may switch to simpler versions.
- `make_faces`: draws the eight small cat faces from the real cats. Import afterwards.
