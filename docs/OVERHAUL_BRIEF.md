# CAT PET MOBILE — COMPLETE STUDIO-GRADE VISUAL, TECHNICAL & TAMAGOTCHI OVERHAUL PROMPT

You are taking over **CatPetMobile** (Godot 4.7, `gl_compatibility` / GLES3 renderer, targeting Android & iOS at 60 fps) to perform a complete, unhurried, studio-grade overhaul.

Right now the project feels like a fast 1-hour prototype: meshes are raw primitive spheres/cylinders/boxes inherited from a 240×240 pixel handheld, the cat's neck is disconnected from its body, objects/cats/clothes clip constantly, walking is stiff and slidey, the cat's head bobs non-stop like a dashboard bobblehead, stores look sparse and empty with static non-cat statues, the comet opening uses two squashed purple balls as ground, the snow globe has snow poking outside the glass, the Christmas hat breaks into detached pieces, feeding is just a rotating food container, thought bubbles and gift openings are unclear, and 30 rough mini-games bloat the app.

We are transforming this into a **gorgeous, seamless, "3D-but-hand-drawn" all-cat world and true Tamagotchi experience** that people genuinely fall in love with looking at and checking in on every day.

---

## 0. CORE MANDATE: BEST QUALITY OVER SPEED, PROGRESS TRACKING & ZERO SHORTCUTS

**Do NOT aim for "fastest." Aim for the BEST possible craft.** You have plenty of time and token budget.

### Mandatory Progress Tracker & Completion Protocol (`OVERHAUL_TODO.md`)
1. **Before writing any code or art**, create `OVERHAUL_TODO.md` in the project root with a complete, granular checklist of every phase, system, cat, outfit, F1 helmet, room prop, store, town element, Tamagotchi feature, mini-game, and QA check below.
2. **Track live completion percentages** at the top of `OVERHAUL_TODO.md` — both **per-phase %** and **Overall Project %** (e.g., `Phase 0: 100% | Phase 1: 60% | ... | Overall: 26%`) — and update it after every completed milestone.
3. **Do NOT stop working early:** Keep working systematically through `OVERHAUL_TODO.md`, visually inspecting screenshots after every milestone and fixing every single flaw you spot. **Do NOT finish or hand back control until Overall Progress is at 100% (or ≥95% if blocked strictly by physical phone hardware)**, every `qa_*.png` visual QA sheet passes inspection with zero clipping or ugly/broken assets, all automated tests pass, and a fresh `CatPet.apk` is exported.

### Mandatory Hero Vertical Slice Gate (PROVE THE LOOK BEFORE SCALING!)
Do NOT batch-generate all 8 cats, 50+ props, 3 stores, town, and 4 mini-games before proving the look!
1. Complete **Phase 0 (Scope Trim)** first.
2. Build **Phase 1 (Hero Vertical Slice)**: ONE hero cat (Adult Sleek + Adult Fluffy) with the welded Blender `.glb` mesh + hierarchical `Skeleton3D`, proxy-sphere face normals, painterly+ink textures, bold black ink hierarchy, 14+ graphic expressions, 2-bone IK walk cycle, ONE chunky knitted sweater, ONE pair of headphones + ONE F1 helmet, ONE sculpted bed, and ONE cozy room corner with recessed sunlit window + draped 3D curtains.
3. Render close-up QA screenshots (`qa_expressions.png`, `qa_turnaround.png`, `qa_walk.png`, `qa_room_day_night.png`) and **visually inspect every PNG yourself**. Critique every silhouette, face shadow curve, ink outline weight, brushwork stroke, neck bend, and paw plant — iterate until the Vertical Slice looks like a genuine indie animated film / *Jet Set Radio* × *XIII* × *Animal Crossing* living 3D sketchbook!
4. **Only after the Vertical Slice is 10/10**, scale that exact proven pipeline across all 8 cats, all 4 fashion & room aesthetics, all 5 F1 helmets, all 3 cat-run stores, town, comet scene, Tamagotchi rituals, and the 4 polished mini-games.

### Hard "Do NOT" Guardrails
- **NEVER** keep raw primitive sphere/cylinder/box stacking from `tools/export_art.py` (`toon.ball`, `Data.solid("cyl")` curtains, flat-quad pasted windows, squashed purple ball ground). **NEVER use circles/spheres to represent flowers, leaves, bushes, fruit, clouds, or snacks — what passed as a mesh previously is unacceptable.**
- **NEVER** make the cat's head or neck separate from its body! Head, Neck, and Torso MUST be ONE single continuous, welded, watertight mesh with smooth neck edge loops and blended skinning — zero gaps, seams, or intersecting-sphere joints at any head pitch, yaw, or roll.
- **NEVER** build hats or wearables out of disconnected, breaking sub-meshes (like the current Christmas hat splitting into separate cones/rings/balls). Every single hat, wearable, and prop must be watertight, cleanly joined, and follow the exact same shading & outline pipeline.
- **NEVER** attach bandanas, scarves, chokers, clothes, backpacks, or wings as rigid unskinned floating props — all garments and accessories must be properly weight-painted to `Skeleton3D` (or mounted cleanly to `BoneAttachment3D` with exact anatomical clearance) so they move seamlessly in every pose.
- **NEVER** include random joke/novelty clutter nobody would wear (DELETE the snail shell and random goofy filler items!). Every single outfit and room piece must be intentional, stylish, and cohesive.
- **NEVER** paint F1 helmets or props with coarse per-face vertex-color blotches or visible pixel squares.
- **NEVER** leave any non-cat characters (DELETE `kp_bear`, `kp_bun`, `kp_fox` completely!). Everyone in this world is a cat.
- **NEVER** float shop items awkwardly in empty mid-air above a giant half-screen flat UI box.
- **NEVER** break existing save-file compatibility (`src/state.gd` must safely migrate old saves).
- **NEVER** declare any phase done without rendering and visually inspecting its QA screenshots.

---

## PHASE 0: TRIM BLOAT & ESTABLISH CLEAN ARCHITECTURE

Cut excess bloat first so 100% of our polish goes into what makes the game unforgettable:
1. **Keep ONLY 4 Polished Mini-Games** (remove the other 26 mini-game scripts, UI cards, and extra town portals):
   - **Crashy Cats:** Side-scrolling cat chaos runner smashing breakable shelf/counter props for combo chains.
   - **Icy Tower:** Rebuild `Star Tower` with *authentic* classic Icy Tower physics (exact rules in Phase 6).
   - **Zoomies:** 3D behind-the-cat hallway dash.
   - **Paw Duel:** Polished 2-player same-phone AND local Wi-Fi Meet-up paw-slap showdown.
2. **Remove flaky sensor gimmicks & HUD clutter:**
   - Remove Colour Hunt (`hunt.gd`), mic pitch/singing modes (`choir.gd`, `sing`), and tilt/shake gimmick mini-games. Keep smooth touch, gentle optional shake-to-rattle treats, and the cute Photo Camera.
   - Hide/disable the real-money Store (`store.gd`) & math gate for now so focus stays 100% on making the core game amazing.
   - Collapse the cramped 12-button bottom HUD in `src/screens/home.gd` into a clean, tactile **4-button dock** (`Care`, `Play`, `Town`, `Menu`) so 80%+ of the portrait screen showcases the 3D room and cat.
   - Curate the item catalog to intentional, high-detail, zero-clipping hero pieces across 4 cohesive aesthetics instead of 150 raw-primitive filler items.

---

## PHASE 1: THE "COOL 3D-BUT-HAND-DRAWN" VISUAL BIBLE & HERO VERTICAL SLICE

### 1A. Cat Proportions & Character Vibe (Designer-Toy / Indie Chibi-Cool)
We want **cool, stylish, high-personality indie character proportions** — sleek designer-toy appeal with attitude, deadpan humor, sass, and warmth (NOT generic baby-cartoon and NOT stiff realistic quadrupeds):
- **Head:** Oversized, wide, soft mochi/bean-shaped head (`width ≈ 1.15 × height`, `head height ≈ 48–52%` of standing height) with soft rounded cheeks, subtle sculpted cheek fur-tufts (stronger on fluffy builds), and a gentle muzzle contour.
- **Ears:** Large, crisp triangular ears (`~38–42%` of head height), set wide and high (`±32°`), with thick sculpted outer rims and bold, graphic contrasting inner-ear cutouts (slightly stylized/scalloped).
- **Face Layout:** **HUGE, graphic, hyper-expressive eyes** (`~28–32%` of face width each, positioned slightly lower on the face for maximum charm and readability), a tiny crisp triangle nose, delicate 3D whiskers, and a small super-expressive mouth (`^`, `ω`, comic open, etc.).
- **Body, Welded Neck & Limbs:** Compact, tidy, slightly tapered pear/gumdrop torso **welded seamlessly to the head via smooth anatomical neck loops**, short neat rounded paws with subtle toe notches and tiny pink toe beans underneath, and a sleek expressive curved tail.
- **Keep All 8 Cats Distinct:** Map all 8 cats from `assets/data.json` (tabby, calico, tuxedo, ginger, black, Luna the lavender crescent-moon cat, etc.) cleanly onto UV-unwrapped `.glb` meshes with painterly fur textures and subtle ink ticks.

### 1B. Seamless *Jet Set Radio* / *XIII* / *Auto Modellista* Black Ink Cohesion
The #1 secret to making 3D cel-shading look **seamlessly hand-drawn** (instead of "an outlined cat pasted onto an un-inked 3D room") is a **unified pitch-black ink hierarchy (`#0e0a14`, NOT washed-out purple)** across the ENTIRE world:
- **Foreground Heroes (Cats, Outfits, Held Toys):** Confident, crisp **bold black outer silhouettes** (like *Jet Set Radio* & *XIII*) with unbroken corners and clean tapered interior crease lines (ears, paws, hoodie folds, knit cuffs).
- **Furniture, Beds, Plants & Shop Props:** **Medium-weight crisp black outlines** + sharp baked panel/corner seam lines and subtle *Auto Modellista*-style corner sketch-hatch ticks.
- **Room Architecture & Town Buildings:** **Thinner, razor-clean black architectural ink lines** on floorboard plank gaps, window frames, baseboards, ceiling beams, shop awnings, and rooftops (just like the inked wood decks and beams in *XIII*) — thin enough that cats always pop cleanly, bold enough that the entire frame reads as one cohesive drawn illustration.
- **Real Grounded Graphic Cast Shadows:** Crisp, clean dark cast shadows on the floor (like *Jet Set Radio*) anchoring every cat and prop firmly to the room.

### 1C. Strict Color Theory & Palette Bible (Harmonious, Pleasing Colors Only!)
Audit and rebuild `tools/art_src/palette.py` and all room, shop, and sky palettes using disciplined color theory:
- **60–30–10 Saturation Hierarchy:**
  - **60% Calm Dominant Surfaces:** Low-to-medium saturation warm neutrals and dusty pastels for walls, floors, and backgrounds (warm cream plaster, honey oak, dusty sage, soft blush, charcoal slate, muted twilight indigo) — NEVER loud neon walls competing with the cat!
  - **30% Supporting Midtones:** Rich, cohesive furniture, curtains, and streetwear (terracotta, mustard ochre, slate blue, forest moss, deep burgundy knit, warm walnut, washed denim).
  - **10% Vivid Focal Accents:** High-contrast pops reserved ONLY for cat eyes, star coins, crown/helmet highlights, glowing lamps, rare flowers, and interactive cues.
- **Warm-Light / Cool-Shadow Hue Shifting:** Every color ramp shifts hue across its 3 toon bands (highlights shift warm toward cream/yellow; shadows shift cool toward plum/indigo — NEVER muddy desaturated grey!).
- **Cohesive Time-of-Day Lighting Moods:**
  - *Morning:* Warm cream key light + airy sky-blue shadows.
  - *Afternoon:* Crisp golden sunlight + soft lavender-plum shadows.
  - *Sunset:* Peach/coral directional key + deep violet shadows.
  - *Night:* Soft periwinkle moonlight + warm amber pools around fairy lights and lamps.
- **Value Separation Rule:** Foreground cats and interactive props always maintain clear luminance contrast against floors and walls.

### 1D. Headless Blender (`bpy`) → `.glb` Pipeline (`tools/blender/` + `tools/build_assets.py`)
Locate or install headless Blender and build clean, reproducible Blender Python generator scripts exporting `.glb` files to `assets/models/`:
1. **Watertight Quad Topology + Welded Neck + 3-Loop Joints:**
   - Model each cat stage (Kitten, Teen, Adult × Sleek & Fluffy) as ONE single continuous, watertight Catmull-Clark subdivided quad mesh where Head, Neck, Torso, Ears, Limbs, and Tail flow seamlessly together.
   - Place **3 clean support edge loops** around every bending joint (neck, shoulders, elbows, wrists, spine segments, hips, knees, hocks, tail segments) so poses never pinch or collapse.
2. **Proxy-Sphere Face Normal Transfer (Exact `bpy` Recipe — Zero Face Shadow Artifacts!):**
   - Create a smooth ovoid normal-proxy cage around the cat's head/face.
   - Add a `DATA_TRANSFER` modifier (`use_loop_data = True`, `data_type_loops = "CUSTOM_NORMAL"`, `loop_mapping = "NEAREST_POLYNOR"`), **explicitly `bpy.ops.object.modifier_apply` it** before export, ensure custom split normals are computed, and export with `bpy.ops.export_scene.gltf(..., export_format="GLB", export_apply=True, export_normals=True, export_vertex_colors=True, export_yup=True)`.
   - This makes hard cel-shaded shadow terminators glide smoothly across the cat's cheeks and muzzle at every angle with zero jagged polygon shadow triangles.
3. **Art-Directed Vertex Color Channels (`CORNER` domain `FLOAT_COLOR`):**
   - **R channel:** Baked Blender Ambient Occlusion / cavity darkening (inside ears, under chin, belly, paw pads, collar creases, shelf undersides, cushion tufts).
   - **G channel:** Per-vertex outline weight (`1.0` main outer silhouettes, `0.35–0.5` delicate paws/ear tips/accessories, `0.0` inner eye sockets/mouths/flat interior seams so outlines never clump into black blobs).
   - **B channel:** Rim & specular mask (`1.0` on outer fur/ears/ceramics/gold/helmets, `0.0` in deep crevices).
4. **Crack-Free Smooth Outline Normals (`gl_compatibility` / GLES3-Safe!):**
   - **CRITICAL GODOT 4 `gl_compatibility` GOTCHA:** Compressed `RGBA8` `CUSTOM0` channels can silently drop channels in GLES3!
   - **Bulletproof Solution:** Either pack octahedral-encoded 2D smooth welded normals into **`UV2`** (always full `float32` in GLES3), OR run a clean Godot load-time utility using `MeshDataTool` / `SurfaceTool` that writes position-welded, area-weighted smooth normals into `CUSTOM0` as **`ArrayMesh.ARRAY_CUSTOM_RGB_FLOAT`**. This guarantees 100% crack-free bold black outlines along every beveled corner, furniture edge, building, and garment cuff!

### 1E. Concrete Programmatic "Painterly Gouache + Hand-Inked" Texture Recipe (`tools/paint_textures.py`)
Do NOT use flat uniform colors, muddy Perlin noise, or blotchy pixel squares! Generate high-res (`512×512` to `1024×1024`) UV-mapped **painterly + hand-inked PNG textures** for every cat coat, outfit, F1 helmet, furniture piece, room surface, and building:
1. **Directional Gouache Brushwork Base:** Layer hundreds of slightly rotated, low-opacity tapered elliptical brush dabs aligned to the surface's structural grain (vertical on knit ribbing & walls, horizontal along oak planks, radiating along fur flow) with subtle warm/cool hue jitter (`±4°` hue, `±6%` value).
2. **Baked Structural Black Ink Linework (`#0e0a14`):** Draw crisp, pressure-tapered ink lines (`1.5–3 px`, subtle organic hand-jitter `±0.6 px`) along real structural landmarks:
   - Knit sweater rib columns, cuffs, collar ribbing, hoodie fold creases, pocket seams, and drawstrings.
   - Floorboard plank gaps, wood-grain strokes, knots, window mullions, baseboards, ceiling beams, and bookshelf joins.
   - Panel seams and subtle *Auto Modellista*-style corner sketch-hatch ticks on furniture, shop counters, and props.
   - Cushion stitch lines & tuft creases; brick, plaster, awning, and shingle ink lines on town buildings; subtle fur/cheek/ear ink ticks on cats.
3. **Warm AO Crevice Tint:** Softly multiply warm plum/sienna crevice tinting into baked AO hollows so textures look illustrated even in ambient light.

### 1F. Zero-Tolerance Sculpted Detail Standard & Physical Logic Rules
Audit EVERY prop and scene with strict physical common sense:
- **Flowers & Plants:** NEVER use circles or spheres! Sculpt individual curved petals arranged radially around a sculpted center stamen, separate bent stems, and individually shaped curved leaves with midribs/notches (split monstera leaves, layered tulip petals, succulent rosettes) in beveled ceramic pots with visible sculpted soil.
- **Window Decorations (Curtains & Garlands/String Lights):**
  - *Curtains:* Sculpted draped 3D cloth panels with vertical wavy pleat folds, gathered waist at sculpted tiebacks, flared hem, hanging from real 3D rings on a turned wooden/brass rod with finials — NEVER stiff cylinders!
  - *Fairy Lights & Garlands:* Real curved catenary cord anchored to wall pins/nails, with tiny sculpted bulb sockets and faceted/teardrop glowing bulbs, sculpted 3D stars, carved mini-pumpkins, or individually shaped veined leaves — NEVER floating spheres!
- **Rugs:** Real sculpted thickness (`0.015–0.025`), beveled/rounded edges, braided coils or fringe tassels along the ends, rich painterly+inked woven patterns, real shading, and grounded edge contact shadows — NEVER flat thin untextured discs!
- **Snow Globe (FIX THE HIDEOUS SNOW GLOBE!):** Sculpted turned wooden/brass base + glossy translucent glass dome with crisp toon specular curve + detailed miniature sculpted scene inside (layered pine tree / tiny snowcat + snowy mound). **Snowflakes MUST stay strictly inside the inner glass sphere radius — NEVER clipping or floating outside the glass!**
- **Hats & Headwear (FIX THE BROKEN CHRISTMAS HAT!):** NEVER assemble hats from disconnected, breaking primitive cones/rings/balls! Every hat — including the **Christmas / Santa Hat** (one continuous, smoothly curved drooping plush cone with cloth folds, seamlessly joined to a sculpted fluffy trim brim and snugly attached pom-pom, with clean ear clearance), berets, beanies, snapbacks, crowns, and helmets — must be watertight and follow the exact same Blender + shader pipeline.
- **Wall Posters, Vinyl Records, Shelves & Trinkets:** Beveled frames with recessed artwork; crisp 3D vinyl records with textured sleeves, grooves & center labels; chunky shelves with brackets; multi-part sculpted food (sushi with rice, draped fish & nori; cupcakes with fluted liners, swirled frosting & berry; shaped fish crackers).
- **Physical Common Sense Audit:**
  - *Containment:* Snow inside snow globes, lava-lamp blobs inside glass, water/soap bubbles inside tubs, and food/water inside bowls stay strictly inside their container's inner bounds.
  - *Flush Placement:* Props on tables, shelves, and shop counters rest flush on the exact supporting surface (`top_at`) — zero floating gaps, zero sinking.
  - *Flush Wall Mounting:* Recessed windows, posters, vinyls, clocks, and shelves mount flush to the wall plane.
  - *Physical Attachment:* Hanging plants and string lights connect physically to ceiling hooks/wall nails; curtains hang from rod rings and clear the window sill.
  - *Floor & Rug Layering:* Rugs sit cleanly on the floor; furniture legs and cat paws rest *on top* of the rug with zero z-fighting.
  - *Scale Sanity:* Every prop is realistically proportioned relative to the cats.

### 1G. Real-Time Godot 4 `gl_compatibility` Shaders (`shaders/*.gdshader`)
Replace `render_mode unshaded` with real Godot 4 `gl_compatibility` lighting:
1. **Custom `void light()` Toon Shader (`cat.gdshader`, `prop.gdshader`, `surface.gdshader`):**
   - Real **`DirectionalLight3D` (`shadow_enabled = true`)** angled through the recessed room window so sunlight casts genuine crisp graphic window-pane shadows across the floorboards and onto your cat!
   - **High-Contrast 2–3 Band Hue-Shifted Toon Ramp:** `ndotl = dot(NORMAL, LIGHT) * ATTENUATION`, biased by baked vertex AO (`COLOR.r`), quantized with anti-aliased `smoothstep` (`fwidth`) into warm creamy highlight, rich saturated base, and cool plum-indigo shadow.
   - **Subtle Shadow Ink-Hatching:** Inside the darkest shadow band, blend a lightweight tileable diagonal hand-drawn ink-hatching texture (~10–14% opacity).
   - **Shadow-Masked Fresnel Rim Light:** `pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0)` masked by `COLOR.b` and light alignment — warm golden rim by day, cool periwinkle moonlight rim at night.
   - **Crisp Toon Specular Band:** Sharp graphic gloss highlight on eyes, helmets, visors, headphones, ceramics, gold accents, glass pastry cases, and water.
2. **Bold Black Ink Outlines (`outline.gdshader`):**
   - `render_mode cull_front, unshaded;`, extruding along welded smooth normals (`UV2` unpacked or `CUSTOM0` float), multiplied by `COLOR.g` (per-vertex weight) and subtle world-space organic variation (`±12%`), distance-clamped so distant outlines never bloat into blobs. Ink color: `#0e0a14`.
3. **Cozy Atmosphere & Paper Grain:**
   - Lightweight **translucent additive sunbeam cones/planes** streaming from the recessed window with drifting dust-mote particles by day; cool moonlight shafts + soft additive glow halos around fairy lights & lamps at night; animated raindrop streaks on the window glass during rain.
   - Full-screen `CanvasLayer` **illustration paper-grain overlay** (~3–4% opacity) unifying every cat, prop, room, and building into one seamless "living 3D sketchbook" look.

---

## PHASE 2: HYPER-EXPRESSIVE CHARACTER FACES (14+ DETAILED GRAPHIC EXPRESSIONS)

Replace the 6 basic moods in `src/cat.gd` with a rich, crisp, ultra-expressive character face system:
1. **High-Res Graphic Face System + Blender Shape Keys (Blendshapes):**
   - Author crisp, high-contrast vector-quality eye/brow/lid/pupil/mouth/blush/tear layers (`2048×2048` face expression atlas mapped cleanly to face UVs, or crisp layered SDF face shader) paired with Blender **Shape Keys** on the head & ears (`ear_droop`, `ear_perk`, `ear_back`, `cheek_puff`, `squash_wide`).
   - Implement **all 14 expressions**:
     1. `neutral` — Big glossy curious eyes, crisp highlight, tiny relaxed mouth.
     2. `cool_sassy` — Heavy half-lidded tilted side-eye with **4-point star/sparkle pupils** + deadpan `^` mouth.
     3. `starry_awe` — Giant dilated glossy eyes packed with multi-colored **twinkling stars & sparkles** + tiny open awe mouth.
     4. `grumpy_glare` — Bold angled brows, heavy-lidded golden glare, flattened ears, sulky frown.
     5. `ecstatic` — Tight comic `> <` happy squint, rosy blush, beaming mouth, paws up.
     6. `shocked_comic` — Wide pinpoint-pupil eyes + dramatic comic jaw-drop open mouth + spiked ears.
     7. `teary_pout` — Shimmering upturned eyes + **gleaming stylized teardrop** at eye corner + drooped ears.
     8. `shy_hiding` — Averted side gaze, warm blush streaks, ears tilted back.
     9. `smug_mischief` — Half-lidded sly grin `ω` + one raised brow.
     10. `sleepy_drowsy` — Heavy drooping lids, tiny open yawn or cute drool bubble.
     11. `asleep` — Peaceful curved closed arcs, gentle breathing.
     12. `dizzy_woozy` — Spinning spiral eyes + wobbly tongue-out mouth.
     13. `focused_hunt` — Wide dilated hunting pupils + twitching ears.
     14. `purr_bliss` — Soft curved happy arcs, warm blush, affectionate slow-blink.
2. **Comic Emote Pop-Ups:** Pair big reactions with crisp hand-drawn comic accents beside the head (sparkle burst, single sweatdrop, anger mark, floating heart, music note, `z`s).

---

## PHASE 3: ZERO-CLIPPING HIERARCHICAL RIGGING, WEIGHTING, WALKING & LIFELIKE IDLES

Look at why `src/cat.gd` currently clips: it uses **48+ unparented floating spline bones** and hardcoded wearable offsets (even scaling ears to `0.001` for hats!). Fix this properly at the root:

1. **True Hierarchical `Skeleton3D` (Exported in Every Cat `.glb`):**
   - `Root` → `Pelvis` → `Spine_01` → `Spine_02` → `Chest` → `Neck` → `Head` (children: `Ear_L`, `Ear_R`, plus named `Mount_Head`, `Mount_Face`, `Mount_Neck`, `Mount_Back`) + `Tail_01..06` + 4 full articulated limb chains (`Shoulder/UpperArm/Forearm/FrontPaw` and `Thigh/Shin/Hock/BackPaw`).
   - **Weight Painting:** Blender Bone Heat / Geodesic Voxel weighting + smooth blur across neck/shoulder/hip transitions, capped at **max 4 bone influences per vertex** and normalized to `1.0`. Rigid/clean head weights so `BoneAttachment3D` accessories (`Mount_*`) track with zero drift or ear piercing.
   - **Skinned & Weighted 3D Clothes AND Accessories (Seamless Movement!):**
     - ALL body & neck garments (sweaters, hoodies, cardigans, vests, tees, **bandanas, scarves, chokers, necklaces**) MUST be properly **skinned & weight-painted to `Skeleton3D`** (`Chest`, `Neck`, `UpperArm`) with smooth falloff, clean outward shell clearance, and subtle secondary spring motion on dangling bandana knots / scarf tails — ZERO floating or clipping in any pose!
     - ALL backpacks, sling bags, and wings MUST mount flush and anatomically to `Spine_02` / `Chest` (with sculpted shoulder straps for bags and clean back-root attachment + gentle breathing/flutter animation for wings).
2. **Analytic 2-Bone Limb IK, Smooth Easing & Foot-Locked Walking (`src/poses.gd`, `src/cat.gd`, `src/pet.gd`):**
   - 2-bone IK with feline pole vectors (front elbows bend back, back knees bend forward, hocks bend back).
   - **Foot-Locked Walking & Running:** Stance paws lock cleanly at `y = 0` (ZERO foot-sliding or floor sinking); swing ankles flex smoothly. Add hip/shoulder roll, gentle spine S-curve, stabilized head, tail spring-lag, and fix the broken shadow-scaling bug (`src/cat.gd` line 179 `up * 0.0`!).
   - **Smooth Eased Animations Everywhere:** Use proper easing curves (`cubic/quint/spring`), subtle anticipation & follow-through, and fluid cross-fading across ALL animations — zero robotic snaps!
   - **Self-Collision Envelopes:** Enforce torso-capsule clearance in `sit`, `loaf`, `curl`, `stretch`, and `walk` so limbs and tail wrap cleanly *outside* the body.
   - **Smooth Turning & Bed Hops (`src/pet.gd`):** Eliminate crab-sliding (`clampf(ahead, 0.1, 1.0)`). Cats smoothly pivot/step into turns before striding forward, decelerate naturally into stand/sit, and hop cleanly in/out of beds (remove `leave_bed()` teleport!).
3. **Lifelike Head Movement & Idle Variety (NO Bobblehead Figurine!):**
   - Dampen the over-active head-tracking in `src/cat.gd` (lines 166–172) and add **calm stillness intervals** where the cat holds its head steady instead of bobbing continuously.
   - Use **eyes-first glancing**: eyes dart over first, and the head lazily follows only when needed — often *only* the eyes glance while the head stays still, like a real cat!
   - Cycle organically through serene stillness + varied cat idles: quiet breathing with occasional single ear flicks & slow tail-tip curls, brief curious look-around settling back to stillness, paw-licking & ear-wiping (`groom`), big lazy arched-back stretch + yawn, cozy loaf-tucking (`loaf`), flopping onto its side (`roll`), and quietly watching window raindrops or drifting dust motes.
4. **World Collision & Zero-Clipping Room Navigation (`src/pet.gd`, `src/room.gd`, `src/screens/home.gd`):**
   - Build a fine **2D floor occupancy / A* pathfinding grid** from actual furniture OBB footprints (`Data.bounds * Room.FS` + cat radius padding) plus continuous soft separation steering between cats so multiple cats NEVER walk through each other, beds, tubs, or furniture.
   - **Bath & Bed Fit:** Sculpted 3D claw-foot tub with translucent water & popping bubbles where the cat sits cleanly inside (head & front paws resting on/above rim, other cats cleared away, followed by an adorable **fluffy shake-dry** with flying water droplets!). Each bed has exact interior cushion height/radius so curled cats fit snugly inside without clipping rims.

---

## PHASE 4: ALL-CAT WORLD, IN-WORLD 3D STORES, 4 CURATED AESTHETICS & F1 HELMETS

**Rule: EVERYONE in this world is a cat.** Delete `kp_bear`, `kp_bun`, and `kp_fox` completely!

### 4A. Living `Cat3D` Shopkeepers & Rich Walk-In Store Dioramas (`src/screens/shop.gd`)
1. **3 Expressive `Cat3D` Shopkeepers:**
   - **Bruno (Furniture):** Sturdy carpenter cat in a chunky 3D apron & tool belt.
   - **Clover (Boutique):** Cool, chic fashionista cat in a 3D beret, stylish glasses & knitted scarf.
   - **Pepper (Snacks & Toys):** Cheerful pastry-chef cat in a 3D chef toque & bow tie.
   - All three use the full `Cat3D` rig & 14-expression system: blinking, looking at your cat/item, waving when you walk in, and celebrating purchases with `starry_awe` / `ecstatic` reactions!
2. **Modern In-World 3D Store Experience (Like *Animal Crossing* & Cozy Boutique Sims):**
   - **Kill the old layout:** No giant half-screen flat grid, and NEVER float props in empty mid-air (`Vector3(0, 1.55, 1.0)`!).
   - **Rich Walk-In Dressing (Zero Bare Walls!):** Every shop immediately feels like a lush miniature diorama on entry — doorbell chime, patterned wallpaper & oak/tiled floors, overhead hanging lamps/bunting, stocked wall shelves, vintage cash register, hand-inked chalkboard signs, cozy rugs, potted plants, framed art, and sunlit windows.
   - **Real Physical 3D Displays + Compact Carousel:** Populate real 3D shelves, tables, clothing racks, and glass pastry cases with sculpted items. Players can **tap items directly in the 3D shop** OR browse via a sleek, compact **single-row bottom carousel** (leaving 65–70% of the screen open!).
   - **Smooth Camera Dolly-In on Inspection:** Tapping any item smoothly glides the camera to frame it **physically resting on a real surface** (Bruno's wooden turntable, your cat trying it on Clover's velvet podium in front of the vanity mirror, or a ceramic plate on Pepper's counter), with a clean floating price-tag card (`Name`, `Price`, `Try On / Buy`) and a charming 1-line speech bubble from the cat shopkeeper.
   - **Stackable Try-On & Real Scale:** In Clover's Boutique, let your cat try on and stack multiple items before buying and strike cute poses. In Bruno's Furniture, show accurate real-world scale next to your cat. Showcase a rotating **"Today's Special"** item on each shop counter daily.

### 4B. 4 Curated Room Decor Aesthetics in Bruno's Furniture (Zero Half-Assed Furniture!)
Every wall, floor, rug, bed, shelf, wall-art piece, curtain, light, plant & trinket is sculpted, textured, shaded, and inked to match:
- **Y2K / Cyber Y2K (`y2k`):** Glossy/iridescent inflatable bubble chair or chrome-trimmed beanbag bed, chunky translucent retro CRT TV / CD boombox, chrome-edged wall shelf with CD jewel cases, sculpted **lava lamp** (glowing blobs strictly *inside* the glass!), holographic/checkerboard thick rug, cyber-star framed posters, silver beaded/iridescent curtains.
- **Goth / Grunge (`goth_grunge`):** Plush tufted velvet sofa/canopy bed (deep burgundy/charcoal), **wall-mounted 3D vinyl records (with detailed sleeves & center labels!) & framed band posters**, vintage turntable record player & mini guitar amp, ornate wrought-iron moon-phase wall mirror, distressed vintage/checkerboard rug, dark-oak floorboards, moody candelabra / amber-violet fairy lights, potted dark philodendron in a matte-black ceramic pot.
- **Skater / Streetwear (`skater`):** **Wall-mounted 3D skateboard decks with bold graphic undersides**, **vinyl records & street-art prints on the wall**, stacked milk-crate shelf holding records, chunky sneakers & spray-paint cans, low cozy futon / skate-deck bench bed, graphic street rug, classic boombox, industrial cage pendant light, potted monstera with sculpted split leaves in a terracotta pot.
- **Cutesy / Coquette / Kawaii (`cutesy`):** Ruffled pastel canopy or quilted bow-cushion bed, scalloped vanity dresser with heart-framed mirror, thick braided pastel/cream rug with fringe tassels, framed floral/cat-portrait art & ribbon wall garlands, warm star fairy lights, lace-trimmed draped pastel curtains with satin bow tiebacks, ceramic tea-set trinket, sculpted tulip/rose bouquet in a glazed ceramic vase.

### 4C. 4 Curated Fashion Lines in Clover's Boutique (Intentional Mix-and-Match — NO Random Junk!)
**Delete the snail shell and all random goofy filler clothes.** Every piece pairs intentionally across **Head + Face + Neck + Body + Back**:
- **Y2K / Cyber Y2K (`y2k` — Big Core Vibe!):** Velour zip-up track hoodie (star/stripe graphic), metallic silver cropped puffer vest, cyber-star baby tee, flame-print raglan; narrow wrap-around Matrix / neon-tinted shield sunglasses, butterfly/star ear clips, bulky retro silver over-ear headphones (on ears with ear clearance OR draped around neck!); chunky silver chain choker, chrome baguette mini-bag / cyber mini-backpack, **sculpted iridescent cyber/butterfly wings** (translucent planes with chrome-inked veins).
- **Goth / Grunge (`goth_grunge`):** Distressed oversized dark knit cardigan / chunky ribbed turtleneck (charcoal, black, deep burgundy), unbuttoned red/black plaid flannel over graphic tee, lace-trimmed dark velvet vest; **sculpted curved Devil Horns** (sitting cleanly between ears with zero ear clipping!), slouchy black ribbed beanie, tiny '90s red/dark tinted oval sunglasses, silver ear cuff / safety-pin ear studs; black faux-leather O-ring/studded choker with silver bat or crescent charm, layered silver chains, **high-detail sculpted Devil / Bat Wings** (curved membrane over beveled wing-finger ribs, flush on upper back with gentle motion!), bat-wing mini backpack.
- **Skater / Streetwear (`skater`):** Heavyweight boxy graphic skate hoodie (thick hood, kangaroo pocket, chunky drawstrings), unzipped olive/charcoal skate jacket over star tee, canvas chore vest; rolled-up fisherman beanie (mustard/charcoal/olive), backwards snapback cap (with clean ear cutouts!), retro wired over-ear headphones; **properly weighted graphic bandana** (skinned smoothly to neck/chest!), cross-body nylon utility sling bag, canvas skate backpack with a mini 3D skateboard strapped on, chunky silver chain.
- **Cutesy / Coquette / Kawaii (`cutesy`):** Soft pastel knit cardigan with lace collar, ruffled babydoll/pleated pastel tunic, strawberry/heart embroidered cream sweater; **Floating Glowing Golden Halo** (clean beveled ring hovering gently with warm additive glow above the head!), wool French beret (blush/cream) with pinned satin bow, oversized satin ribbon headband, pearl/flower ear clips; layered pearl necklace with heart charm, velvet ribbon neck bow, quilted pastel heart backpack, **high-detail sculpted Feathered Angel Wings** (multi-layered individual curved feathers, flush on upper back with gentle flutter!).

### 4D. 5 Iconic F1 Driver Cat-Ear Helmets (Crisp `1024×1024` Anti-Aliased UV Paintwork!)
- **Sculpted Shell:** Smooth Catmull-Clark subdivided full-face racing helmet with **two sculpted cat-ear domes integrated cleanly into the top**, recessed glossy curved visor with crisp toon specular streak & side pivot bolts, chin vent, and rear aero spoiler lip.
- **ZERO Blotchy Squares:** Author razor-clean, anti-aliased `1024×1024` UV liveries with subtle painterly finish, hand-inked seam/vent lines, smooth proxy-normal shading, and crisp driver numbers:
  1. **Max Verstappen (`#1`):** Crisp white & deep navy base, bold fiery orange-red geometric lightning/chevron stripes, metallic gold stylized lion motif on top, Dutch red-white-blue trim, orange-tinted glossy visor, bold **`1`** number.
  2. **Ayrton Senna (`#12`):** Iconic vibrant Brazilian yellow base with razor-sharp horizontal **forest-green** and **royal navy-blue** wrap-around bands, classic dark glossy visor, crisp **`12`** number.
  3. **Michael Schumacher (`#1`):** Iconic bright Ferrari crimson red base with sweeping black-red-gold German flag side ribbon, classic silver/white top stars, sleek visor, crisp **`1`** number.
  4. **Kimi Antonelli (`#12`):** Sleek deep electric blue/navy & crisp white base with bold vibrant lime-green / cyan speed stripes, subtle Italian green-white-red tricolor trim, glossy dark visor, crisp **`12`** number.
  5. **Charles Leclerc (`#16`):** Deep Ferrari red & crisp white base with sharp geometric Monaco red-and-white diagonal stripe bands, clean graphic panel lines, sleek red-tinted visor, crisp **`16`** number.

### 4E. Expanded High-Detail Bowls & Toys (Pepper's Snacks & Toys) & Lively All-Cat Town
- **8+ Sculpted Bowls (matching all 4 aesthetics):** Glazed ceramic cat-ear bowl, elevated double wooden feeder, Y2K iridescent chrome star bowl, Goth matte-black bat-wing bowl, Skater checkerboard bowl, Cutesy pastel ruffled strawberry/heart bowl, Japanese ceramic wave fish bowl, cozy terracotta paw bowl.
- **8+ Sculpted Interactive Cat Toys (each with real play animations!):** Curved layered feather wand (flexing stick, string & individual feathers), wrapped-strand yarn ball, stitched plush catnip mouse with tail & whiskers, laser pointer, cardboard crinkle tunnel/fort, fish kicker plushie, Y2K glowing cyber bouncy ball, Goth plush mini-bat toy, classic jingle-bell rolling ball.
- **Lively All-Cat Town (`src/screens/town.gd`):** Redesign storefronts into chunky "3D-but-drawn" cottages/shops (pitched roofs, awnings, flower boxes, cat-shaped signs, glowing night windows) along a tight walkable street (Home + 3 Shops + 4 Mini-Games), populated with **friendly NPC neighbor cats** strolling, napping on benches, and waving when tapped!

---

## PHASE 5: COMET OPENING OVERHAUL & TRUE TAMAGOTCHI EXPERIENCE

1. **Redesign the Comet / Hatch Opening Scene (`src/screens/hatch.gd`):**
   - Delete the squashed purple balls used as ground!
   - Build a gorgeous "3D-but-hand-drawn" **twilight starlight hilltop / wooden rooftop lookout** with inked railings, swaying sculpted grass blades, warm hanging paper lanterns, and a rich deep indigo-to-peach twilight sky with crisp hand-inked constellations and layered cel-shaded clouds.
   - Streak a **sculpted faceted starlight crystal comet** across the sky with bold ink-edged cel-shaded ribbon trails, landing with juicy camera shake & glowing starlight dust ring, cracking open across 3 tactile taps with comic light bursts, revealing your newly hatched kitten blinking up with `starry_awe` eyes!
2. **Dynamic Style-Driven Personality ("Dress Your Cat's Vibe"):**
   - Compute each cat's active **Style Persona** from worn aesthetic tags (`y2k`, `goth_grunge`, `skater`, `cutesy`, plus hybrid blends like *Pastel Goth*!):
     - **Goth / Grunge:** Defaults to `cool_sassy` / deadpan half-lidded gaze, slower unbothered walk, *tsundere* petting reaction (leans away briefly before secretly purring!), loves brooding by the window at night, sly `smug_mischief` smirk for treats.
     - **Y2K / Cyber:** Confident trendy main-character energy — strikes poses when tapped/photographed, bobs gently to music in headphones, flashes star-pupil `cool_sassy` & `starry_awe`, lively strut.
     - **Skater:** Laid-back mischievous vibe — loves knocking things over (`smug_mischief`), bouncy relaxed walk, slouchy chill sit, playful head-nod greeting.
     - **Cutesy / Coquette:** Extra sweet & bubbly — frequent `purr_bliss`, `ecstatic` & `starry_awe`, rosy blush, happy tippy-tap hops when fed/petted, loves twirling in front of mirrors.
     - **Mixed Outfits:** Smoothly blends traits from worn pieces!
3. **Complete Feeding Ritual Overhaul (Kill the Rotating Food Container!):**
   - 4-step ritual: (1) cat trots eagerly to its **actual sculpted 3D bowl** (`starry_awe` for favorite foods!), (2) real sculpted 3D food pieces pour/pile visibly into the bowl with soft clink SFX, (3) cat lowers its head smoothly and **chews/crunches** with crumb particles as the food pile shrinks, (4) cat sits up, **licks its whiskers**, and reacts!
4. **Crystal-Clear Thought & Speech Bubbles (`Pet.say`):**
   - Crisp hand-inked comic bubble with clear tail, **bold readable icon + short 1–2 word caption** (`"Hungry!"`, `"Thirsty"`, `"Bath?"`, `"Sleepy"`, `"Play!"`, `"Pet me!"`), plus a subtle readable subtitle whenever a rare cat says a Glagolitic word.
5. **Unmistakable, Joyful Gift Unboxing Reveal:**
   - Sculpted gift box pops open with lid-bounce, sparkles & chime; the **actual 3D sculpted reward item (or gleaming coin stack)** rises on a soft spotlight; a bold **Reward Card** clearly displays the exact **item name, clear icon/preview, quantity (e.g. `+50 Coins` or `New Toy: Plush Mouse!`), and `"Collect"` button**.
6. **Secret Tester Coin Code:**
   - Add a discreet **"Redeem Code"** input in Settings: typing **`MEOWMONEY`** (case-insensitive) immediately grants **`+10,000 Coins`** with a celebratory coin-burst toast (repeatable anytime for testing without breaking saves!).
7. **Full Tamagotchi Soul (`src/screens/home.gd`, `src/pet.gd`, `src/state.gd`, `src/ui.gd`):**
   - **Petting Sweet Spots + Haptic Purring** (head/chin rubs → bliss; belly rubs → playful sassy paw-tap depending on personality).
   - **Interactive Furniture** (climbing cat trees, hopping into cardboard boxes, curling on rugs, watching window raindrops).
   - **Friendship Bond (Lv. 1–10) & Discovered Favorites** (unlocks morning gifts, lap-kneading, rolling over, finger-following).
   - **Multi-Cat Cozy Interactions** (grooming each other, napping side-by-side, playful chases — zero clipping).
   - **Growth Milestones, Polaroid Cat Diary & Zero-Guilt Daily Stamps** (sparkly Kitten → Teen → Adult celebrations saved into a **Cat Diary / Memory Album** + manual room photos + gentle 3-stamp **Daily Stamp Card** for bonus coins, zero guilt for missed days).
   - **Sleek 4-Button Dock** (`Care`, `Play`, `Town`, `Menu`) with warm hand-inked styling + smooth drag-to-orbit room camera.

---

## PHASE 6: POLISH THE 4 MINI-GAMES

1. **Crashy Cats:** Side-scrolling shelves, counters & tables — leaping and diving to knock over detailed cel-shaded vases, mugs, books, lamps & fishbowls with physics tumbles, smash particles, `smug_mischief` expressions, screen-shake juice, and escalating combo multipliers.
2. **Icy Tower (AUTHENTIC Classic Physics!):**
   - **Momentum-to-Jump-Height:** Low-friction horizontal run-up with sharp turnaround force. Standing jump clears **1 floor**; running horizontal speed blends directly into vertical jump velocity, scaling cleanly across **1 → 2 → 3 → 4 → 5 floors max**.
   - **Wall-Bounce Kicks:** Hitting left or right tower walls while airborne reflects horizontal velocity with **full momentum retention** so skilled players can zig-zag chain 3–5 floor leaps indefinitely!
   - **Combo Timer & Spin Flips:** Clearing **2+ floors** starts/extends a combo with a visible **~3.0-second combo timer** (refills on every 2+ floor landing; broken instantly by a 1-floor step, falling down, or timer expiry), awarding `floors²` bonus points, mid-air spinning flips on 2+ floor jumps, and bold comic callouts (*Good! / Great! / Super! / Wow! / Amazing! / Cat-tastic!*), plus an accelerating rising floor camera.
3. **Zoomies:** Polished 3D behind-the-cat hallway dash with sculpted obstacles, sunbeams, dust puffs, and crisp swipe/jump controls.
4. **Paw Duel:** Hilarious, responsive 2-player same-phone AND local Wi-Fi paw-slap showdown with expressive reactions and zero clipping.

---

## PHASE 7: AUTOMATED VISUAL QA GATES & FINAL ANDROID APK

Add a `--test=qa_shots` mode (or extend `tools/shot.sh`) that renders all 8 mandatory verification contact sheets, and **visually inspect EVERY SINGLE ONE yourself**, fixing every visual flaw before advancing or finishing:
1. `qa_expressions.png` — 4×4 close-up sheet showing all 14+ cat expressions cleanly.
2. `qa_turnaround.png` — Front / 3/4 / Side / Back close-ups across all 4 fashion aesthetics (Y2K puffer/visor/headphones, Goth cardigan/choker/devil horns + bat wings, Skater hoodie/cap/bandana/backpack, Cutesy beret/halo + angel wings) PLUS close-ups of the **5 F1 Driver Cat-Ear Helmets** and **Christmas Hat** (verify welded neck, zero ear clipping, zero garment z-fighting, zero blotchy squares, smooth proxy-normal face shadow, bold black outlines, painterly+ink textures).
3. `qa_walk.png` — 6-frame side-view walk strip with a `y = 0` ground line (verify locked stance paws, articulated knee/elbow/hock bend, zero floor sinking, zero limb-to-torso clipping).
4. `qa_room_day_night.png` — Home room in sunlit morning (cast window shadows + sunbeams + draped curtains + thick rug + sculpted snow globe with snow *inside* glass) and cozy night (moonlight + glowing catenary fairy lights + cat curled cleanly in bed).
5. `qa_multicat_bath.png` — 3 cats together in the room + bath scene in sculpted 3D tub + feeding ritual at sculpted bowl + clear thought bubble + gift unboxing card (zero clipping).
6. `qa_stores_town.png` — All 3 richly dressed cat-run store interiors (Bruno, Clover, Pepper as `Cat3D` cats, in-world 3D displays, compact carousel + camera dolly-in) + Town street with NPC cats.
7. `qa_hatch.png` — Redesigned twilight lookout Comet / Hatch opening scene + newly hatched kitten reveal.
8. `qa_games.png` — Gameplay shots of all 4 polished mini-games (Crashy Cats, Icy Tower, Zoomies, Paw Duel).

Finally:
- Confirm `OVERHAUL_TODO.md` is at **100% (or ≥95% with only physical-phone-hardware items remaining)**.
- Verify 60 fps (`--test=speed`) and passing `--test=logic` & `--test=bots`.
- Export a fresh, installable Android APK (`CatPet.apk`) ready to test on a real phone!
