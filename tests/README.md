# Checks
In Git Bash, from the project folder, run `. tools/env.sh` first, then `"$GODOT" --path . -- --save=build/x --test=NAME`. Always pass `--save`, so your own cat is left alone.

| Name | What it checks |
|---|---|
| `logic` (add `--headless`) | Hatch odds, saving through power cuts, 60 days of care, coins, purchases, postcards, pitch, colours |
| `bots` | A bot plays each game until it ends. `--only=maze,hop` `--runs=2` |
| `monkey` | Random taps, drags, shakes and noise everywhere. `--seed=1 --secs=110` |
| `net` | Two copies meet. Start one with `--name=A`, one with `--name=B` |
| `speed` | Frames a second on every screen |
| `shot` | Plays a written plan and takes pictures; easiest through `tools/shot.sh` |
| `icons`, `appicon` | Draw the item and app icons |

Bots skip hard-to-lose games after 200 game seconds and print "still going". That's expected.
