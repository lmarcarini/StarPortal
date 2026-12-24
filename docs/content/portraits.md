# Staff portraits and 2D-HD sprites

Owner decisions, 2026-11-20. Every member of staff gets a procedural pixel-art portrait and a matching full-body sprite, generated from one seeded appearance record. No hand-drawn art yet; hand-drawn part sheets can replace the code-drawn parts later without changing the record.

## Style (keep)

- Pixel art, late-90s military science fiction. Muted palette, dark outlines, readable at a glance, not cartoonish.
- Solid colour blocks with selective shading and small highlights. Dithering only for shadow and texture (stubble), never as a general fill; the background is a smooth dark navy gradient.
- Eight colour tones per material, from the darkest line to the highlight. Skin shadows turn red, cloth and hair shadows turn toward blue, and neither may turn yellow or green. Lines never lighter than 26 % lightness (pale skin must not get a yellow edge).
- Heads, shoulders and limbs are lit forms painted in flat bands of colour (2026-12-23), not flat shapes with an outline drawn round them. The contour is dark toward the light, with a thin cool edge light on the shadow side.
- Light from the upper left.
- Rendered at native size, shown with nearest-neighbour scaling only, at whole multiples.

## Sizes

| Asset | Native | Typical display |
|---|---|---|
| Portrait | 96×96 | 288×288 (3×) in the Office and dialogue; 96×96 or 192×192 on cards |
| Full body | 128×256, transparent | Sprite3D in the 3D stations (2D-HD) |

## The appearance record

Generated once at hire from the staff member's seed, stored with the staff member (plain data in the sim, no images). The portrait and the sprite are drawn from it by the UI and cached.

- **Sex**, **age** (young adult, adult, older), **skin** (six tones), **hair colour** (nine plus three greys; older staff often grey).
- **Head**: round, oval, square, long; **jaw**: narrow, broad, angular.
- **Eyes**: small, round, narrow; **brows**: straight, angled, thick; **nose**: short, long, wide; **mouth**: thin, wide, neutral.
- **Facial hair**: clean, stubble, moustache, beard (men; young staff no full beard).
- **Hair**: military cut, buzz, side part, messy, curly, receding, bald, long, ponytail, bun. Hair is its own layer (back and front), independent of the face.
- **Accessory**: none, glasses, eye patch, scar.
- **Uniform variant** by field:
  - Military: standard, officer, expedition, casual, command.
  - Science: lab coat, shirt and tie, overalls, casual.
  - Engineering: coverall, high-visibility vest, work jacket, casual.
  - Office: suit, shirt and tie, sweater, blazer.
  - Medicine: scrubs (stethoscope), lab coat, field fatigues (red-cross patch).

Each field keeps an accent colour so a squad reads at a glance: Military red patch, Science blue, Engineering orange, Office brass, Medicine pale badge.

Aliens (Allied tier) are out of scope here; they get their own part sets later.

## Reference

- Prototype generator: `tools/portraits/pixel_portraits.py`, `tools/portraits/pixel_bodies.py` (Python, PIL, numpy). The Godot version must reproduce its look, not its exact pixels.
- Reference sheets: `docs/reference/portraits_sheet.png` (20 portraits at 3×, columns Military, Office, Science, Engineering, Medicine) and `docs/reference/bodies_sheet.png` (portrait and full body side by side).

## How the Godot painter works (2026-12-23)

- `PortraitHead` turns the record into measures, `PortraitSkull` raises and sinks the features in a relief (`PortraitRelief`) and lights it, and `PortraitTones` turns the light into flat bands. Eyes, brows, lips and wrinkles are drawn over it (`PortraitPartsFace`).
- Hair (`PortraitHair`, shapes in `PortraitHairStyle`) is a dome a little larger than the skull, parted into locks; curls are small lit balls.
- Garments (`PortraitOutfitKit`) all take the light of one torso (`PortraitTorso`), so they lie on the body.
- Women have a narrower jaw, a softer brow, a smaller nose, larger eyes and fuller lips; older people have folds and wrinkles; "build" sets the shoulders.
- On the two darkest skin tones, blond and red hair colours are mixed toward dark brown when drawn. The record keeps its value.
- The body sprite uses the same tones. Limbs are chains of round, tapering joints (`BodyLimbs`), shapes are bit rows (`BodyShape`) measured in units of two pixels, and the uniform's details (`BodyUniform`), the face (`BodyPartsHead`) and the hair (`BodyHair`) are drawn at the full 128×256.
- From the front the body wears the portrait's own head, reduced to 77 % (`BodyFace`). From the side and back the head is drawn to the same measures, hair light, clipped sides, age lines and scar.
- The contour runs only round the whole figure. The torso and sleeves take one light at the shoulders and part from the armpit down, as in the portrait.
- An animation of the body sprite is drawn the first time it is played, not with the whole sheet.

## Places behind a caller (owner, 2026-12-24)

On the portrait window (a call, the team report) the navy ground gives way to the place the speaker is in. `CallerPlace` decides which, `PlaceBackdrop` supplies the picture.

| Who | Place |
|---|---|
| A team hailed or calling from an expedition, an alien on their own world | That world: the 3D set the Drone films, by its own light, seen from the ground with the Ring over the speaker's shoulder |
| A leader who has just come home (the call about finds, the team report) | The Gate hall |
| The Committee's liaison | An office in the capital |
| The unknown caller | A dark room, street light through blinds |

- A speaker who is always in one place has it in their `PortraitDef.place`; everyone else is where the call comes from.
- Pictures are 128×128, drawn at the portrait's own scale, so both have the same pixels. The place keeps still while the speaker breathes.
- A world is rendered once, while the link opens, reduced to 128×128 and toned down so the face stands out. The three fixed places are `art/portrait_places/`, made by `tools/portraits/places.py`.
- `PortraitDef.in_shadow` sets a pixel portrait against the light (`PortraitShadow`): only the outline shows. The unknown caller uses it, because who they are stays open until Act 2.
- Portraits on files and cards (Personnel, candidates, face tiles) keep the navy ground.

## Known gaps in the prototype

All four are handled in the Godot painter; the list is kept for the Python prototype.


- Shoulders read as a flat slab: round them.
- Hair tops read like caps: add a few strand clusters and an irregular silhouette.
- Faces are frontal; a slight three-quarter turn is wanted later.
- Full bodies are thin and stiff: broaden the build, add sex and build variation, and give them frames (idle 2, walk 4; front, back and side, side mirrored).
