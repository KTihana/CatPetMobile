# Decisions
| Choice | Why |
|---|---|
| Separate project, app id `co.kitty.catpetmobile`, own save folder | The original must stay untouched and both can be installed |
| Godot, live 3D | One project for all three systems; the original art was already 3D recipes |
| Four mini games instead of 30 | The tester's brief: fewer things, done properly |
| Collars, necklaces and scarves are stiff rings, not skinned cloth | They used to bend out of shape on fluffy cats |
| Colour versions share one model | The four house sets, the plum beanie and the rare cars; it keeps the app smaller |
| Reset keeps settings, bought packs and the camera album | They belong to the person, not to the cats |
| Cats speak only in pictures | The three star cats sometimes say a Glagolitic word |
| Old saves keep working | Items that no longer exist are paid back in coins |
| Models are sculpted by Python, not by hand | Every one can be rebuilt and changed; `tools/build_assets.py` makes them |
| Helmets are round, with the cat's own ears coming through | The owner's reading of "helmet with cat ears" |
| Three cats for everyone | The real-money shop is hidden during testing |
| Simpler versions of models take over early (3 pixels) | Cuts about a third of what a full room draws. At 5 pixels, rough edges begin to show |
| Models are stored at full precision | Squeezing them saved only a quarter and could spoil the ink lines |
| No adverts, and nothing random for real money | Suits children, and keeps the promise that the cat never punishes you |
| The gachapon takes only coins earned by playing | The tester asked for it. The odds are shown, a rare find is certain within 20 capsules, and doubles give coins back. Coins must never be sold for real money, or this becomes a paid random box |
| Purchases are simulated | Real ones need store accounts that only the owner can open |
| Private engine copy in `build/godot` | Android settings go there, so the installed Godot isn't changed. It needs a `_sc_` file, a link to the export templates, and Java and SDK paths in its settings |
| Android built without Google's SDK | Its licence needs a person to accept it. The `build/sdk` folder only holds stand-ins. Google Play wants an `.aab` file, and making that does need the real SDK |
| Saves are written to two files in turn | A power cut can spoil one, never both |

## Known limits
- Meet-up on iPhone needs Apple's multicast permission to find friends by itself. "Join by code" is the way round it.
- Android lists the camera and Wi-Fi as required, so the Play Store would hide the game from devices without them. Changing that needs the `.aab` build.
