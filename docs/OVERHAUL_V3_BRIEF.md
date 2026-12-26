# CAT PET MOBILE — v3 POLISH, BUG-FIX, COLLECTIBLES & ENGAGEMENT OVERHAUL PROMPT

You are continuing work on **CatPetMobile** (Godot 4.7, `gl_compatibility` / GLES3, Android/iOS, 60 fps) on top of the v2 `overhaul/hand-drawn-3d` build.

v2 was a huge visual leap, and we just tested `CatPet.apk` on a real Android phone! Now we are doing **v3: fixing every visual/rigging/animation/shadow glitch found on real hardware, dramatically upgrading UI icons & wearable fit, adding dream collectibles (Hot Wheels, retro/modern PCs, empty display shelves, Fallout & Bee outfits, a Gachapon machine, and unlockable rooms), and making the day-to-day Tamagotchi loop deeply engaging.**

---

## 0. CORE MANDATE: TAKE YOUR TIME, TRACK PROGRESS & DO NOT STOP EARLY

**Same rule as v2: Do NOT rush. Aim for the BEST possible craft.**
1. Create and maintain **`OVERHAUL_V3_TODO.md`** in the project root with a granular checklist of EVERY fix, item, wearable, collectible, and feature below, displaying live **per-phase %** and **Overall Project %** at the top.
2. **Do NOT stop working early:** Keep working methodically through `OVERHAUL_V3_TODO.md`, visually inspecting rendered `qa_v3_*.png` screenshots after every phase and fixing every single flaw you spot. **Do NOT finish until Overall Progress is 100% (or ≥95% with only real-phone-hardware checks remaining)**, all automated tests pass, and a fresh `CatPet.apk` is exported!
3. Keep save compatibility (`src/state.gd` must safely load existing v2 saves).

---

## PHASE 1: CRITICAL FIXES FOUND ON REAL PHONE (TOP PRIORITY!)

### 1A. PRIORITY #1 — Complete Hand-Inked Painterly UI Icon Overhaul (`tools/make_ui_icons.py` + `assets/icons/`)
Right now the UI icons look low-quality and flat (basic PIL circles/rectangles) and clash badly with our gorgeous hand-drawn 3D cats and rooms.
- **Rebuild EVERY UI icon** (4-button bottom dock: Care, Play, Town, Menu; all Care actions: Food, Water, Bath, Play, Sleep, Treat; shop tabs; Coins, Stars, Hearts, Trophies, Badges, Camera, Gachapon, Settings, Back/Pause/Arrows/Close):
  - Render at high resolution (`512×512`, crisp downscale to `256×256` with mipmaps) in the **exact same "3D-but-hand-drawn" aesthetic as the cats**: bold `#0e0a14` ink contours, layered multi-part silhouettes, directional gouache brushwork shading, warm cream highlights, cool plum shadows, and tiny crisp specular glints.
  - Every icon must be instantly recognizable at thumb size on a phone screen and feel like it was hand-drawn by the same artist who painted the cats.

### 1B. Fix Weird Blinking (`src/cat.gd` + `shaders/cat.gdshader`)
Right now blinking looks weird/glitchy because the eyelid snaps abruptly at a threshold mid-blink.
- **Smooth, Natural Feline Blink:**
  - Animate the upper eyelid sweeping smoothly downward in a gentle **curved arch** over the glossy iris/pupil (with subtle lower-lid rise `~15%` and crisp curved lash line) all the way to full closure — ZERO abrupt switch/pop between "open eye" and "closed arc" states!
  - Use a natural asymmetric blink curve: fast smooth close (`~0.08s`), soft brief hold (`~0.05s`), slightly gentler open (`~0.12s`), and affectionate slow-blinks (`~0.35s` close / `~0.30s` hold / `~0.35s` open).
  - Verify blinking across a 6-frame close-up blink strip (`qa_v3_blink.png`) to prove there is zero popping or weird slicing!

### 1C. Fix ALL Wearable, Collar, Necklace, Wing, Hat & Heart-Glasses Issues (`tools/blender/`, `src/cat.gd`)
Fix EVERY single wearable defect found during phone testing:
1. **Collars & Necklaces — KEEP THEIR SHAPE (Fix Spooks / Fluffy Cat Warping!):**
   - Currently collars and necklaces (especially on fluffy cats like `spooks`) warp terribly because they deform with moving/fluffy neck vertices!
   - **Fix:** Give collars, chokers, and necklaces **rigid-core ring/torus collar geometry** mounted cleanly to the `Neck` / `Chest` pivot (NOT rubber-stretched across soft neck fur!), with exact per-build (`sleek` vs `fluff`) and per-stage (`kitten`, `teen`, `adult`) radius clearances so collars **always keep a crisp, clean circular collar shape** and pendants/bells/chains hang naturally downward via gravity/spring without twisting or sinking into fur!
2. **Wings — Fix Placement (Stop Sitting on the Cat's Ass!):**
   - Currently wings move around awkwardly and sit way too low on the cat's rump/ass!
   - **Fix:** Mount ALL wings (Angel Wings, Bat/Devil Wings, Cyber Wings, Bee Wings) anatomically high on the **upper back / between the shoulder blades** (dedicated `Mount_Wings` bone parented cleanly to upper `Chest` / `Spine_02` — NEVER on `Pelvis` or `Spine_01`!), angled gracefully upward and outward with a clean flush back-root and gentle, restrained breathing/flutter motion so they sit exactly where wings naturally belong on a cat!
3. **Outfits Clipping on Cats:**
   - Audit EVERY body outfit across ALL 3 life stages (`kitten`, `teen`, `adult`) and BOTH builds (`sleek` AND `fluff` — especially fluffy cheek/chest/hip fur like `spooks`!).
   - Increase clean outward shell clearance + apply clean under-garment body/fur masking (or shrink covered torso vertices slightly when wearing a body outfit) so fur NEVER pokes or clips through sweaters, hoodies, cardigans, vests, flannels, or new outfits during walking, sitting, loafing, or curling!
4. **Fix Hats & Redesign Heart Glasses:**
   - Audit every hat's fit, tilt, and ear clearance across all 3 stages and both builds (zero floating, zero ear-slicing, zero broken seams).
   - Completely redesign **Heart Glasses** as sleek, chic, properly curved thin-framed heart-shaped sunglasses with tinted glossy lenses & specular streaks, sitting neatly across the nose bridge with temples resting cleanly toward the ears (matching the bold-ink cel-shaded style!).

### 1D. Fix Shadow Clipping Everywhere (Rooms AND Stores!)
Right now shadows clip through floors, rugs, walls, and store counters/shelves.
- Audit `DirectionalLight3D` `shadow_bias`, `shadow_normal_bias`, and `shadow_opacity` across rooms, stores, and town.
- Disable shadow-casting on thin flat rugs, glass panes, water surfaces, and UI-adjacent overlays where they cause z-fighting or ugly artifacts.
- Fix floor/tabletop contact-shadow offsets (`y + 0.004`, proper depth bias / `render_priority`) so shadows NEVER bleed through store counters, shelves, rugs, or walls!

### 1E. Fix Cat Movement Glitches, Feeding Glitches & Water-Pouring Glitch (`src/pet.gd`, `src/screens/home.gd`)
- **Cat Movement Glitches:** Audit `Pet.tick()` and A* pathing for NaN angles, oscillation when two cats pass each other, sudden pose snaps, and idle `think()` timers interrupting active interactions. Enforce clean state-machine locks during care/feeding/bathing/tricks.
- **Feeding Glitch Fix:** Lock the cat cleanly into the 4-step feeding sequence (approach bowl → sit smoothly → lower head & chew with shrinking food pieces → sit up & lick whiskers) so no competing idle timer or look-at snap causes weird twitching or jerky movement!
- **Water-Pouring Glitch Fix:** Fix the water-pour particle/stream origin so the water stream starts strictly at the **exact spout/lip of the pouring bottle/pitcher** and lands directly inside the bowl's inner basin (NEVER spawning outside the container!).

### 1F. Cat Language Rule (Meows Only + Rare Cat Croatian in Glagolitic!)
- **Cats MUST NOT speak English!** Remove any English speech-bubble text spoken by cats.
- Normal cats communicate strictly through **expressive meows, chirps, purrs, body language, and crisp, unmistakably clear icon-only thought bubbles** (e.g., clear steaming bowl icon for hungry, water droplet for thirsty, bubbly tub for bath, crescent/pillow for sleepy, heart for affection — zero English sentences from cats!).
- **Special Rare Cats** (`luna`, `cosmo`, `commet`) occasionally speak **Croatian written in Glagolitic (`glagoljica`)** (`ⰓⰋⰁⰀ`, `ⰏⰀⰝⰍⰀ`, `ⰐⰅⰁⰑ`, `ⰔⰂⰅⰏⰋⰓ`, etc.) in a special mystical starry bubble!

### 1G. Town & Store Naming + Exterior Fixes (`src/screens/town.gd`, `src/screens/shop.gd`)
- **Home Exterior:** Remove the nonsensical cat flap / cat door from the actual front door, and remove the cat-head-shaped sign with a photo of a cat. Give Home a clean, charming, cozy inked wooden front door & classic house porch!
- **Clear Functional Store Names (NO "Bruno's / Clover's / Pepper's"!):**
  Rename the stores and their exterior signs/headers so players immediately know what each shop sells:
  - **`Furniture`** (home decor, beds, desks, shelves, wallpapers, wall art)
  - **`Clothing`** (outfits, hats, glasses, accessories, wings, F1 helmets)
  - **`Snacks & Toys`** (food, bowls, interactive cat toys, collectibles)
  *(Keep the 3 charming living `Cat3D` shopkeepers inside each store!)*

### 1H. Full Game Reset + Cheat Codes (`src/screens/settings.gd`, `src/state.gd`)
- **Full Restart Button:** Add a clear **"Reset / Start Over"** button in Settings with a 2-step confirmation dialog (*"Start a brand-new game? This resets your cats, rooms, and coins."* → *"Yes, Reset Everything"*) that cleanly wipes the save and launches the twilight comet hatch opening.
- **Cheat Codes Box in Settings:** Rename/highlight **"Cheat Codes"** in Settings with support for:
  - **`motherlode`** (case-insensitive) → immediately grants **`+5,000 coins`** with a joyful coin-burst toast (repeatable unlimited times!).
  - **`getrare`** (case-insensitive) → arms a saved flag (`force_rare = true`) with a starry confirmation toast (*"Starlight aligned! Your next new cat will be rare!"*) that **guarantees a rare cat** (`luna`, `cosmo`, or `commet`) on the next game reset or new cat hatch (and clears the flag once hatched!).
  - Keep `MEOWMONEY` working too as a bonus alias.

### 1I. Mini-Game Control & Logic Fixes (`src/games/tower.gd`, `src/games/duel.gd`)
- **Icy Tower Full-Side Touch Controls (`src/games/tower.gd`):** Make tapping/holding anywhere on the **left half of the screen** move the cat left, and tapping/holding anywhere on the **right half of the screen** move the cat right (with crisp tap/swipe-up or dedicated thumb jump trigger so mobile play feels effortless and snappy — never forcing players to hunt tiny corner buttons!).
- **Paw Duel Clear Rules & Skill Logic (`src/games/duel.gd`):**
  Rewrite Paw Duel into a crystal-clear, super-fun **Red-Hands / Slap-Dodge** game with unmistakable rules:
  - **Clear Roles:** One cat is **Attacker** (paw ready to strike) and one is **Defender** (paw resting on the center pad), shown clearly by a glowing role badge + arrow.
  - **Attacker** taps to **Strike** (or holds briefly to build a subtle fake-out/feint!).
  - **Defender** watches for the crisp **anticipation wind-up + flash telegraph** and taps to **Pull Back / Dodge** right before impact!
  - **Clear Scoring & Turn Swaps:**
    - Clean hit = **+1 point** for Attacker (juicy comic `POW!` + `smug_mischief` face), Attacker keeps turn!
    - Clean dodge = **Blocked!** (`Miss!` + Defender becomes Attacker!).
    - Early flinch (Defender pulls back when Attacker didn't strike) = **Flinch! +1 point** for Attacker!
    - First to **7 points** wins! Show a clean 1-screen visual **"How to Play"** banner at match start.

---

## PHASE 2: DREAM COLLECTIBLES, ICONIC ITEMS, OUTFITS & MORE SHOP VARIETY

Maintain the exact same **high-craft sculpted Blender `.glb` + painterly gouache + bold black ink (`#0e0a14`)** quality on every single new item:

### 2A. Hot Wheels / Iconic Die-Cast Car Collection (BOTH Open AND Carded Blister Packs!)
Sculpt **5 iconic collector cars** in crisp, recognizable, *Auto Modellista*-style cel-shaded 3D (accurate body proportions, inked panel seams, wheels, headlights/taillights, glossy specular bands):
1. **Mazda RX-7 (FD)** (sleek curved coupe, iconic rear wing & pop-up/sleek nose)
2. **Nissan Skyline GT-R (R34)** (boxy aggressive front bumper, signature quad round taillights, rear wing)
3. **Mazda MX-5 Miata (NA)** (compact rounded roadster silhouette with **adorable pop-up headlights**!)
4. **Ferrari F40** (wedge supercar silhouette, louvered rear deck, iconic tall squared rear wing, Ferrari red)
5. **Porsche 959** (wide sculpted arches, integrated flowing rear whale-tail wing, iconic round headlights)
- **TWO buyable / collectible display versions of EACH car (10 items total!):**
  - **Open / Loose Car:** Sits flush on desks, shelves, or floors as a miniature sculpted die-cast model.
  - **Mint-in-Blister-Pack ("Carded"):** The sculpted 3D mini car sealed cleanly inside a glossy translucent plastic blister bubble mounted on an illustrated **collector card back** (bold retro card art + header!) — can be **hung on walls OR displayed upright on empty shelves**!

### 2B. Buyable Empty Display Shelves & Upgraded Wall Art / Wallpapers
- **Empty Display Shelves:** Add buyable **Empty Wall Shelves** (floating wood, skater crate, goth wrought-iron, cutesy scalloped, Y2K chrome) AND **Empty Standing Display Cases / Bookcases** with multiple horizontal shelf tiers (`top_at` supports multi-tier snapping!) so players can freely arrange their Hot Wheels (open & carded), gachapon figurines, mini-game trophies, snow globes, and plants flush on every shelf!
- **Upgraded Wall Art & More Wallpapers:**
  - Redesign all wall art with genuinely cool, detailed hand-inked graphic designs: retro JDM/supercar prints, vinyl album art, botanical illustrations, Japanese wave art, celestial star maps, indie zine cat prints.
  - Double the **Wallpaper** selection across all 4 aesthetics (Y2K chrome grid, iridescent sky, Goth baroque damask, moody dark stripes, Skater exposed brick, concrete + subtle street stencil, Cutesy gingham, floral trellis, ribbon stripe, Cozy mid-century wood paneling, sage botanical).

### 2C. Desks, 3 Iconic Computers, POLYBIUS Arcade & Hero Statement Furniture
Add detailed sculpted **Desks** (warm wood, goth dark oak, skater industrial, cutesy pastel) plus these iconic hero room pieces (all in our bold-ink `#0e0a14` painterly cel-shaded 3D style):
1. **3 Iconic Desk Computer Setups (Placeable Flush on Desks!):**
   - **Vintage IBM PC Setup:** Classic beige horizontal desktop unit (floppy drive slots & badge), chunky boxy **CRT monitor** with glowing retro green/amber pixel-grid screen, chunky coiled-cord mechanical keyboard, and 2-button mouse.
   - **Modern PC Setup:** Sleek wide/dual monitor with cozy wallpaper glow, tempered-glass mid-tower case with subtle internal glow, compact mechanical keyboard, wireless mouse, and desk mat.
   - **ThinkPad X220t Tablet Laptop:** Iconic matte-black boxy ThinkPad chassis, signature **swivel-hinge tablet screen**, classic 7-row keyboard layout, status LEDs, and the unmistakable **bright red TrackPoint nub** in the center of the keyboard!
2. **POLYBIUS Arcade Cabinet (1981 Urban Legend Tribute — Interactive!):**
   - Tall matte-black upright arcade cabinet with a glowing cyan-white **`POLYBIUS`** marquee header, **3 diagonal cyan stripes** on the cabinet sides (plus small white triangle decals), deep dark recessed CRT screen with subtle animated eerie cyan/purple vector-geometry glow, slanted control panel with central black joystick & purple/black buttons, and glowing red coin-return slots!
   - *Bonus interaction:* Tapping the Polybius cabinet in your room opens the Mini-Games menu directly!
3. **Cozy Statement Furniture & Music Pieces:**
   - **Oversized Slouchy Cloud Beanbag Lounger:** Deep, plump wrinkled-cream linen beanbag chair with tucked throw pillows and soft sculpted fabric creases (cats can curl up right inside it!).
   - **Rattan Papasan Chair + Knit Throw + Braided Pouf:** Bent-rattan circular bowl base, huge deeply tufted cream cushion, draped chunky cable-knit fringe throw blanket, and a matching round braided jute floor pouf!
   - **Sculptural S-Curve Wavy White Bookshelf (Empty & Customisable!):** Sleek 5-tier serpentine curved white display shelf with real multi-tier placement slots (`top_at`) so you can arrange Hot Wheels, books, mini-radio, cube lamp, plants, and gachapon figurines on every curve!
   - **Pastel Ice-Blue Stratocaster Electric Guitar:** Sculpted ice-blue electric guitar body, crisp white pickguard, 3 pickups, maple neck/headstock, whammy bar, and colorful guitar picks — displayable on a floor stand or wall mount!

### 2D. Buyable Toggleable Ambient Lamps & `gl_compatibility` Light-Pool System
Make **Lamps & Ambient Lighting** a dedicated, joyful category in the **Furniture** store, and let players **tap any placed lamp in their room to toggle it ON/OFF**!
- **Technical Best Practice for Godot 4 `gl_compatibility` (ZERO Shadow Clipping & 60 FPS!):**
  - Do NOT stack 8+ real `OmniLight3D` nodes (which hit GLES3's 8-lights-per-mesh limit and cause flickering/shadow clipping!).
  - Instead, pass up to **8 active room lamp slots** via global shader uniforms (`lamp_pos[8]`, `lamp_col[8]`, `lamp_rad[8]`) into `toon.gdshaderinc` (`cat.gdshader`, `prop.gdshader`, `surface.gdshader`) and compute **stylized stepped warm/colored toon light pools** directly in the shader (`smoothstep(rad, rad * 0.15, dist)` quantized gently to match cel-shading!), paired with a lightweight **additive soft glow halo billboard** + emissive bulb/shade on each turned-on lamp!
  - At sunset and night, turning on multiple lamps bathes the room, walls, rugs, and your cat in cozy layered pools of warm amber, neon cyan, or candlelit glow with **zero shadow glitches**!
- **Buyable Lamps:**
  1. **Brass Arched Reading Floor Lamp** (slender antique brass stand, angled arm, domed brass shade casting a warm golden pool over your Papasan/beanbag!).
  2. **Bubble / Cube Cloud Desk Lamp** (translucent sculpted bubble-cube glow lamp sitting cleanly on shelves or desks!).
  3. **Glass Mushroom Table Lamp** (chunky retro ribbed dome lamp in warm amber/pastel peach).
  4. **Stained-Glass / Tiffany Lamp** (inked jewel-toned paneled shade casting warm cozy light).
  5. **Steampunk Brass Edison Pipe Lamp** (aged copper/brass pipes, valve knob, glowing warm amber Edison filament bulb).
  6. **Neon Moon / Star Wall Sign** (crisp glowing pastel/cyan wall accent).
  7. **Warm Himalayan Salt Lamp** & **Upgraded Lava Lamp** (blobs strictly inside the glass!).

### 2E. Steampunk Collection (Furniture, Decor & Outfits!)
Add a cohesive, lovingly detailed **Steampunk** mini-collection (aged brass, copper, mahogany wood, stitched leather, inked gears & pressure gauges — matching our bold-ink painterly style):
- **Steampunk Room Decor:** Ornate brass-and-mahogany **gear wall clock** (with slowly rotating sculpted cogs!), **brass Edison pipe lamp**, vintage **brass telescope / celestial orrery** shelf trinket, deep tufted dark-leather armchair, and rich **steampunk blueprint / aged-brass damask wallpapers**.
- **Steampunk Outfits:** Brass-trimmed leather top hat / aviator cap with **detailed copper & brass goggles** (tinted glass lenses + side gears), brown leather/velvet steampunk waistcoat with dangling brass pocket-watch chain, and **clockwork brass mechanical wings** (mounted high on the upper shoulder blades with gently turning gears!).

### 2F. New Iconic Outfits + All 4 Hogwarts Houses + Expanded Clothing & Furniture
Expand **Clothing** and **Furniture** with more high-craft items across all aesthetics, PLUS these iconic, lovingly sculpted outfits (skinned cleanly with zero clipping across all stages & sleek/fluffy builds!):
1. **All 4 Hogwarts Houses Wizard Sets (Cloak + Fringed Striped Scarf + Crinkled Wizard Hat):**
   - Sculpted black wizard robe/cloak with house-colored satin inner lining & crisp crest emblem on the chest, matching chunky fringed striped knit scarf (properly weighted to neck/chest!), and a crinkled crooked black wizard hat with a house-colored ribbon band — available for **ALL 4 HOUSES**:
     - **Gryffindor** (crimson red & gold)
     - **Slytherin** (emerald green & silver)
     - **Ravenclaw** (royal blue & bronze/silver)
     - **Hufflepuff** (warm yellow & charcoal black)
2. **Exact-Reference Bee Outfit + Heart-Tipped Antennae Hood:**
   - Plump black-and-yellow striped fuzzy knit bee tunic with a **white lace ruffled collar**, **4 translucent iridescent veined bee wings** (2 upper + 2 lower, mounted high on the upper shoulder blades!), and a soft yellow plush hood/headband with **two cute black heart-tipped antennae** sitting cleanly between the ears!
3. **Toothless / Night-Fury Black Dragon Hoodie:**
   - Plush matte-black sleeveless dragon hoodie with a sculpted Night-Fury hood featuring big expressive **lime-green dragon eyes**, curved black dragon ear-nubs, and tiny side ear-frills!
4. **Iconic Cat Bread Slice Headpiece ("In-Bread Cat"):**
   - Sculpted whole-wheat toast slice with golden-brown crusty rim, textured bread crumb interior, and clean oval face cutout slipping snugly around the cat's head (hilarious, charming, zero clipping!).
5. **Sleepy Cat-Ear Ribbed Beanies (Cream & Charcoal-Purple):**
   - Chunky ribbed-cuff cat-ear beanies featuring a cute embroidered sleepy **`- ω -`** face, rosy cheek dots, and tiny contrasting ear-heart accents (in both **soft cream** AND **charcoal-purple**!).
6. **Fallout-Style Vault Jumpsuit:**
   - Fitted cobalt-blue utility jumpsuit with crisp bright-yellow collar, sleeve/hem piping, sculpted leather utility belt with pouches, and a bold yellow vault number on the back (e.g. `101` / `76`).
- Plus expand Y2K, Goth/Grunge, Skater, and Cutesy with even more high-craft jackets, hoodies, pleated skirts, varsity jackets, cargo vests, glasses, chains, beds, rugs, plants, and wallpapers!

---

## PHASE 3: ENGAGING GAMEPLAY SYSTEMS (10 CHOSEN FEATURES + EXTRA ROOMS!)

Build these 10 cohesive features cleanly into the Tamagotchi loop so players genuinely love checking in every day:

1. **Daily Cat Cravings & Wishes (Idea #1):** Each day your cat wakes up with 1–2 visual wish cards (e.g., specific snack, visiting Clothing/Furniture, playing Crashy Cats or Icy Tower). Fulfilling a wish awards bonus coins, Bond XP, and a joyful `starry_awe` celebration!
2. **Teachable Cat Tricks (Idea #3):** Unlock tricks as Bond grows (**Sit Pretty, Spin, High-Five, Roll Over, Play Dead**). Teach them through quick fun tap/swipe prompts + a treat; once learned, trigger them from Care/Play or catch your cat proudly performing them on its own!
3. **Random Living-Room Micro-Events (Idea #4):** Occasional cozy surprises: a glowing **butterfly or moth** drifts in through the window for your cat to stalk and bat at; a **neighbor cat** peeks in the window and waves; during rainstorms your cat curls up extra close until you comfort it!
4. **Live Floor-Physics Toys (Idea #6):** Toys you buy are playable live on your actual bedroom floor — flick a yarn ball across the room and watch your cat sprint, slide, and bat it dynamically, or wave the feather wand live with your finger!
5. **Physical 3D Mini-Game Trophies (Idea #7):** Hitting score milestones in **Crashy Cats, Icy Tower, Zoomies, and Paw Duel** awards actual sculpted **3D Trophies & Framed Medals** that you can display on your empty shelves or desks!
6. **Coin-Only Gachapon / Capsule Machine in Town (Idea #8):**
   - Place a gorgeous sculpted, hand-inked **3D Cat Gachapon Machine** right outside the Clothing shop in Town (and accessible via Town).
   - Drop spare coins, crank the handle with satisfying mechanical rattle + bounce animation, pop open a translucent colored capsule, and collect **exclusive miniature shelf figurines, desk trinkets, rare stickers, and special rare-colorway Hot Wheels** (zero real money — pure cozy coin collecting!).
7. **Cozy Photo Challenges & Sticker Scrapbook (Idea #9):** Fun optional Photo Prompts (*"Snap your cat in a Y2K outfit!"*, *"Snap your cat napping!"*, *"Snap two cats together!"*) that reward coins and let you decorate Polaroids with cute hand-inked frames & stickers in your **Cat Diary / Scrapbook**!
8. **Weather & Night-Time Shop Specials (Idea #10):** Rainy days stock cozy **warm cocoa/ramen** at Snacks & Toys and cute **raincoats/umbrellas** at Clothing; nighttime stocks glowing star lamps and rare night trinkets at Furniture!
9. **Unlockable Second Room + Sunlit Balcony / Garden Nook (Idea #11 + Extra Room!):**
   - Let players unlock a **Second Indoor Room** (a cozy Hobby/Study Den perfect for your IBM/Modern/ThinkPad PC desk, Hot Wheels shelves, and trophies!) AND a **Sunlit Balcony / Garden Nook** (outdoor plants, cozy hammock, fairy lights, and a bird feeder where little cel-shaded birds occasionally visit for your cat to chirp at!).
   - Swipe cleanly left/right (or tap a sleek room switcher pill) to move between your unlocked rooms, each with its own saved decor layout and cats!
10. **Milestone Badges & Rare Unlocks (Idea #12):** A clean **Badges / Achievements** tab in the Cat Diary (*Fashion Icon*, *Car Collector*, *Master Decorator*, *Icy Tower Pro*, *Best Friends Forever*, *Gacha Master*) that rewards special flex items (like a tiny floating companion star or golden collector plaque!).

---

## PHASE 4: VISUAL QA VERIFICATION & FINAL ANDROID APK

Add a `--test=qa_v3` mode that renders and saves these mandatory verification sheets, and **visually inspect EVERY SINGLE ONE yourself**, fixing every flaw before finishing:
1. `qa_v3_icons.png` — Full grid of ALL redesigned hand-inked painterly UI icons at actual display size.
2. `qa_v3_blink.png` — 6-frame close-up blink sequence proving smooth curved eyelids with zero popping/glitches.
3. `qa_v3_wearables_fix.png` — Close-ups of: collars & necklaces on **Spooks (fluffy)** keeping crisp circular shape; **Wings** (Angel, Bat, Cyber, Bee, Steampunk Clockwork) sitting high on the upper shoulder blades (NOT the butt!); **Heart Glasses**, **Fallout Vault Outfit**, **Bee Outfit (white lace collar + 4 veined wings + heart-tipped antennae)**, **Toothless Dragon Hoodie**, **Cat Bread Slice**, **Sleepy Cat-Ear Beanies**, **Steampunk Goggles/Waistcoat**, and **all 4 Hogwarts House Wizard Sets** (Gryffindor, Slytherin, Ravenclaw, Hufflepuff), proving zero fur-through-clothes clipping across sleek & fluffy cats.
4. `qa_v3_collectibles.png` — Close-ups of all **5 Hot Wheels** (both **Open** AND **Carded Blister Packs**), **Empty Shelves + S-Curve Wavy White Bookshelf** stocked with cars/trophies, **POLYBIUS Arcade Cabinet**, **Cloud Beanbag**, **Rattan Papasan + Brass Lamp**, **Ice-Blue Stratocaster Guitar**, **Steampunk Gear Clock & Edison Lamp**, and all **3 Desk Computers** (**IBM PC + CRT**, **Modern PC**, **ThinkPad X220t with red TrackPoint**).
5. `qa_v3_rooms_balcony.png` — Main Room (day & cozy **multi-lamp night glow** with buyable lamps toggled ON) + Unlockable **Second Room** + **Sunlit Balcony** (with bird feeder & hammock), verifying zero shadow clipping on floors/rugs/shelves and upgraded wall art & wallpapers.
6. `qa_v3_stores_gacha.png` — Town with fixed **Home exterior** (no cat door on front door, no cat-head photo sign), clear store signs (**Furniture**, **Clothing**, **Snacks & Toys**), **Gachapon Machine** + capsule unboxing, and store interiors with zero shadow clipping.
7. `qa_v3_care_games.png` — Smooth feeding + fixed water-pouring stream (starting strictly from spout into bowl!), icon-only / rare-cat Glagolitic bubbles (no English cat speech!), **Icy Tower** left/right half-screen controls, and **Paw Duel** clear Attacker/Defender rules.

Finally:
- Confirm `OVERHAUL_V3_TODO.md` is at **100% (or ≥95% with only physical-phone-hardware checks remaining)**.
- Confirm 60 fps (`--test=speed`), passing `--test=logic` & `--test=bots`, and `motherlode` + `getrare` + Reset verified by tests.
- Export a fresh, installable Android APK (`CatPet.apk`) ready to test on a real phone!
