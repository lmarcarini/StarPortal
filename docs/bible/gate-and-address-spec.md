# Gate and Address Spec

## Glyphs and the hidden address math

Every address is real geometry: a player who maps the galaxy can derive addresses, but the campaign never requires it.

- **Anchors.** The home domain has 36 anchor points, each a star cluster at a fixed 3D position. Glyph *i* stands for anchor *i*. Each glyph's artwork is a mark of the builders' alien script, not a picture: a base stroke with one small mark, drawn in neon on the dial device. Glyphs carry no names in the dialling interface.
- **Worlds.** Every Ring-bearing world has a 3D position in the same space.
- **Address rule.** From a dialing Ring with origin glyph *o*, take the 35 anchors other than *o*. Sort them by distance from the destination world, nearest first. The first seven are seals 1 to 7; seal 8 is *o*.

```latex
\text{address}(w, o) = \big(\, a_1, a_2, \dots, a_7,\; o \,\big), \quad a_k = \text{the } k\text{-th nearest anchor to } w,\ a_k \neq o
```

Three consequences drive the puzzles:

1. **Neighbours look alike.** Worlds close together share most of their first seals, so "near world X" is a real clue.
2. **Addresses depend on where you dial from.** The player never handles this: the console always fills seal 8 with CAIRN's own mark, and every address the player finds arrives already written for CAIRN. The origin matters only in rare story moments, such as a team dialing home from another Ring.
3. **The space is enormous.** There are 35 × 34 × … × 29, about 3.4 × 10¹⁰, possible 8-seal sequences, and only a few hundred worlds have Rings. Random dialing essentially never locks.

The world generator enforces a minimum spacing so no two worlds share an address. Authored story worlds are placed in the same space, and a content tool checks their addresses stay unique.

## Eight, nine and ten seals

Each extra seal is a new layer of the same rule; the player learns the ninth in Arc 4 and makes the tenth in Arc 7.

| Seals | Structure | Reaches | Unlocked |
| --- | --- | --- | --- |
| 8 | 7 coordinates + origin | Any Ring in the home domain | Prologue |
| 9 | 7 coordinates + domain glyph + origin | A Ring in another domain | Arc 4, "Ninth Seal" |
| 10 | 7 coordinates + domain glyph + Keystone + origin | The one place the Anteri went | Arc 7, "Tenth Seal" |

- **Domain glyph.** Each foreign domain is named by one of the 36 glyphs and has its own 36 anchor positions. The seven coordinates are computed against that domain's anchors. The same glyph therefore means different things in different seal positions, which is why the ninth seal stays hidden so long.
- **Domains in the campaign:** home, Halvane Refuge (Arc 4), and Ossar Cradle (optional, late). Procedural domains are out of scope for launch.
- **Keystone.** A 37th glyph that is on no Ring. It is crafted from anterite in Arc 7 and mounted in a cradle built onto CAIRN's Ring. Only one valid 10-seal address exists.

## Dialing, outcomes and energy

A dial is a bet of stored energy: the capacitors must hold the full lock energy before seal one, and how much comes back depends on how far the dial got.

The player enters an address, the seals engage one by one over two in-game minutes, and the Ring reports one of four outcomes:

| Outcome | Meaning | Energy spent | What the player learns |
| --- | --- | --- | --- |
| No gate | No Ring at those coordinates | 10% of lock energy | The address is wrong |
| Blocked | A Ring exists but is buried, busy or shielded | 25% | A Ring is there: the coordinates are right |
| Lock | Wormhole open | 100%, then the open drain | Nothing yet; probe it |
| Hostile lock | Wormhole open, far side guarded | 100%, then the open drain | The far side may answer, or come through |

**Lock energy** grows with distance and with the number of seals:

```latex
E_{lock} = E_{base} \times \left(1 + \frac{d}{d_{ref}}\right) \times M_{seals}
```

| Tunable | Starting value |
| --- | --- |
| E\_base | 300 MWh |
| d\_ref | 10,000 light years |
| M\_seals | 1 for 8 seals, 25 for 9, 400 for 10 |
| Open drain | 20 MWh per hour from the capacitors (8 seals), 200 MW (9), set by the story for 10 |
| Starting plant | Diesel, 30 MW output |
| Starting storage | None. The first capacitor bank (400 MWh) is built as a room anywhere on the base (the Gate Room's Build capacitor bank button leads to the nearest free spot) before the first dial; it charges at the power the player allocates to it |

At these values an early dial needs most of a day's spare output to charge. An open wormhole drains the capacitors and closes when they run empty, so holding one open means keeping enough plant output on charging. What goes through it also wears it down ([game-design.md#time-real-time-with-pause](game-design.md#time-real-time-with-pause), Instability). Dialing nine seals before the Halvane tap means tapping the national grid, which causes a regional blackout and an Exposure spike. Incoming wormholes cost the dialing side, never CAIRN.

**Seal telemetry**, an early Gate technology, improves No gate results. It reports how many glyphs of the attempt appear in the nearest real address. This gives deduction a hot-or-cold signal without making brute force viable.

## Where addresses come from

Every story address comes from a hand-made puzzle: a document or object, usually read together with a second one, that gives the address once understood. The rest of the network opens up by exploring.

| Source | What the player holds | Example |
| --- | --- | --- |
| Field notes and carvings | A written note plus an image or object it describes | Prologue: a 1958 survey note and a rubbing of carvings near the Ring |
| Faction gifts | An object whose design encodes an address | A Halvane tapestry whose border is a star chart |
| Artefacts | Markings on something brought back through the Ring | A tablet whose rim repeats seven glyphs in the order of a ritual it describes |
| Dossiers | Government files about a world, sometimes with a fragment of its address | A Directorate file on a site glimpsed in 1961 |
| Captured records | Another power's own logs | A dial log taken from an Ossar device |
| Far Ring logs | The far Ring's log of its recent dials | Copied by an Archaeological expedition (an analyst leads) on its first successful trip to the world; a Drone Ring-scan module reads deeper (M9) |

**Field-found addresses.** The \~300 procedural worlds have no puzzles. When an Archaeological expedition comes home from a world, it has copied that world's far Ring log: two to four nearby addresses go into the Address Book, already written for CAIRN. Ruins sometimes give one more. Story puzzles open new regions; expeditions fill them in, so exploring means sending people through (M9, owner 2026-11-28; the full address-reward plan comes later). The far console that could be read from the open portal is gone.

**Every clue is true.** Sources can lie about politics, motives or what waits on the far side, but never about an address.

## The opening puzzle

The first address is a tutorial in disguise; the second is the first real puzzle. Full text and solutions: docs/content/m15-puzzles.md (approved 2026-10-23).

- **SILL, the start address.** The liaison's excavation photo shows the sill stone's carvings, and the player reads the address from it. This replaces the earlier 1961 order and Pell sketch puzzle. The capacitor bank is still built before the first dial.
- **LINTEL, the opening puzzle.** Ellery's 1958 survey note and a rubbing of the buried lintel's carvings arrive on SILL's first lock. Neither alone gives the address; read together they do.
- Both worlds are thin-air worlds with no living aliens, and the first of the Waste, where danger rises with depth (docs/content/act1-locations.md): SILL answers the Prologue's question, "can the Ring be dialed safely?" MILESTONE and STILLWATER follow as puzzles 3 and 4.

On every first lock the Drone's photo brings back the horizon record, which carries the next puzzle's pieces.

## The dial console

The dial console is where the player builds and dials an address; it replaces the Workbench and the Gate Room's address entry.

- **Palette and slots.** The 36 glyphs sit on a palette; the player drags a glyph to a slot, or clicks it to drop it into the first empty slot (gamepad: the same with A); clicking a placed glyph removes it. Seven slots take the address; seal 8 shows CAIRN's mark and cannot be changed.
- **Highlight.** A glyph already placed is highlighted on the palette. There are no other aids: no counters, no rule-outs, no candidate lists.
- **Charge.** The console shows only the stored charge, never what an address needs. If the bank holds too little, the Ring will not turn and the console says so, without numbers. Knowing the cost before dialing is a later upgrade (the lock estimator). The Dial button is a hold-to-confirm.
- **Address Book.** A narrow side panel, collapsed by default (from M2 a view of the Archive's Worlds), listing every address the player has found or dialed, with its source document, the world's name once known, the last outcome and the player's own note. It can be searched by glyphs (pick some glyphs to see the addresses that contain them), by world or by source, and one click loads an address into the slots. Dialing an address that has already failed asks for confirmation.

## The dialing sequence and an open wormhole

Dialing is a short, skippable sequence; an open wormhole then gets its own clear screen.

1. **Sequence.** The Ring turns and the seals light one by one over two in-game minutes. Time is held while it plays (a `cutscene` hold), so nothing else happens. Skipping jumps to the result.
2. **Result.** No gate and Blocked show a short result card with what the player learns. A lock opens the wormhole screen.
3. **Wormhole screen.** After the sequence the Ring shows the open wormhole, and it stays visible while open. There is no modal: the player clicks the portal itself, and its actions sit around it (hail, send the Drone, send a team, close), with the destination, the time left of 60 minutes and the power drain beside it. A lock always drops the clock to 1×, so an open wormhole never runs out by accident at high speed; the player may speed up again on purpose.
4. **One at a time.** The Ring holds one wormhole. While it is open, the console cannot dial and says why.

## Probing the unknown

A lock tells the player nothing about the far side; something must go through first, and what goes through decides what comes back. The Drone does this job (design: docs/content/location-record.md, step 2 and 3). It replaces the pole camera, the sample canister and the MOTH.

| Probe | Cost | Gives |
| --- | --- | --- |
| Drone | Cheap, researched first | A wide photo and a sky photo of the far side, which go into the location record. Each module added later brings back more on every flight |
| Rover (mid-game) | Moderate | Hours on the ground, heavier sensors, can be recalled later |
| Nothing | Free | Close the wormhole and keep the address for later |

The Drone can fail or be lost: a small risk at Moderate threat, a real one at High. Sending it is optional; a team may go without a flight. Drone modules add what each flight reads:

- **The far Ring:** its log of recent dials is copied by an Archaeological expedition (M9); a Drone Ring-scan module reads the older log, one or two addresses more.
- **The sky:** a photograph for the Archive, which some story puzzles use.
- **Structures, life signs and inscriptions:** feed the location record and the Codex.

A Drone lost is information too. Every flight ends in the location record: atmosphere, temperature, radiation, life, structures and threat estimates, each marked Estimated, Measured or Confirmed.

Procedural worlds build their picture from a biome kit and props chosen by the world's tags. Story worlds have authored scenes.

## Puzzle design rules

These rules keep every address puzzle fair, varied and readable; the content validator checks the ones a tool can check.

1. **Hand-made and varied.** Every story address has its own puzzle and presentation; no two puzzles in a row use the same trick.
2. **True.** Clues never lie about an address. Lies live in politics, motives and dossiers' claims about the far side.
3. **Read, don't calculate.** Solving means reading, matching and noticing. No progress needs the hidden address math.
4. **Self-contained.** Everything needed is in documents and objects the player holds. A puzzle may need two sources read together, and says where to look when a piece is missing.
5. **Last step by dialing.** A puzzle may leave two or three plausible addresses; dialing to settle it is a fair use of power.
6. **Brute force fails.** Random dialing is never viable (about 3.4 × 10¹⁰ sequences).
7. **Hints.** An analyst can be asked for a nudge; the difficulty setting decides how soon and how direct.
8. **Checked.** The validator confirms each authored puzzle's answer is its world's real address and that every authored address is unique.
