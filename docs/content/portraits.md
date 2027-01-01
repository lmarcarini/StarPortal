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

- **Sex**, **age** (young adult, adult, older), **ancestry** (one people or two, see "Ancestry"), **skin** (six tones), **hair colour** (nine plus three greys; older staff often grey).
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

Other peoples have their own generators: see "Other peoples" below.

## Reference

- Prototype generator: `tools/portraits/pixel_portraits.py`, `tools/portraits/pixel_bodies.py` (Python, PIL, numpy). The Godot version must reproduce its look, not its exact pixels.
- Reference sheets: `docs/reference/portraits_sheet.png` (20 portraits at 3×, columns Military, Office, Science, Engineering, Medicine) and `docs/reference/bodies_sheet.png` (portrait and full body side by side).

## How the Godot painter works (2026-12-23)

- `PortraitHead` turns the record into measures, `PortraitSkull` raises and sinks the features in a relief (`PortraitRelief`) and lights it, and `PortraitTones` turns the light into flat bands. Eyes, brows, lips and wrinkles are drawn over it (`PortraitPartsFace`).
- Hair (`PortraitHair`, shapes in `PortraitHairStyle`) is a dome a little larger than the skull, parted into locks; curls are small lit balls.
- Garments (`PortraitOutfitKit`) all take the light of one torso (`PortraitTorso`), so they lie on the body.
- Women have a narrower jaw, a softer brow, a smaller nose, larger eyes and fuller lips; older people have folds and wrinkles; "build" sets the shoulders.
- Skin, eye and hair colours are drawn from the person's family (`AncestryRules`, "Ancestry" below): rare combinations stay rare, but never impossible.
- On the two darkest skin tones, blond and red hair colours are mixed toward dark brown when drawn. The record keeps its value.
- The body sprite uses the same tones. Limbs are chains of round, tapering joints (`BodyLimbs`), shapes are bit rows (`BodyShape`) measured in units of two pixels, and the uniform's details (`BodyUniform`), the face (`BodyPartsHead`) and the hair (`BodyHair`) are drawn at the full 128×256.
- From the front the body wears the portrait's own head, reduced to 77 % (`BodyFace`). From the side and back the head is drawn to the same measures, hair light, clipped sides, age lines and scar.
- The contour runs only round the whole figure. The torso and sleeves take one light at the shoulders and part from the armpit down, as in the portrait.
- An animation of the body sprite is drawn the first time it is played, not with the whole sheet.

## 3D people (owner, 2026-12-30)

Staff are 3D figures everywhere, and their portraits are photographs of those figures. "3D PEOPLE" on the Graphics page (`display/people_3d`, on by default) brings the drawings back.

- **Where:** the Gate hall, the base's cut-away, the Drone's picture, the Personnel list and page, candidates, the faces on team and room keys, and human callers. Other peoples are 3D too when they call ("Other peoples" below).
- **Loading:** `PeopleWarmUp` reads the models and pictures behind the loading screen, draws a woman and a man in each view, and photographs the staff. `PersonJob` puts each person together on another thread, so nobody stops the game when they appear.
- **Framing:** the camera aims at the middle of the face as the person stands, since the pose leans. 3D heads are larger than the drawn ones, so the small faces have crop windows of their own (`StaffPortrait.PHOTO_FACE`, `PHOTO_ROWS`), from the hair to the chin.
- **Waiting:** until a photograph is taken its empty ground shows. The drawing never stands in for it, because the change flickers.

## Moving faces (owner, 2027-01-01)

On a call and in the team report the person is filmed instead of photographed: they breathe, blink, look about, turn their head, wear the mood of what is said and speak with the sound of their voice.

- **Where:** `PixelPortrait`, once `PortraitWindow` tells it to `come_alive`. Stills, the caller on the Ring's screen, files, cards and the drawn portraits ("3D PEOPLE" off) do not move.
- **Filming:** `LivePortrait` is a room of its own with the near figure, 30 pictures a second, and none off the screen. The photograph shows until the first one is there.
- **Moves:** `FaceMoves` makes eight shapes of the head when `PersonJob` puts a live person together: jaw, wide, smile, frown, raise, knit, grieve, blink. They are worked out from a few places of the face (`FaceMarks`) and the rims of the eyes (`FaceLids`), so every face has them and no model file changes. `FaceMouth` adds teeth and a tongue.
- **Acting:** `FaceActing` holds how far each move goes for each mood, and when to blink and look.
- **Other peoples:** the Ossar and the Kindred speak and show every mood. The Oru's mouth is a crease: it moves and does not part. The Ushen have no lids and a covered mouth, so only their eyes and head move.
- **Reduced motion** keeps the expression and the mouth, and stops the rest.
- **Moods:** neutral, pleased, wary, angry, worried, sad, surprised, pained (`ConversationNodeDef.MOODS`). A new mood needs an entry in `FaceActing.MOODS` and `PixelPortrait.LIGHT`.
- **Who decides the mood:** the line in `data/conversations/`; for a hailed team, where it is (`TeamVoice.HAIL_MOODS`); for the team report, `DebriefOutcome.mood`: the dead first, then the leader's own wound, the others', and how the job went.

## Ancestry (owner, 2026-12-30)

Faces come from specific places, never from "European" or "East Asian". Each person's family is one people, or two for about a third of the staff.

- Peoples: Italian, Portuguese, Irish, German, Russian, Lebanese, Japanese, Chinese, Korean, Peruvian, Indigenous Amazonian (Brazil), West African, Indian. `AncestryRules.PEOPLES` holds how common each is and its skin, hair and eye colours.
- Someone with two families has a skin tone between theirs, and half of each one's face.
- A few surnames tell the family most of the time (`SURNAMES`: Arai, Haddad, Rossi...). Portuguese surnames tell nothing, because in Brazil people of every family have them.
- The record holds `ancestry` and `ancestry_two`. A record from an older save has neither; its family is worked out from its skin and stays the same.
- 3D faces: `PersonAncestry` holds the shapes of each people's face, its undertone and how often it is freckled. Everyone differs a little from the recipe. Show peoples by many small features together; never by slanted or closed eyes, or one oversized feature.
- About a quarter of the staff have one to three moles. Freckles are commonest among the Irish.
- The 2D portraits follow the colours and the hair, not the face shapes.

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

## Other peoples (owner, 2026-12-24)

Every people has a generator of its own, in place of the grey placeholder figure. The art is the staff's: 96×96, lit forms in flat bands, light from the upper left. A `PortraitDef` of kind `alien` names the `people`, the `role` and a `seed`; `AlienLook` rolls the record from them and `PortraitPainter` hands it to the people's painter (`src/ui/portrait/alien/`).

| People | How they look | Roles | What differs from one to the next |
|---|---|---|---|
| Ushen | Tall and stooped, the back rising behind the head. Skin like bark that splits into a broken crown. Large dark eyes, no nose. A cloth over the mouth, because a Ring is near whenever we see them | `tender`, `lampbearer` (a lit lamp in four long fingers), `elder` (a taller crown) | Bark, lichen, crown, eyes, cloth, robe, width |
| Oru | Low and broad, no neck, smooth wet skin, dark above and pale at the throat, small eyes far apart, a very wide mouth, a fin at each side of the head. They wear what they trade | `trader`, `boatman` (no whiskers, one string of beads), `matriarch` (coins on the brow, three strings) | Skin, markings, fins and their rings, eyes, coat, beads, width |
| Ossar | Heavy and grey, bone plates on brow, cheeks and chin, slits for a nose, small gold eyes in deep shadow. Bone, bronze and liturgical gold | `warden` (a bronze Ring behind the head), `envoy` (a mitre with chains), `acolyte` (a hood) | Skin, eyes, the crest on the skull, jaw, robe, width |
| Kindred | Human, drawn by the staff's painter in homespun, a woven shawl and an amber pin | `elder` (long grey hair, wool collar, ochre on the cheekbones), `weaver`, `carter` | Everything a person's record holds, and the colours of the hearth |

- `AlienForm` raises any outline as a lit form, `AlienGarb` gives a torso under any shoulder line, beads, rings of metal and lamp light. A new people needs its traits in `AlienLook`, one painter and one line in `PortraitPainter`.
- The Ushen's covered mouth, the Ossar's worship of the Ring and the Oru's trade goods come from the story, so keep them when changing the art.
- Sheet of all four: `godot --headless --path . res://tools/portraits/aliens.tscn -- out.png`; the picture kept for reference is `docs/reference/aliens_sheet.png`.
- **In 3D:** every people also has a whole 3D figure, and with "3D PEOPLE" on their portrait is its photograph. The traits, roles and colours are the drawing's, from the same record.
  - Ushen, Oru and Ossar: `art/3d/aliens/`, sculpted by `tools/aliens/`. `AlienFigure` picks the pieces, `AlienInks` the colours. They have the staff's skeleton with other proportions, so they stand and walk by the same code; they have no other movements yet.
  - Kindred: the staff's own bodies and faces in a tunic. `KindredFigure` adds what they wear over it (shawl, wool collar, amber pin, kerchief, straps, belt), and an elder's ochre is part of the skin's shader.
  - Their models are read when one of them first calls, not behind the loading screen; only the Ossar of the Gate hall are.
  - Sheet: `godot --path . res://tools/aliens/capture.tscn -- out.png faces` (or `bodies`, `turn`, `walk`), with a window.
- **In the Gate hall:** intruders are 3D Ossar (`OssarIntruder`), a warden ahead of acolytes. They walk out of the horizon, down the ramp and out at the blast door. With "3D PEOPLE" off they are mannequins, because there are no full-body sprites of these peoples.

## Known gaps in the prototype

All four are handled in the Godot painter; the list is kept for the Python prototype.


- Shoulders read as a flat slab: round them.
- Hair tops read like caps: add a few strand clusters and an irregular silhouette.
- Faces are frontal; a slight three-quarter turn is wanted later.
- Full bodies are thin and stiff: broaden the build, add sex and build variation, and give them frames (idle 2, walk 4; front, back and side, side mirrored).
