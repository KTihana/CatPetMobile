# Cat Pet for phones: the new plan

**In one line:** Cat Pet stops being a €28 gadget and becomes a free iPhone and Android game, drawn in live cel-shaded 3D. It also runs on Windows, for development.

## Why change
| | Handheld | Phone app |
|---|---|---|
| Cost of one more player | about €28.28 in parts, plus assembly and post | €0 |
| Upfront cost | parts, tools, spares | about US$125 in store fees in year one |
| Reaching 1,000 players | about €28,000 in parts | the same as reaching one |
| Fixing a bug | re-flash each unit by hand | one update |
| Also needed | battery safety, shipping, returns | store review, privacy forms |

The original project stays as it is, in its own folder. Nothing here changes it.

## What the hardware was holding back
| Old limit | What it forced | Now |
|---|---|---|
| 240×240 screen, 256 colours | 3D cats flattened into tiny pictures | The same 3D cats drawn live, at full screen sharpness |
| 4 MB of storage | 1,452 fixed frames shared by all cats | Poses calculated as you play, blending smoothly, looking where you touch |
| Three buttons | Menus, hints, letter-by-letter typing | Touch: stroke, drag, flick, tap. A real keyboard for names |
| One small speaker, simple tones | Beeps | Stereo music with softer instruments, same tunes |
| Fixed furniture slots | One bed, two plants | Place furniture anywhere, turn it, own many |
| Radio only between units | Friends had to buy a unit | Postcard codes to anyone, live visits on the same Wi-Fi |
| One paw per device in Paw Duel | Two units needed | Two players share one phone |

A **Retro pixels** switch in Settings keeps the old chunky look for people who like it.

## Made for a phone, not squeezed onto one
| Phone feature | How the game uses it | On Windows |
|---|---|---|
| **Touch** | Stroke along the fur, scrub, drag food and toys, drop furniture where you like, flick to jump | Mouse |
| **Two or more fingers** | Paw Duel and Puck Paws for two on one phone, chords in Beat Paws | Keyboard, one side each |
| **Tilt** | Peek around the room in 3D; steer Snow Slope, Catch Cafe, Star Tower, Marble Maze and Plate Party; look around in Lost and Found | Arrow keys |
| **Shake** | Rattle the treat box and the cat comes running; shake too much and it gets dizzy; Treat Heist and Plush Drop are played by shaking | R key |
| **Swing** | Flick the phone like a rod to cast in Fishing | Hold and let go |
| **Microphone** | Sing or talk and your cat answers in your rhythm and pitch; clap to call it; blow it dry after a bath; shout to flap in Moon Glide; sing to fly in Meow Choir | PC microphone, or the V key |
| **Camera** | Put your cat in your real room and take its photo; Colour Hunt: "show me something red" earns a gift | Webcam if found, or a painted test room |
| **Vibration** | Feel it purr, land, smash and get a bite | None |
| **Clock and weather** | Real day, night and local weather | Same |

Camera and microphone are optional and ask first. Sound and pictures are used on the spot, never sent anywhere, and a photo is saved only when you press the button. Every feature also has a plain touch way to play.

## Carried over
- All 8 cats, 3 ages, personalities, and the quiz and comet opening. Rare cats still come 1 time in 20.
- The 3D source of every cat, hat, sofa, plant, shop and shopkeeper.
- All 15 mini games, redesigned for touch, plus 15 new ones made for a phone (30 in all).
- Every tune, meow and sound recipe, re-recorded at higher quality.
- Needs, grumpiness and the fish cracker. The cat still can't die, leave or get sick.
- Coins, prices, the soft daily limit, day and night, weather, space sky, study mode, town, Glagolitic words and the secret goodbye code.

## Dropped, and why
- **Firmware, wiring, battery, radio link, set-up Wi-Fi page:** no device.
- **Step counting:** phones need a health permission for it. Not worth asking for at launch.
- **Helmets that copied real racing drivers, and names nodding to films:** fine for five friends, a legal risk in a shop. They have new colours and names.

## How it earns
**Free game, one honest unlock, optional theme packs.**

| | Price | What you get |
|---|---|---|
| **Cat Pet** | Free | The whole game: every cat, all 30 games, every item earnable with coins |
| **Cat Pet Plus** | €4.99 once | Two more cats living at home at the same time, and any future Plus extras |
| **Theme packs** (6) | €1.99 each | Every item of one theme at once, instead of saving coins |

**Not doing:** adverts, random boxes, selling coins, energy timers, subscriptions, or reminders that guilt you. The pet suits children, and those would mean ad tracking, stricter family rules and a worse game. It also breaks the promise that your cat never punishes you.

**What a sale leaves** (€4.99, assuming 25% VAT and a 15% store fee): 4.99 ÷ 1.25 × 0.85 = **about €3.39**. A €1.99 pack leaves about €1.35.

| Yearly cost | Amount | Plus sales to cover it |
|---|---|---|
| Apple developer account | US$99 | about 28 |
| Google developer account | US$25, once | about 7 |
| Weather | €0, or a paid plan | see below |
| Servers | €0, there are none | 0 |

These are sums, not a forecast. If 2 in 100 players buy Plus (my assumption), covering year one takes roughly 1,750 downloads. Measure the real rate in a soft launch before spending on anything.

**If Plus sells poorly:** try a seasonal pack first, then a €2.99 price. Adverts stay the last resort.

## Before it can be sold
1. **Rights.** Get written permission from whoever designed the eight cats, with an agreed share. This matters most.
2. **Weather.** The free Open-Meteo service is for non-commercial use only. Buy its paid plan, or switch to MET Norway, which allows commercial use but needs a person to accept its terms and a contact address. Until then the game can ship with real weather off; the space sky replaces it.
3. **Store accounts.** Only you can open these: identity, payment and tax details.
4. **Google's test rule.** New personal accounts need 12 testers opted in for 14 days in a row before release.
5. **A Mac.** Apple's tools only run on one. A rented cloud Mac is enough.
6. **Payments.** The in-game shop is finished and works with test purchases. The real Apple and Google payment add-ons go in once the accounts and products exist.
7. **Age and privacy forms.** The answers are short: no account, no adverts, no tracking, saves stay on the phone; camera and microphone are used only on the device.
8. **The name.** Check "Cat Pet" for clashes; it's very generic. Have a second name ready.

## How it's built
- **Godot 4.7**, one project for iPhone, Android and Windows. Free, with no royalties.
- `tools/` turns the original Blender recipes into 3D models, and the original note tables into music.
- `src/` is the game. `src/games/` holds the 30 mini games. `shaders/` draws the cel shading.
- Portrait first. On Windows the mouse is the finger, plus keyboard shortcuts.
- Speed target: 60 frames a second on a mid-range phone from 2021 or later.

## After this version
| Step | Done when |
|---|---|
| 1. Try it on real phones | 60 fps, comfortable text, no overheating after 20 minutes |
| 2. Store accounts, payments, weather decision | A test purchase works on each store |
| 3. Closed test | 12 or more people for 14 days |
| 4. Soft launch in one country | Day-1 and day-7 return rates and Plus sales measured |
| 5. Wider launch | Those numbers look healthy |
| Later | Home-screen widget, gentle optional reminders, seasonal packs, Croatian text |
