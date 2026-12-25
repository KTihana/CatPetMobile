# Cat Pet overhaul: checklist

Phase 0: 100% | Phase 1: 100% | Phase 2: 100% | Phase 3: 100% | Phase 4: 100% | Phase 5: 100% | Phase 6: 100% | Phase 7: 91% | **Overall: 99%**

Brief: [docs/OVERHAUL_BRIEF.md](docs/OVERHAUL_BRIEF.md). Branch: `overhaul/hand-drawn-3d`.
A box is ticked only after the result was run, and for anything visible, after its picture was looked at.
Phase % = ticked boxes in that phase. Overall = the average of the eight phases. `python tools/todo.py` recounts.

## Phase 0: trim
- [x] Only Crashy Cats (new, built in Phase 6), Icy Tower, Zoomies and Paw Duel remain; the other scripts, cards and town doors are gone
- [x] Colour Hunt, singing, mic, tilt and shake gimmicks removed (shake-to-rattle treats and Photo Camera stay)
- [x] Real-money store hidden
- [x] Home has a 4-button dock: Care, Play, Town, Menu; 80% of the screen shows the room
- [x] Item catalogue cut to intentional pieces in 4 aesthetics; snail shell and filler gone
- [x] Old saves migrate safely (removed items refunded), with a test
- [x] Logic, bots and monkey tests pass after the cut

## Phase 1: look, and the hero slice
- [x] Blender to .glb build (`tools/blender/`, `tools/build_assets.py`), repeatable
- [x] Adult Sleek cat: one welded watertight mesh, head-neck-torso-ears-limbs-tail
- [x] Adult Fluffy cat: same
- [x] Three support loops at each bending joint
- [x] Face normals transferred from a proxy and applied
- [x] Vertex colours: R = AO, G = outline weight, B = rim mask
- [x] Smooth outline normals that survive gl_compatibility
- [x] Painter (`tools/blender/paint.py`): gouache dabs, ink lines, warm AO tint
- [x] Palette rebuilt: 60-30-10, warm light and cool shadow ramps
- [x] `light()` toon shaders: cat, prop, surface; hatching, rim, specular band
- [x] Black ink outline shader (#0e0a14), weight, variation, distance clamp
- [x] Sun with real shadows through the window; morning, afternoon, sunset, night moods
- [x] Sunbeams, dust, night glow, rain on glass, paper grain
- [x] Hero sweater (chunky knit, skinned)
- [x] Hero headphones
- [x] Hero F1 helmet
- [x] Hero sculpted bed
- [x] Hero room corner: recessed window, draped curtains, rod and rings, floor, rug
- [x] `qa_expressions`, `qa_turnaround`, `qa_walk`, `qa_room_day_night` looked at and passed: **GATE**

## Phase 2: faces
- [x] Shape keys: ear_droop, ear_perk, ear_back, cheek_puff, squash_wide
- [x] neutral, cool_sassy, starry_awe, grumpy_glare
- [x] ecstatic, shocked_comic, teary_pout, shy_hiding
- [x] smug_mischief, sleepy_drowsy, asleep, dizzy_woozy
- [x] focused_hunt, purr_bliss
- [x] Comic pop-ups: sparkles, sweatdrop, anger mark, heart, note, z

## Phase 3: rig and movement
- [x] Real Skeleton3D hierarchy with Mount_* bones, max 4 influences
- [x] Kitten and Teen meshes, sleek and fluffy
- [x] All 8 cats' coats painted on the new meshes
- [x] Clothes and neckwear skinned; bags and wings mounted on the chest
- [x] Two-bone IK legs with correct pole directions
- [x] Stance paws locked at y = 0; hip and shoulder roll, spine curve, tail lag
- [x] Shadow scaling bug fixed
- [x] Eased cross-fades between every pose
- [x] Limbs and tail stay outside the torso in sit, loaf, curl, stretch, walk
- [x] Turning without crab-sliding; hopping into and out of bed, no teleport
- [x] Calm head, eyes-first glances, stillness
- [x] Idle variety: ear flick, tail curl, groom, stretch and yawn, loaf, roll, watch window
- [x] A* floor grid from furniture footprints; cats keep apart
- [x] Claw-foot tub fit, bed fit, shake-dry with drops

## Phase 4: world, shops, fashion
- [x] Bear, bunny and fox shopkeepers deleted
- [x] Bruno, Clover and Pepper as Cat3D with reactions
- [x] Three dressed walk-in shop interiors
- [x] Items on real surfaces; tap in 3D; single-row carousel; camera dolly; price card
- [x] Stackable try-on; real scale; Today's Special
- [x] Furniture: Y2K set
- [x] Furniture: Goth/Grunge set
- [x] Furniture: Skater set
- [x] Furniture: Cutesy set
- [x] Fashion: Y2K line
- [x] Fashion: Goth/Grunge line
- [x] Fashion: Skater line
- [x] Fashion: Cutesy line
- [x] Christmas hat, one piece
- [x] Snow globe with snow inside the glass
- [x] Five helmets: Verstappen, Senna, Schumacher, Antonelli, Leclerc
- [x] 8+ bowls
- [x] 8+ toys with their own play animation
- [x] Town: new storefronts, night windows, strolling neighbours that wave

## Phase 5: comet and daily care
- [x] Twilight lookout and crystal comet, three-tap crack, kitten reveal
- [x] Style persona from clothes changes behaviour, with blends
- [x] Four-step feeding with pieces in the bowl, chewing, whisker lick
- [x] Thought bubbles with icon and words; subtitles for Glagolitic
- [x] Gift opening with reward card
- [x] MEOWMONEY code, +10,000, repeatable
- [x] Petting sweet spots with purring
- [x] Interactive furniture
- [x] Friendship level 1-10 and favourites
- [x] Cats interact with each other
- [x] Growth moments, Cat Diary, stamp card
- [x] Drag to orbit the room camera

## Phase 6: games
- [x] Crashy Cats
- [x] Icy Tower with the exact jump, wall and combo rules, tested
- [x] Zoomies: hallway dash
- [x] Paw Duel: same phone and Wi-Fi

## Phase 7: checks and export
- [x] qa_expressions
- [x] qa_turnaround
- [x] qa_walk
- [x] qa_room_day_night
- [x] qa_multicat_bath
- [x] qa_stores_town
- [x] qa_hatch
- [x] qa_games
- [x] 60 fps on this PC, logic and bots pass
- [x] Fresh CatPet.apk
- [ ] On a real phone (needs a person with a phone)

## To raise with the owner
- Real drivers' names, numbers and liveries: fine for private play, needs permission or a change before a store release.
- The names Icy Tower and Crashy Cats belong to existing games: same.
