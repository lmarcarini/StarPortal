# Art and Audio Direction

## Visual direction

The look is Cold War bureaucratic science fiction: pre-rendered rooms with baked light, pushed toward the restricted palettes, heavy shadows and blunt shapes of Papers, Please.

- **Restricted palettes.** Each area has four to six colours plus one accent. Colour carries meaning, and the player learns it.
- **The Ring's blue** is the only saturated blue in the game. When it appears, something is open, or it is the charge that opens it (the arc in the overlay's Ring).
- **Grit over shine.** Grain, slight dithering, worn paint, stencilled labels.

| Area or faction | Base tones | Accent |
| --- | --- | --- |
| Base interior | Concrete grey-green, olive | Sodium-lamp orange |
| Command and analysis | Off-white, cork brown | CRT green |
| The Ring | Gunmetal | Event-horizon blue |
| Alarms and incursions | Darkened base tones | Klaxon red |
| Ossar | Bone, bronze | Liturgical gold |
| Halvane | Pale stone | Soft violet |
| Kindred | Earth, textile colours | Hearth amber |
| The Murmur | Desaturated everything | A blue that is slightly wrong |

## Pre-rendered pipeline

Rooms and characters are modelled in Blender and rendered to sprites. This gives rich lighting at the cost of a 2D game, which suits low-end PCs.

1. **Model** each room in Blender on a shared grid, so every room fits a slot.
2. **Render** with a fixed straight top-down orthographic camera for base rooms (warm sodium lighting, concrete, furniture visible from above); staff are dots on the plan, full sprites only in the Gate Room and cutscenes (the Gate Room view is a fixed perspective shot through the control room glass) at twice the target size, with baked lighting.
3. **Post-process** in a script: palette quantisation, light dither, grain. The script is the same for every asset, so the style stays consistent.
4. **Export** variants per room: idle, active, damaged, alarm-lit.
5. **Characters:** one rigged base body with swappable uniforms, rendered as sprite sheets facing left and right, with walk, work and idle cycles.
6. **Lighting in engine:** 2D lights and tinted overlays for alarms, power cuts and the Ring's glow.

Art arrives in three stages, each replacing the last file for file with no code changes: grey-box placeholders now, Claude-generated Blender art later in development, and a commissioned artist only if the game proves promising.

## Drone feed and cutscenes

The drone feed is the one place the game goes first-person, and its low fidelity is the point: the player sees an alien world through a cheap government camera.

- **Feed rendering:** low-poly 3D, at most about 20,000 triangles per scene, in a 320 × 240 SubViewport.
- **Feed shader:** scanlines, chroma bleed, noise, and interference that rises as the signal weakens. Overlays show a timecode, battery, signal strength and scan prompts.
- **Feed scenes:** procedural worlds are assembled from biome kits and prop sets; story worlds are built by hand.
- **Cutscenes:** mostly pre-rendered stills with parallax layers, voice and radio audio. Short videos are kept for the biggest moments: the opening (1958, the Ring dug out of the salt at Gallow, then the Ring in Site CAIRN today; it plays on New game with the game already loaded behind it, and can be skipped), the first lock, the first Ninth Seal dial, and the Tenth Seal.
- **Budget:** 8 to 12 cutscenes across the campaign.

## UI and typography

The interface looks like government equipment, not paperwork: panels, dials and labels, with documents kept to the Archive for players who want them.

- **Materials:** CRT panels, stencilled labels, label-maker tape, toggle switches and rubber-stamp confirmations for irreversible actions.
- **Fonts:** IBM Plex Mono for terminals and data; Gemunu Libre for labels and headings (squared letters, owner 2026-12-25: a face other games do not use). All use the SIL Open Font License.
- **Readability:** body text at least 16 px at 1080p. A UI scale setting runs from 80% to 150%.
- **Status:** colour plus shape or icon for every status, so it reads without colour.
- **Main menu:** large letters straight on a full-screen picture, over a dark shade on the left. The first picture is the Ring half buried in the salt. Once a team has come home, the menu shows a world the newest save has visited, live in 3D at dusk with the Ring open, and another one each time; its name stands in the bottom right corner. Nobody is seen in either picture. Words keep a contrast of at least 4.5 to 1 with what is behind them. Lists and settings open on a steel plate.
- **Splash:** black, the Ring with light running round its lamps, and the title under it. The window opens on a still of it, and it stays over the main menu until the world behind the menu is ready, for 3 seconds at most. Any key or click goes straight to the menu. It shows once, when the game is started, not on the way back from play.
- **Loading screen:** black, with a small Ring in the bottom right corner whose lamps light one after another, and one gameplay tip on its left. It covers the load between the main menu and play: before the opening video on New game, and straight into the base for a save or a scenario. Tips explain how to play and never name a people, a place or a turn of the story.
- **Glyphs** are drawn as clean vector icons in the UI, matching the carved versions on the Ring.

## Audio direction

Sound sells the weight of the Ring and the isolation of the base; the dial sequence is the game's signature sound and gets the most care.

- **The dial:** heavy mechanical clunks for each seal over a rising hum, then the event horizon's burst. Nine and ten seals add layers that sound like strain.
- **Radio:** key lines are fully voiced through a band-pass filter, with static that grows with distance and danger. Other lines voice only their opening words, then continue as text.
- **Base ambience:** changes with depth. The surface is wind and vehicles; the deep levels are ventilation and the Ring's low drone.
- **Alerts:** a klaxon for incoming wormholes, a distinct tone for each auto-pause reason.
- **Music:** a hopeful, grand, military orchestra: one piece for the main menu, a driving one under play that is toned down while the base has no power, an eerie one for the artefact screen, none on Drone footage ([m17-sound.md](../content/m17-sound.md) section 7). Adaptive layers for tension and incursion can follow.
- **Factions:** each has a sonic motif, such as Ossar choral drones or Halvane glass tones.

**Voice in two languages.** Key lines are recorded in English and Brazilian Portuguese. Opening-words clips are short, so both languages stay affordable.
