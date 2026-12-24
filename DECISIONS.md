# Decisions
| Choice | Why |
|---|---|
| Separate project, app id `co.kitty.catpetmobile`, own save folder | The original must stay untouched and both can be installed |
| Godot, live 3D | One project for all three systems; the original art was already 3D recipes |
| 15 extra games are free | "Add this to the pass" was read as this round of work. To put them in Cat Pet Plus instead, check `State.s.plus` in `src/screens/games.gd` |
| New games reuse the 19 existing tunes | They fit, and keep the download small |
| No adverts, coin sales or random boxes | Suits children, and keeps the promise that the cat never punishes you |
| Purchases are simulated | Real ones need store accounts that only the owner can open |
| Private engine copy in `build/godot` | Android settings go there, so the installed Godot isn't changed. It needs a `_sc_` file, a link to the export templates, and Java and SDK paths in its settings |
| Android built without Google's SDK | Its licence needs a person to accept it. The `build/sdk` folder only holds stand-ins. Google Play wants an `.aab` file, and making that does need the real SDK |
| Saves are written to two files in turn | A power cut can spoil one, never both |

## Known limits
- Meet-up on iPhone needs Apple's multicast permission to find friends by itself. "Join by code" is the way round it.
- Android lists the camera, microphone and Wi-Fi as required, so the Play Store would hide the game from devices without them. Changing that needs the `.aab` build.
