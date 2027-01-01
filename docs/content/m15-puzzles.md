# The First Four Puzzles

The Prologue's four address puzzles: the documents the player reads, the images they see, how
each puzzle is solved, the hints, the answer, the world behind it and that world's position.

Bible: [gate-and-address-spec.md#where-addresses-come-from](../bible/gate-and-address-spec.md#where-addresses-come-from),
[#the-opening-puzzle](../bible/gate-and-address-spec.md#the-opening-puzzle),
[#puzzle-design-rules](../bible/gate-and-address-spec.md#puzzle-design-rules),
[lore-and-arcs.md](../bible/lore-and-arcs.md) (Prologue: "Can the Ring be dialed safely?"),
[overview.md](../bible/overview.md), [art-and-audio.md](../bible/art-and-audio.md).
Status: draft for the owner's approval. The owner approved the names of LINTEL, MILESTONE,
STILLWATER and the people around them; the names new in this revision are marked in the list at
the end.

**To solve cold:** read only the "Document" and "Image" sections of a puzzle, try it, then read
its "Solution". The answers appear nowhere above a puzzle's Solution section.

## The rule since 2026-12-26

The owner's decision: **the papers always show the glyphs, and the player only works out the
order.** The first version of this file described each glyph by the picture it was then (a
staircase, a ship, a key). The glyphs are abstract now, so no paper names one by a picture.
The names left in this file (Stairs, Flag, Crown) are only labels for glyph numbers. The exact
texts are in `localization/documents.csv`; the drawings come from `tools/gen_document_art.gd`.

## At a glance

| # | Delivered | Holds | Trick |
| --- | --- | --- | --- |
| 1 | New game | Commission order, sketch | A tutorial: the order says how to read the sketch; match each to the palette, enter seven, leave the eighth to the console, dial. It also orders the capacitor bank installed first |
| 2 | First lock of world 1 | Field note, rubbing | The rubbing shows four broken pieces out of order; each broken edge fits only one other piece |
| 3 | First lock of world 2 | Letter, two horizon-camera frames, horizon record | A ring of carvings: start at the notch, go clockwise, and put back the piece that fell |
| 4 | First lock of world 3 | Field note, two rows of drawings | Two nights show the same seven glyphs with two changed over, so dial to settle |

The four share one thread. In 1958 the survey found carved stones by the Ring, a sill at its foot
and a lintel over the way into its chamber, and guessed that someone who came after the builders
left them as signs. In 1961 a commission ordered the sill's address dialed first; the order was
never carried out. Puzzle 1 carries it out. Puzzle 2 reads the lintel. Puzzle 3 finds the same
hand's sign on the far side. Puzzle 4 comes from a man who never saw the lintel and drew its kind
of address in his sleep.

**World dossiers removed (owner, 2026-12-22).** The four world dossiers below are no longer in
the game: a location's folder in the Office holds what is known of it. Their text stays here
for reference.

**Delivery (updated in M1.6).** There are no probes until M3. Puzzle 1's documents arrive at the
start; every other document in this file arrives when the player first pushes the pole camera
through an open wormhole to that world (one 5-minute push per lock): puzzle 2's documents and
world 1's dossier from world 1's horizon record; puzzle 3's documents and world 2's dossier from
world 2's; puzzle 4's documents and world 3's dossier from world 3's; world 4's dossier from
world 4's. The pole camera and its sampling line (the "horizon record") are where the far-side
frames and the dossiers' readings come from. It is a permanent fixture of the Gate Room; when
probes arrive in M3 (the MOTH first), they add to it; they do not replace it.

---

## Puzzle 1: The Sill Stone

**Delivered:** at the start of a new game, in the Archive, as the only two items there. The Gate
Room's dial console is open beside them. The base has no capacitors yet, so the console cannot
dial until the bank is installed from the Gate Room's capacitor gauge (6 in-game hours, card #94).

**Teaches:** install the capacitor bank; find each carving on the console's palette; drag the
glyphs into the slots in order; leave seal 8 to the console; dial. Nothing is deduced: the order
hands over the address, and the player performs each step once.

### Document 1A: Commission Order No. 1

- **Kind:** note
- **Title:** Gallow Commission, Order No. 1
- **Source:** the 1961 Gallow Commission, signed by its secretary, Mr. C. Dunmore; a Records
  Section slip is clipped to the top

> RECORDS SECTION. RELEASE SLIP.
> Released to the Director on the reopening of the site, under Standing Order 61/4. The bank
> fitted in 1961 was removed when the works were closed. The order stands.
>
> ---
>
> GALLOW COMMISSION. ORDER No. 1.
> 6 March 1961. For the officer in charge at Gallow.
>
> 1. No attempt is to be made on the Ring until the capacitor bank is installed in the Gate Room
> and holds its charge. Installation is six hours' work.
>
> 2. The first attempt shall be the proving address: the carvings cut on the sill stone at the
> foot of the Ring, recorded by the 1958 survey and drawn by Mr. Pell (attached). Read his sheet
> by columns, from the left: in each column the upper carving first, then the lower. Enter them
> in this order and in no other: seven carvings.
>
> 3. The eighth carving, the last on the sheet, is this Ring's own mark. The console sets it at
> every attempt. It is not to be entered.
>
> 4. The result is to be reported to this office before any second attempt.
>
> C. Dunmore, Secretary to the Commission.

**How it looks:** a typed foolscap sheet, the release slip a smaller, newer slip held on with a
paper clip. Across the foot of the order, at an angle, a red rubber stamp: **NOT ACTIONED**, with
a date, 11 March 1961, and illegible initials.

### Image 1B: The sill stone

- **Kind:** image
- **Title:** Sill stone, from above
- **Source:** T. Pell, pencil on squared paper, 1958, attached to Order No. 1

**What it shows.** A low, flat slab drawn from above in firm pencil, about twice as wide as it is
deep, with the squares of the paper showing through. Eight carvings sit on its face in two rows
of four, each drawn as its palette picture, clean and whole. Nothing on the sheet is damaged,
numbered or arrowed.

| | Column 1 | Column 2 | Column 3 | Column 4 |
| --- | --- | --- | --- | --- |
| Top row | Stairs | Wedge | Cactus | Tree |
| Bottom row | Butterfly | Flag | Doorway | Kettle |

Along the bottom edge, in Pell's hand: *Sill stone, Gallow, from above. T.P.*

### Solution

1. Install the capacitor bank from the Gate Room's gauge, as item 1 orders. The console cannot
   dial until it is in and charged.
2. Read the sketch by columns, upper carving then lower: Stairs, Butterfly, Wedge, Flag, Cactus,
   Doorway, Tree.
3. The eighth carving, the last on the sheet, is already in seal 8 (CAIRN's mark, the Kettle).
   The player does not enter it.
4. The player dials. The full bank is enough, and the Ring locks.

The one "read it carefully" moment is the sketch's layout: the order runs down each column in
turn, so a player who copies the drawing row by row gets a different sequence (Stairs, Wedge,
Cactus, Tree, Butterfly, Flag, Doorway), which no world has. The order says to enter the carvings
in its own order, "and in no other".

Expected time for a first-time player: one to three minutes of reading and dragging, plus the
six in-game hours of installation (which the player can speed through).

### Where players get stuck, and the analyst's hints

| Stuck on | Gentle hint | Direct hint |
| --- | --- | --- |
| Dial disabled: no capacitors | "Order No. 1, item 1: nothing before the capacitor bank is in." | "Install the capacitor bank from the gauge in the Gate Room. It takes six hours." |
| Copying the sketch row by row | "The order says how to read the sheet: by columns." | "Upper carving, then the one under it, then the next column." |
| Trying to enter the eighth carving | "Item 3 says what to do with the eighth carving." | "The last carving is this Ring's own mark. It is already in seal 8; enter only seven." |

### Answer

**Seals 1 to 7:** Stairs, Butterfly, Wedge, Flag, Cactus, Doorway, Tree (glyphs 35, 24, 29, 10,
19, 22, 8). Seal 8: CAIRN's mark (Kettle, glyph 2).

**World: SILL.** A dark, airless world of red rock under a dim sun, and the Prologue's first
answer: the Ring can be dialed, and nothing comes back. **Safe:** yes.

**World dossier (removed 2026-12-22; arrived on SILL's first lock):**

> WORLD DOSSIER: SILL (PRELIMINARY)
> Source of address: the sill stone at the foot of the Ring (Gallow Commission, Order No. 1;
> Pell drawing, 1958).
> Compiled from the horizon record of the first lock.
> Status: Dead. Safe.
>
> The far Ring stands on a shelf of dark red rock at the foot of a cliff. The sky is a deep
> violet even in daylight, and a dim orange sun sits low over the cliff's edge. The sampling line
> drew almost nothing: a trace of nitrogen at a pressure too low to measure well. Temperature at
> the horizon is about minus twenty degrees. There is no water, no wind and no life of any kind
> on the camera's frames.
>
> A flat slab is set in the rock before the far Ring, where the sill stone lies before ours. Its
> face is bare. The dust on it is unmarked.
>
> The Ring was dialed, held its lock, and nothing came through from the far side. The
> Committee's first question has its answer. The Ring can be dialed safely, at least to here.
>
> Analyst's note: the order that named this address was signed in March 1961 and stamped as not
> carried out five days later. Whatever was dialed at Gallow that year, it was not this.

**Position:** (-2065, 2433, 1107) light years, 3,959 ly from CAIRN. Seal 1's anchor (35) is
2,221.6 ly from CAIRN, so the lock needs 366.6 MWh, inside one 400 MWh bank.

---

## Puzzle 2: The Lintel

**Delivered:** on SILL's first lock, Folder 1 of the Object 58 file arrives in the Archive, with a
notification on the wormhole screen. It holds documents 2A and 2B and a Records Section slip:
"Released to the Director on the first confirmed lock, under Standing Order 61/4. Folder 2 is held
until the second." This is the only source of LINTEL's address: SILL's far log does not list it
(owner, 2026-12-24).

**Teaches:** read two things together; the note says how to read what the rubbing shows.

### Document 2A: Field Note 14

A typed note by Dr. A. Ellery, 9 June 1958. The lintel came up in four pieces, and Pell's rubbing
shows them as they lay on the bench. Each broken edge fits only the piece that stood beside it,
and the stone's two ends were cut straight. A notch in the edge marks the first carving, and the
polish of hands runs from the left end to the right.

### Image 2B: The rubbing

T. Pell, graphite, 9 June 1958. Seven glyphs, whole and clear, on four pieces laid out of order:

| On the bench | Glyphs | Left edge | Right edge |
| --- | --- | --- | --- |
| 1st | Anchor, Crown | Step | Two teeth |
| 2nd | Stairs, Cactus | Straight, with the notch above the Stairs | One point |
| 3rd | Sailboat, Key | Two teeth | Straight |
| 4th | Flag | One point | Step |

### Solution

1. The piece with the notch and a straight left end comes first: Stairs, Cactus.
2. Its pointed right edge fits the Flag's piece, whose stepped edge fits Anchor and Crown, whose
   toothed edge fits Sailboat and Key. That piece ends straight.
3. Left to right: Stairs, Cactus, Flag, Anchor, Crown, Sailboat, Key.

A player who ignores the edges but starts at the notch has one wrong order to try at most (the
two middle pieces changed over). It is a decoy below. Expected time: two to four minutes.

### Answer

**Seals 1 to 7:** Stairs, Cactus, Flag, Anchor, Crown, Sailboat, Key (glyphs 35, 19, 10, 15,
5, 6, 4). Seal 8: CAIRN's mark (Kettle, glyph 2).

**World: LINTEL.** A dead world of grey grit under a black sky, where someone who came after the
builders left a stone facing the Ring. **Safe:** yes.

**World dossier (removed 2026-12-22; arrived on LINTEL's first lock):**

> WORLD DOSSIER: LINTEL (PRELIMINARY)
> Source of address: Gallow lintel, 1958 (Field Note 14, Pell rubbing).
> Compiled from the horizon record of the first lock.
> Status: Dead. Safe.
>
> The far Ring stands on a low platform in a plain of grey grit under a black sky. The sampling
> line drew a trace of carbon dioxide and argon, far too thin to breathe. Temperature at the
> horizon is about minus thirty degrees. Radiation is raised but within suit limits for short
> visits. There is no water, no wind and no life of any kind on the camera's frames.
>
> Thirty metres in front of the Ring stands a disc of worked stone, set on edge to face it. See
> the horizon record and frames 1 and 2.
>
> The Ring was dialed, held its lock and, as at SILL, nothing came through from the far side.
> Two locks, two quiet worlds.
>
> Analyst's note: the disc is cut from the local rock with metal tools. Its tool marks are worn
> but clear; the Ring beside it shows no tool marks at all. The Gallow lintel was also cut long
> after the Ring it stood beside. Whoever cut both came after the builders, and came through
> here on the way to us, or from us.

**Position:** (-68, -3864, -1500) light years, 3,234 ly from CAIRN. Seal 1's anchor (35) is
2,221.6 ly from CAIRN, so the lock needs 366.6 MWh.

---

## Puzzle 3: The Milestone

**Delivered:** on LINTEL's first lock, all four documents arrive in the Archive together, with
a notification on the wormhole screen: Folder 2 of the Object 58 file (3A) and the lock's
horizon record (3B, 3C, 3D). This is the only source of MILESTONE's address: no far log lists it
(owner, 2027-01-01).

**Teaches:** the far side holds clues; a puzzle can say where its missing piece is.

### Document 3A: Object 58, Folder 2

- **Kind:** dossier
- **Title:** Object 58, Folder 2: Correspondence, 1959
- **Source:** Directorate Records Section; a letter from Dr. A. Ellery to the Directorate liaison

> RECORDS SECTION. RELEASE SLIP.
> Released to the Director on the second confirmed lock, under Standing Order 61/4.
> Folder 3 is held until the third.
>
> ---
>
> Gallow, 3 February 1959.
> To Mr. C. Dunmore, Directorate liaison.
>
> Dear Mr. Dunmore,
>
> You asked for my view of the lintel in plain words, for your committee. Here it is.
>
> The Ring is not of our world, and I will not pretend to know how it was made. The lintel is
> another matter. It is ordinary stone from this valley, cut with hard metal tools, and it is a
> great deal younger than the Ring. Someone came after the builders, used the Ring, and left a
> sign over the door for whoever came next. A milestone, if you like.
>
> A people who leave one milestone leave others. If the Ring is ever opened, I ask that someone
> look near the far Ring for worked stone carrying seven marks.
>
> How to read such a stone, if it is found. On ours a notch was cut in the edge above the first
> carving, and the polish of hands ran on from there. I believe that was their rule and not an
> accident of where the stone was set. Begin at the notch. If the stone is round, go round it the
> way a clock's hands go.
>
> If the stone is broken I can only say what we learned in the shed: the pieces are never far.
> Look on the ground beneath it.
>
> I enclose nothing further. My notes on Mr. Haskett I am keeping back until I understand them
> better, which may be never.
>
> Yours sincerely,
> A. Ellery

### Image 3B: Horizon camera, frame 1

- **Kind:** image
- **Title:** LINTEL, first lock, horizon camera frame 1
- **Source:** the Gate Room's pole camera, pushed through the horizon

**What it shows.** A grainy black-and-white still, slightly vignetted, with a frame number and
time stamped in the lower corner. Grey grit, black sky. In the middle of the frame, seen
straight on from about head height and thirty metres away, a disc of pale grey stone about
1.5 m across, standing on edge in a low socket of the same stone. A round boss sits at its
centre. Seven recesses are cut evenly around the rim, about 51 degrees apart, each holding one
carving cut **upright** (every carving stands the right way up for the viewer, whatever its
place on the rim).

A notch is cut in the rim right under the bottom recess. From there, clockwise:

| Place on the rim | Carving |
| --- | --- |
| Bottom, over the notch | Stairs |
| Lower left | Doorway |
| Left, above level | Cactus |
| Top, left of centre | Ladder |
| Top, right of centre | Butterfly |
| Right, above level | Wedge |
| Lower right | **Empty recess:** a clean-edged hollow with a rough floor, shaped like a tall rectangle |

Below the empty recess, at the foot of the disc, a small pale shape lies on the grit, too small
to read at this distance.

### Image 3C: Horizon camera, frame 2

- **Kind:** image
- **Title:** LINTEL, first lock, horizon camera frame 2 (long lens)
- **Source:** the same camera, long lens, aimed at the foot of the disc

**What it shows.** The same grain and stamp. The bottom right of the disc fills the top of the
frame, the empty recess just visible. Below it on the grit lies a broken tablet of the same
pale stone, roughly a tall rectangle with one corner snapped off, face up. It holds one carving,
**upside down** as it lies: the Candle turned by 180 degrees.

### Document 3D: Horizon record

- **Kind:** log
- **Title:** Horizon record, LINTEL, first lock
- **Source:** the Gate Room's first-lock log, with the duty technician's annotations in brackets

> HORIZON RECORD. DESTINATION: LINTEL. FIRST LOCK.
>
> 00:00 Lock confirmed. Pole camera and sampling line through the horizon.
> 00:30 Grey grit plain. No wind. Sky black. [Nothing moving. Nothing at all.]
> 01:10 Worked stone ahead of the Ring, range about 30 m. Standing disc, about 1.5 m across,
> set on edge to face the Ring. Seven recesses around the rim, each with a carving cut upright.
> Frame 1.
> [One notch in the rim, right under the carving at the bottom.]
> 02:40 One recess empty: lower right. Loose fragment on the ground below it. Long lens. Frame 2.
> [Fragment is upside down as it lies: turn it over to read it. Its outline matches the empty
> recess.]
> 04:00 No other worked stone in view.
> 06:00 Sampling line withdrawn. Readings to the world dossier.
> 06:30 Pole camera withdrawn.

### Solution

1. Folder 2 says to begin at the notch and go round clockwise, and to look beneath the stone if it
   is broken.
2. From the notch at the bottom, clockwise: Stairs, Doorway, Cactus, Ladder, Butterfly, Wedge, then
   the empty recess.
3. Frame 2 shows the fallen piece; turned the right way up it is the Candle, the seventh seal.

The likeliest wrong answer is the anticlockwise reading, which no world can have (see "Decoys for
the validator"). Expected time: two to five minutes.

### Answer

**Seals 1 to 7:** Stairs, Doorway, Cactus, Ladder, Butterfly, Wedge, Candle (glyphs 35, 22,
19, 3, 24, 29, 34). Seal 8: CAIRN's mark.

**World: MILESTONE.** A world of blue-white ice where the Ring sits at the bottom of a cut, and
where someone once waited a very long time. **Safe:** to dial and observe, yes; for people, only
in cold-weather equipment.

**World dossier (removed 2026-12-22; arrived on MILESTONE's first lock):**

> WORLD DOSSIER: MILESTONE (PRELIMINARY)
> Source of address: worked stone on LINTEL (horizon record, frames 1 and 2).
> Compiled from the horizon record of the first lock.
> Status: Safe to observe. Hostile to people without cold-weather equipment.
>
> The far Ring stands at the bottom of a cut in blue-white ice, open to a pale sky. The sampling
> line drew nitrogen and oxygen, thin but breathable for short periods. Temperature minus
> thirty-eight degrees, with wind audible across the top of the cut. No life on the frames.
>
> Steps are cut in the ice wall from the Ring up to the surface, square, each about knee high.
> At the top, against the sky, the long lens shows pegs of a bronze-coloured metal driven into
> the ice in a circle, as if a shelter once stood there.
>
> Along the wall beside the steps, scratches in groups of seven run as far as the camera can
> see. The frames show more than two thousand groups. New ice has grown over the lowest.
>
> Ellery's rule held on the far side, and it led on to another world. Whoever set the stones
> travelled this way.
>
> Analyst's note: if each scratch is a day, someone kept count here for close to forty
> years. The pegs are not the stone-cutters' work: different metal, different hand. Two
> parties, then, at least, and one of them did not leave.

**Position:** (-5568, 2636, 200) light years, 6,014 ly from CAIRN. Seal 1's anchor (35), so the
lock needs 366.6 MWh.

---

## Puzzle 4: The Night Watchman's Drawings

**Delivered:** on MILESTONE's first lock, Folder 3 of the Object 58 file arrives in the Archive,
as the Folder 2 release slip promised. It holds documents 4A and 4B. This is the only source of
STILLWATER's address: no far log lists it (owner, 2027-01-01).

**Teaches:** two sources can disagree, and the Ring can settle what reading cannot (puzzle rule 5).

### Document 4A: Field Note 31

A note by Dr. A. Ellery, 22 June 1958. Walter Haskett, the night watchman, has been drawing in his
sleep since the lintel came up. On each of two nights he drew one row of seven marks, left to
right, humming two lines: *Salt on the tongue and the bell won't ring, and the far side keeps the
time.* On the second night two marks changed places. He says both rows are right, and "the water
would say".

### Image 4B: Haskett's drawings

Ink on lined paper, 19 and 21 June 1958 (id `doc_stillwater_song`, kept for saves). Two rows of
seven glyphs, one a night. The fifth and sixth are underlined in both, with *changed* in pencil.

### Solution

1. Second night: Stairs, Flag, Butterfly, Cactus, Wedge, Tree, Anchor. This locks.
2. First night: Stairs, Flag, Butterfly, Cactus, Tree, Wedge, Anchor. No world can have this
   address (see "Decoys for the validator"), so it gives No gate.

The player may dial the nights in either order, so settling it costs at most one No gate.
Expected time: one to three minutes.

### Answer

**Seals 1 to 7:** Stairs, Flag, Butterfly, Cactus, Wedge, Tree, Anchor (glyphs 35, 10, 24, 19,
29, 8, 15). Seal 8: CAIRN's mark. This is the second night's order.

**World: STILLWATER.** A grey, windless lake world where a team could stand without suits, and
where someone has walked recently. **Safe:** probably; recommended for the first Threshold team.

**World dossier (removed 2026-12-22; arrived on STILLWATER's first lock):**

> WORLD DOSSIER: STILLWATER (PRELIMINARY)
> Source of address: Haskett transcript, 1958 (Object 58, Folder 3), second night.
> Compiled from the horizon record of the first lock.
> Status: Probably safe. Recommended for a Threshold team.
>
> The far Ring stands at the edge of a lake under low, even cloud. The water is perfectly still;
> in an hour of frames nothing on its surface moved. The sampling line drew breathable air,
> slightly richer in oxygen than ours. Temperature eleven degrees. Grasses, reeds and small
> flying insects; no animal larger than a hand on the frames.
>
> A causeway of fitted stone runs from the Ring to a small island with a single great branching
> tree. At the causeway's end something heavy and iron-dark lies half sunk in the water. The long
> lens could not resolve it.
>
> In the mud by the Ring are prints of bare feet, human in size and shape, perhaps a few days
> old. They lead along the water's edge and out of the frame.
>
> It is the first world where a team could stand unsuited, and the first sign that anyone is
> out there now. Haskett said the water would tell which of his drawings was right. He said it in
> 1958, in a salt town, about marks he drew in his sleep.

**Position:** (-918, 1286, 370) light years, 2,558 ly from CAIRN. Seal 1's anchor (35), so the
lock needs 366.6 MWh.

---

## Checks

### Neighbours look alike

Every address reachable with the starting bank has the Stairs first, and in
every sizeable region sampled the Cactus is somewhere in seals 2 to 7. The four answers were
chosen to share as little else as the region allows (see the table below), but they cannot share
nothing. The documents lean into this: all four begin with the same glyph. Seeing familiar carvings in
a new order is the bible's first consequence of the address rule, and a clue the player will use
later.

### Positions and addresses

LINTEL, MILESTONE and STILLWATER were placed with a throwaway Godot script (kept outside the
repository) that loads `data/gate/home_anchor_field.tres`, `data/gate/worlds/cairn.tres` and
`data/balance/balance_config.tres` and calls `AddressRule` and `EnergyMath`. SILL was placed with
a throwaway Python search using the same rule (exact integer squared distance, ties to the lower
glyph, CAIRN's origin glyph 2 excluded), then checked with the same Godot script. Each position is
the integer point in its answer's region (with |z| at most 1,500 ly, the thickness of the anchor
field) with the widest gap between consecutive anchor distances, so small anchor edits are
unlikely to change the address.

| World | Position (ly) | Address from CAIRN (seals 1 to 8) | Lock energy | Distance from CAIRN | Smallest gap between anchor distances |
| --- | --- | --- | --- | --- | --- |
| SILL | (-2065, 2433, 1107) | 35, 24, 29, 10, 19, 22, 8, 2 | 366.6 MWh | 3,959 ly | 499 ly |
| LINTEL | (-68, -3864, -1500) | 35, 19, 10, 15, 5, 6, 4, 2 | 366.6 MWh | 3,234 ly | 197 ly |
| MILESTONE | (-5568, 2636, 200) | 35, 22, 19, 3, 24, 29, 34, 2 | 366.6 MWh | 6,014 ly | 287 ly |
| STILLWATER | (-918, 1286, 370) | 35, 10, 24, 19, 29, 8, 15, 2 | 366.6 MWh | 2,558 ly | 498 ly |

- **Dialable:** each has seal 1 = glyph 35, whose anchor is 2,221.6 ly from CAIRN, so each lock
  needs 366.6 MWh, inside one 400 MWh bank. Glyph 35 is the only seal-1 anchor within one bank.
- **Unique:** for every origin glyph 0 to 35, the addresses of CAIRN, SILL, LINTEL, MILESTONE and
  STILLWATER are all different. None is CAIRN's own address (35, 19, 10, 5, 15, 24, 29).
- **Different seal by seal:** every pair of answers differs in all six of seals 2 to 7.
- **Shared glyphs:** across all reachable regions (a 50 ly grid with |z| at most 1,500 ly),
  LINTEL, MILESTONE and STILLWATER share the fewest glyphs of any trio of sizeable regions that
  also differs seal by seal: LINTEL and MILESTONE share only the Cactus; LINTEL and STILLWATER
  share the Cactus, Flag and Anchor; MILESTONE and STILLWATER share the Cactus, Butterfly and
  Wedge. SILL was chosen among the sizeable regions that differ seal by seal from all three; it
  shares the Flag and Cactus with LINTEL (the next puzzle), the Butterfly, Wedge, Cactus and
  Doorway with MILESTONE, and the Butterfly, Wedge, Flag, Cactus and Tree with STILLWATER. Its
  seven are also the easiest of the reachable glyphs to describe without a look-alike.

**A constraint for the content card.** The stone on LINTEL gives MILESTONE's address as CAIRN
dials it. That is only true if LINTEL's own origin glyph is not one of MILESTONE's seven
(35, 22, 19, 3, 24, 29, 34); then the seven coordinates are the same from either Ring. Origin
glyphs 0, 12 and 31 were checked and keep MILESTONE's and STILLWATER's seven unchanged. The same
rule should hold for any later far-side inscription.

## Decoys for the validator

The wrong readings a player is most likely to dial. None may ever be a real address; the
content card's validator should check them alongside the answers, because an anchor edit could
make one real (the closest call is puzzle 4's first night). Each was checked exactly, with a
linear-programming test over the whole anchor slab (|x|, |y| at most 15,000 ly, |z| at most
1,500 ly): no point there has any of these addresses. None equals an answer.

| Puzzle | Wrong reading | Seals 1 to 7 |
| --- | --- | --- |
| 1 | Sketch copied row by row | 35, 29, 19, 8, 24, 10, 22 |
| 1 | Spider for Butterfly | 35, 17, 29, 10, 19, 22, 8 |
| 1 | Tent for Wedge | 35, 24, 18, 10, 19, 22, 8 |
| 1 | Kite for Flag | 35, 24, 29, 28, 19, 22, 8 |
| 1 | Hand for Cactus | 35, 24, 29, 10, 23, 22, 8 |
| 1 | Chair for Doorway | 35, 24, 29, 10, 19, 33, 8 |
| 1 | Fork for Tree | 35, 24, 29, 10, 19, 22, 26 |
| 2 | Hand for Cactus | 35, 23, 10, 15, 5, 6, 4 |
| 2 | Tree for Cactus | 35, 8, 10, 15, 5, 6, 4 |
| 2 | Mountain for Crown | 35, 19, 10, 15, 27, 6, 4 |
| 2 | Fork for Crown | 35, 19, 10, 15, 26, 6, 4 |
| 2 | Doorway for Key | 35, 19, 10, 15, 5, 6, 22 |
| 2 | Sailboat and Anchor swapped | 35, 19, 10, 6, 5, 15, 4 |
| 2 | Middle pieces changed over | 35, 19, 15, 5, 10, 6, 4 |
| 3 | Read anticlockwise | 35, 34, 29, 24, 3, 19, 22 |
| 4 | First night | 35, 10, 24, 19, 8, 29, 15 |
| 4 | Candle for Butterfly | 35, 10, 34, 19, 29, 8, 15 |
| 4 | Hand for Cactus | 35, 10, 24, 23, 29, 8, 15 |
| 4 | Doorway for Wedge | 35, 10, 24, 19, 22, 8, 15 |
| 4 | Fork for Tree | 35, 10, 24, 19, 29, 26, 15 |
| 4 | Fish for Anchor | 35, 10, 24, 19, 29, 8, 13 |

Readings that do not start with the Stairs (for example puzzle 2 in Pell's numbered order,
which starts with the Key) need far more than 400 MWh, so they cannot be dialed in the Prologue
at all. Entering the Kettle in a slot (puzzle 1, item 3 misread) puts CAIRN's own mark among the
coordinates, which no address can have.

---

## Invented names

The owner approved the names marked "Approved" on 2026-10-23. The names marked "New" come with
puzzle 1 and need the owner's approval.

| Name | What it is | Where it appears | Status |
| --- | --- | --- | --- |
| Dr. Agnes Ellery | Geologist, leader of the 1958 survey; writes as "A. Ellery" | 2A, 3A, 4A, 4B | Approved |
| Thomas Pell | The survey's draughtsman, ex-Navy; takes the rubbing and draws the sill stone | 1A, 1B, 2A, 2B | Approved |
| Walter Haskett | Night watchman at the Gallow salt works; draws seven marks in his sleep | 3A, 4A, 4B | Approved |
| Mr. C. Dunmore | Directorate liaison to the survey in 1959; secretary to the Gallow Commission in 1961 | 1A, 3A | Approved (the 1961 role is new) |
| Gallow Survey | The 1958 survey team's name (Gallow is from the bible) | 2A, 4A | Approved |
| Records Section | The Directorate office that releases the Object 58 folders | 1A, the Folder 1 slip (puzzle 2), 3A | Approved |
| Standing Order 61/4 | The 1961 order that sets when each folder is released | 1A, the Folder 1 slip (puzzle 2), 3A | Approved |
| The horizon record | The Gate Room's permanent pole camera and sampling line, pushed through the horizon on every first lock | 3B, 3C, 3D, dossiers | Approved |
| LINTEL | World 2 | Puzzle 2 | Approved |
| MILESTONE | World 3 | Puzzle 3 | Approved |
| STILLWATER | World 4 | Puzzle 4 | Approved |
| Gallow Commission | The 1961 body that ran the first attempt on the Ring | 1A | New |
| Order No. 1 | The Commission's first order: install the bank, then dial the proving address | 1A | New |
| The sill stone | A carved slab set in the floor at the foot of CAIRN's Ring | 1A, 1B, SILL dossier | New |
| The proving address | The Commission's name for the sill stone's address | 1A | New |
| SILL | World 1 | Puzzle 1 | New |

World names follow one convention, approved by the owner: the Directorate names a world after
the source of its address.

## Lore threads and questions for the owner

1. **Who cut the stones.** The sill stone, the lintel and the LINTEL disc are younger than the
   Ring and cut by the same hand; MILESTONE's bronze-coloured pegs are a second party. Both are
   meant as early traces of the Ossar (bronze is their palette) and of whoever they kept waiting.
   Nothing names them. The bare slab before SILL's Ring may be theirs, never carved. Confirm this
   fits the canon file.
2. **Haskett's drawings.** A man near a buried, still-powered Ring dreams an address, draws marks
   he has never seen, and hums "the far side keeps the time" in 1958. This is
   meant as the Murmur's first, deniable trace, and as the source of the words the 1961 file
   later uses. Confirm, or replace the refrain's second line.
3. **Standing Order 61/4.** Someone in 1961 decided which folder the Director gets after each
   lock, as if they knew what each lock would lead to. Meant as an early Continuity thread for
   Arc 2.
4. **The footprints on STILLWATER** are a hook for Arc 1 ("Who is out there?") and the Kindred.
5. **The horizon record.** Resolved by the owner: the pole camera and sampling line are a
   permanent fixture of the Gate Room and make a horizon record on every first lock. Probes (the
   MOTH, M3) arrive as an addition, not a replacement.
6. **Far Ring consoles** are left to the console card (#86); nothing here depends on them.
7. **Bible text.** This document follows the current bible export ("Where addresses come from",
   "The opening puzzle", "Puzzle design rules"). The repository's copy of
   `gate-and-address-spec.md` still has the older sections and should be updated before the
   content card links to these anchors. The bible's opening-puzzle sketch (a note and a rubbing
   read together) now describes puzzle 2; puzzle 1, the tutorial, comes before it.
8. **Order No. 1, NOT ACTIONED.** The Commission ordered the proving address dialed first and
   reported before anything else; the stamp says that never happened. Meant to sit beside the
   bible's Gallow Incident: in 1961 the team dialed an address copied from the Ring's own
   inscriptions instead, and 14 people died. Who overrode the order is left open for Arc 2.
   Confirm.
9. **Translation.** No paper names a glyph any more, so nothing in the Portuguese text has to
   point at one carving and not another.
