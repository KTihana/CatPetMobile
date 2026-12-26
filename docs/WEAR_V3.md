# How clothes hang on a cat (v3)

Owner: `fit`. Everything here is worked out in `src/cat.gd` (`_apply`), numbers per age and build live in `assets/models/wear_fit.json` (written by `python tools/blender/garment.py fit`).
Builds: kitten, teen, adult x std, fluff. Only spooks is `fluff`; every other cat uses `std`. The head is the same size at every age, so hats and glasses need one model.

## Building
`bash tools/build_clothes.sh id id ...` builds a body or neck piece in all 6 sizes, from `garment.py` or `garment3.py` (it finds both; both fill the same table `G_`). Start `garment3.py` with `from garment import *` and add pieces with `@garment` or `G_['id'] = ...`. Hats, glasses, wings and bags are ordinary props: `python tools/build_assets.py id`.

## Neckwear: a rigid ring
`G_['my_collar'] = neckwear('my_collar', adds)`. Never skinned to the body any more. `adds(B)` returns pieces `(name, field, colour, paint or None, gloss, softness)` in ring space: x ahead, y left, z up along the neck, origin in the middle of the ring.
- `B.k` size factor, `B.R` inner radius (fur stops there), `B.nb` = origin, `B.ax` = up, `B.fr` = ahead, `B.ring(u, th, n)` = n points of a true circle at height u, th outside the fur, front first. `band(B, u, half, th)` = a strap. `links`, `beads`, `bowat`, `tie`, `collar`, `necklace`, `flat` all work here.
- The first word of a piece's name says what it hangs from:
  `bell`, `charm`, `oring`, `patch`, `tail` alone = **swings** from the front (`patch` and `tail` bend softly from their top, for bandanas and scarf ends) · `tail1`, `tail-1` = two ends that swing on their own (bows) · `row1` = a long row: take its points from `B.row(th, n)` (a flat circle). In the game it is a rope of 16 links that hangs down the front of the chest by gravity and rests on the body or the floor (it is meshed apart from the other pieces, so it can never be welded to them; a pendant with no room to hang lies down on the floor); a charm goes with its front link · `end...` = ends at the nape · anything else = the rigid ring.
- Hang things straight down (-z) from the front; the game lets gravity turn them, keeps them off the chest and the floor.
- The cat's fur and any garment under the ring are pinched in to the ring's inner radius by the shaders (`cinch.gdshaderinc`), so a ring can not sink in. Over a garment the ring grows by 5 cm.

## Garments (cat: body)
`Garment(id, colour, thick, hem, sleeve, neck, ...)` as before: hem 0 rump .. 1 chest, sleeve 1 elbow .. 2 wrist, 0 none, neck = share of the neck.
- **Body masking**: under the cloth the cat's skin shrinks (up to 5 cm, fading out over 5 cm before each edge), and from about 15 mm inside each edge it is not drawn at all. Only the fur round the root of the tail is always drawn, so a tail hole shows fur; let the cloth round such a hole keep the `Tail_01` weights of the skin under it, or the hole drifts off the tail when the cat curls up. So a garment must be closed: a hole or slit shows nothing behind it. It follows hem, sleeve and neck by itself. If your piece covers something else (a skirt that only starts at the waist, long legs), pass `cover=(hem, sleeve, neck)` with what is really covered. Never claim more than the cloth hides.
- Clearance: `thick` .032 or more for knits, .026 at least for thin cloth. Loose extra parts must stand .01 off the cloth.
- Near the neck opening cloth follows the neck as one stiff piece, so collars and lace keep their shape (a piece named `collar` wholly); a piece named `hood` rides on the chest.
- Only the weights changed? `python tools/blender/garment.py weights id:adult:std ...`, then export; shape and paint stay.
- After building run `python tools/blender/garment.py fit` once (build_clothes.sh does it too).

## Wings (cat: back, id starts with `wings`)
Props, same frame as `wings_angel`: x right, y up, -z behind the cat, 1 unit = 0.49 m. **Roots at x = +-.06 to .10, y = 0, z = -.30**; that point is put on the skin between the shoulder blades, sunk 1 cm. Spread out and up from there: tips about x 1.2 to 1.4, highest point y .6 to 1.0, nothing lower than y -.45, and keep everything at z <= -.28 (in front of that is the cat). Both sides mirrored. Leave the middle |x| < .05 empty or fill it with a small flat hub (|y| < .16).
The game leans them back, beats them softly and lays them flat when the cat rolls over. `wings_bee`, `wings_cyber`, `wings_steam` need nothing in code. The plane of the wings should be close to z = -.30 .. -.50.

## Bags and other things on the back
Same frame, the back's skin is at z = -.26, y runs from tail to head. `"straps": "colour"` in the list adds straps. `umbrella`: same frame, the stick may rise along -z.

## Hats and glasses
Head units: 1 = the head's size, origin in its middle, face to +z, y up. `_head(p, grow)` in `props_wear.py` is the biggest head there is: stay outside `grow=.02`. Ears: `earcut`, `earslot`, `earrims` make the openings. List field `"ears": 1` = ears come through, so they are kept still.
Eyes are drawn with half axes .262 x .318 (kittens 12 % more) round x +-.475, y -.10. A lens should cover that; list your glasses in `BEHIND` in `src/cat.gd` with the largest eye scale that stays inside the rim. Lenses get painted streaks and `gloss=0`: the game's own glint turns into a white blotch on a large flat lens. Rims may shine.
