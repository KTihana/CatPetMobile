# Checks
In Git Bash, from the project folder, run `. tools/env.sh` first, then `"$GODOT" --path . -- --save=build/x --test=NAME`. Always pass `--save`, so your own cat is left alone.

| Name | What it checks |
|---|---|
| `logic` (add `--headless`) | Hatch odds, saving through power cuts, 60 days of care, coins, purchases, postcards, friendship, old saves |
| `bots` | A bot plays each game until it ends. `--only=tower,crashy` `--runs=2` |
| `monkey` | Random taps, drags, and shakes everywhere. `--seed=1 --secs=110` |
| `tower_rules` (add `--headless`) | Icy Tower's jump, wall and combo rules, by number |
| `duel_rules` (add `--headless`) | Paw Duel when messages are late or lost |
| `net_duel` | Paw Duel between two copies: start one with `--name=A`, one with `--name=B` |
| `net` | Two copies meet. Start one with `--name=A`, one with `--name=B` |
| `speed` | Frames a second on every screen |
| `shot` | Plays a written plan and takes pictures; easiest through `tools/shot.sh` |
| `make_icons`, `appicon` | Draw the item and app icons |
| `qa_wear`, `qa_room`, `qa_world`, `qa_life`, `qa_games`, `qa_shots` | Pictures for looking at, in `evidence/`. Several also count problems |

With several windows at once, put `bash tools/heavy.sh` in front, so the PC doesn't run out of memory.

Bots skip hard-to-lose games after 200 game seconds and print "still going". That's expected.
