# Interface reference

**This is the target the interface must match.** It answers the owner's review of
2026-11-16: the direction was right but the implementation was sloppy, and the agents had
no exact reference to check against. From now on every UI card is checked against this
document and its images, and a screen that is visibly off is rejected.

The layout follows the owner's own industrial mock-up (top bar, event cards left,
destinations right, one bottom bar with the station keys, destination monitor, DIAL key,
gauge and Shutter), made exact.

## Files

| File | What |
| --- | --- |
| `docs/reference/ref_gate_idle.png` | Gate station, gate idle, a destination selected |
| `docs/reference/ref_gate_open.png` | Gate station, wormhole open, send rail, mission sheet open |
| `docs/reference/ref_other_station.png` | The frame on any other station (Base shown); the station's own content is a placeholder |
| `docs/reference/overlay_*.png` | The same layouts as labelled rectangles with coordinates |
| `docs/reference/layout.json` | Every rectangle now in the game, machine-readable (the single source; the tests read it) |
| `tools/reference/render_ref.py` | The script that drew the images above |

The images show the steel bars that the Ring overlay replaced on 2026-12-25 and 26 (section 4):
they still hold for materials and lettering, not for layout. The script writes the old regions, so
do not run it over `layout.json`.

The images use the Gate hall plate as a stand-in for the 3D scene that will replace it
(section 7). Everything over the scene is what must be matched.

## 1. Canvas and scaling

- Designed at **1920 × 1080**. All numbers below are at that size.
- The whole interface scales uniformly with the window height (Godot `canvas_items`
  stretch, aspect `expand`). Wider windows add space between the left column, the scene
  and the right column; nothing stretches.
- The scene (3D view or plate) is **full bleed**: it fills the whole window behind every
  bar and panel. No black bands, no letterboxing, no scene inset inside a frame.

## 2. Regions

Every region is in `docs/reference/layout.json`, by prefix: `ring_*` (the overlay, section 4;
`RingLayout`), `ring_gate_*` (section 5; `GateLayout`), `base_*` (section 8; `BaseLayout`),
`lab_*` (section 9; `LabLayout`) and `desk_*` (section 10; `DeskLayout`). Tolerance: ±4 px on
every edge. The steel bars this section used to list went on 2026-12-26.

## 3. Look

**Palette (only these):**

| Role | Colour |
| --- | --- |
| Steel, top / bottom of the gradient | `#2E2F29` → `#1E1F1B` |
| Steel bevel line (1 px at the top) | `#626356` |
| Edges and outlines (2 px) | `#0D0E0D` |
| Text | `#E9E4D0` |
| Dim text | `#9C9A88` |
| Amber (selection, lit keys, lamps) | `#E8A33D`, highlight `#FFD98F` |
| CRT green | `#7FD68A` on `#0A160E` |
| Red (alarm, falling values) | `#E5533D` |
| Hazard yellow | `#E8B224` |
| Paper (cards and sheets) | `#E9E4D0` → `#DAD4BE`, ink `#1A1A16` |
| Ring blue (open gate only) | `#3FA9F5` |

**Materials:**
- **Steel plate:** vertical gradient, light noise, 6 px radius, 2 px dark edge, 1 px bevel
  line at the top, a bolt in each corner on plates larger than 40 × 30, and a soft drop
  shadow (offset 4, blur 7, 65% black).
- **Key:** raised plate with a 4 px dark base under it, so it reads as a physical key.
  States: steel (normal), amber (primary or current), lit (amber outline on dark: toggled
  on), off (flat, dim: unavailable), hazard (yellow-black stripes around a dark face:
  CLOSE and GO).
- **Lamp:** dark bezel, amber or green lens with a highlight; lit lamps glow.
- **CRT:** green on near-black, scanlines every 3 px, soft glow, thick rounded bezel.
- **Paper:** off-white with grain and a hard drop shadow; a coloured strip on the left
  edge for cards.

**Type:**

| Use | Font | Size | Tracking |
| --- | --- | --- | --- |
| Titles on plates and cards | Gemunu Libre, bold, upper case | 22–28 | +2 |
| Key labels | Gemunu Libre, bold, upper case | 18–26 (DIAL 50, CLOSE 46, GO 36) | +2 |
| Secondary lines | Gemunu Libre, medium | 15–17 | +1 |
| Numbers | IBM Plex Mono Bold | 18–24 | 0 |
| Deltas and units | IBM Plex Mono Regular | 16 | 0 |

Nothing on screen smaller than 15 px. No sentence anywhere except hover cards,
documents and conversations.

**Icons:** line icons, 3 px stroke, drawn at 24–56 px; the set in the reference is the
minimum.

## 4. The frame (the Office; the Gate, the Base and the Lab have section 4)

**Top bar** (`top_bar`): a dark band with four steel plates. (The site plate, SITE CAIRN
and the programme line, went on 2026-12-16: it told the player nothing.)
- `top_clock`: clock icon, the date (26), the time below in amber mono (18), no slow lamp
  (retired 2026-12-12).
- `top_resources`: four cells of 240, 160, 200 and 280 px separated by 2 px dark rules: an
  icon, the value in mono 24, and the delta or unit in mono 16 (green rising, red falling,
  dim for units). Funds; beds taken over beds built (amber when full, red when over); MW
  allocated over the plants' supply (red when over it, or with no plant running); MWh stored
  over the capacitors' capacity (dim with no capacitors). Power and charge left the top bar on
  2026-12-16 and came back on 2026-12-22. Once Gate calibration (S01) is done the charge cell
  ends in a green lamp, lit while the charge is enough to dial the address selected at the
  Gate, or with none selected the cheapest address in the Address Book. Hover gives the
  breakdown (with the lamp, the MWh it waits for); click goes to the owning station.
- `top_power`: only while the power is wrong: a red lamp and NO POWER (no plant running)
  or OVERLOAD (more switched on than supplied), in red. Click opens Base › Energy.
- `top_call`: one square key, the handset centred and a small lamp in its corner, both
  amber while a call waits and dark otherwise. The caller is the hover text; no name or
  portrait on the key. Click answers.
- `top_speed`: five 40 px keys: pause, one key per speed labelled with it (1×, 3×, 10×), settings. The key of the current speed is amber.

**The wire** (`wire`): cards 368 × 96, 10 px apart, only for what needs the player (owner,
2026-12-23). Three show, the most pressing first: alarms, then calls and the opening
checklist, then warnings, then offers, and housekeeping (candidates, idle staff) last. A `+N`
key under them opens the others, up to five, and folds them again; with none waiting it opens
the full log. Each card: dark steel, a 6 px coloured strip on the left (amber attention, green
good news, red danger), a 34 px icon in the strip colour, a title (22) and one line (17, dim),
and up to two 46 × 52 action keys on the right (amber for the primary action). New cards slide
in from the left. A card stays until acted on, dismissed or until its cause is gone. The
**pinned** blackout card has no close key and a hazard-striped edge.

One cause is one card. Several finished rooms that need power or staff share a card; an idle
lab's card also covers the research just finished and the new projects; the bankruptcy
countdown covers funds in the red. What the frame already shows has no card: a full base (the
beds cell), low charge (the charge cell) and an open wormhole (the gate monitor).

**Papers the game releases by itself** (those a first Drone photo of a world or a first Blocked dial
brings) have one card, NEW PAPERS, until they are read: the title, or how many, and a key to
Documents. Dismissed, it returns only when another arrives. The Drone's summary names them too.
Papers a team brings are on its report instead (owner, 2026-12-24).

**A lost Drone** has one card, DRONE LOST, until it is rebuilt: the price and the time, and a key that
pays for it. A returned team's card names its world (Act 1 playtest, 2026-12-24).

**The news line:** everything that only informs (a room finished and running, research done,
new research, a paid report, an alignment move) shares one slim plate, 368 × 40, under the
cards: the newest item and how many more, the hover text listing all of them, a key to go there
and a close key. It makes no sound. Its strip drains over 6 seconds of running time and the
line then leaves; more news starts the time again. The time stops while the game is paused or
the mouse is on the line. News from before a load is not repeated. The Log keeps the record.

**Blackout** (no plant running, as at the start of a new game): NO POWER on the top bar;
a pinned BLACKOUT card on the wire whose key opens Base › Energy; the station keys lose
their backlight and the Base key gets a red lamp and outline; the gate monitor is dead
glass; the Gate hall's dark wash gains a slow red emergency pulse. All of it goes when a
plant runs.

**Bottom bar** (`bottom_bar`): full width, 200 px, steel with a hazard-patterned lip on top.
- `station_keys`: four keys 148 × 168, 10 px apart: a 56 px icon over a 26 px label. The
  current station is amber. No lamp for news: the wire brings it (owner, 2026-12-24).
- `station_console` (that station's own controls) and `gate_monitor`.

## 5. Gate station (on the Ring overlay, 2026-12-26)

The hall fills the screen; nothing stands behind the controls. The frame is section 4's. The
regions are `ring_gate_*` in `layout.json` (`GateLayout`).

- **Scene:** full bleed. The Ring is centred horizontally, its centre at about y 448, inner
  radius about 168, outer about 213. The eight seal lamps sit on the eight clamps.
- `ring_gate_dial` (`DialKey`): the main key, a bronze plate on a post standing on the overlay
  Ring's top clamp: DIAL (amber when it can dial, dark when it can't), CLOSE (red) while open,
  ANSWER (amber) for an incoming wormhole. Under the word is where it leads. It has a hover card
  only when it can't be used: the reason.
- `ring_gate_ignore`: a cross on a disc beside it while an incoming wormhole waits.
- `ring_gate_shutter`: the Shutter's disc on its other side, once installed; lit while it is
  down.
- `ring_gate_where` "Where to?" (`DestinationRack`): every address as a paper photo card, 158
  wide, in one row; an arrow stands at an end that has more. A card has the Drone's photo, or the
  address in glyphs until there is one; the name on up to two lines; when it was last dialled; and
  up to three status symbols. The chosen card stands 10 px higher with an amber edge, and the one
  the wormhole is open to has a blue edge and says "Open now". `+ New address`, the finds and
  the Drone rebuild are above the cards. Addresses the player tried that reached nothing are not
  among them: **Failed (n)** beside the title shows those instead, and Back returns (owner,
  2026-12-27). A pinned one stays with the leads.
- `ring_gate_team` (`TeamCard`): paper: team and world, the purpose, the faces 52 × 52 and a ring
  clock with the time left. The due date is on its hover card. Hidden while no team is out.
- `ring_gate_sheet`: the mission sheet for a closed gate, paper, above the destinations: title,
  mission stamp, member faces, and the GO hazard key 160 × 68.
- The charge is the overlay Ring's blue arc, with a mark at what the chosen dial needs; its hover
  gives the drain while a wormhole is open. Once Gate calibration is done, the arc is red while
  the chosen address needs more than the capacitors hold when full. DIAL then says "Not enough
  capacity", with or without the research (owner, 2026-12-27). The CRT, the charge gauge and the row of lamps are
  gone: the key, the Ring and the hall say the same.
- **With the wormhole open** (`PortalView`, clicking the Ring): the back arrow is a disc, with the
  world's name beside it; the console below is unchanged. With the action-rail setting the keys
  are DRONE, TEAM and HAIL.
- `drone_screen` (a flight; `tools/reference/capture.gd` states `drone_flight` and
  `drone_report`): under the overlay's readings, the Drone's still on the left with its view keys
  (Wide, Sky, a close look per target) and the outcome under it; READINGS on the right, 360
  wide, grouped by module, with Close.

## 6. How a UI card is accepted

1. Run the reference scenario (`scenario_gate_station`) at 1920 × 1080 and capture the
   screen in the same state as the reference image.
2. Put the capture **beside** the reference image and **under** the overlay image, both in
   the PR description.
3. Check every region against section 2 (±4 px) and the look against section 3.
4. **UI cards are not merged by the implementing agent.** The PR is marked ready and the PO
   reviews the screenshots; a visibly off screen is sent back with the differences listed.

## 7. The scene becomes 3D

The owner decided on 2026-11-16 that the stations are rendered as real-time 3D scenes
(nothing fancy, playable on a modern integrated graphics card) instead of 2D plates. The
frame above does not change; only what is behind it does. The plate stays as the stand-in
until the 3D Gate hall exists, and the reference images keep using it.

**The event horizon** is water standing in the Ring (owner, 2026-12-28), one height field for
the 3D hall and the plate (`horizon_water.gdshaderinc`), lit by its slope: waves bend the depths
behind them, catch the lamps and have a dark side. `HorizonMotion` moves it.

- **Opening:** it waits until the dialing screen has gone, and so does its sound. The water
  closes in from the rim while the sound swells; on the bang (1.35 s) a column of white water
  bursts out of the Ring, falls back past the surface and leaves it rippling.
- **Going through:** each person who steps in, and the Drone, harder, send a train of waves from
  the point they touch.
- **Closing:** the water tears off the rim and drains, turning, into the centre in 1.1 s.
- **A dial that fails** (owner, 2026-12-31; `HorizonFailure`, 3 to 4.4 s, each with its sound):
  - *wrong address:* seven clamps hold, the eighth keeps slipping; the water creeps in from the
    rim, never meets in the middle and slides back;
  - *not enough charge:* the water comes dim, browns out in stutters and drains;
  - *not enough capacity:* it comes too fast and too bright, lightning runs over it, and the
    breakers cut it off at once;
  - *blocked on the other side:* the wormhole opens, strikes something solid three times, sets
    like slate with red cracks, and drains.
- **Reduced motion:** the water only comes and goes; no column, no drain, no ripples. A failed dial
  keeps its colour and brightness but nothing flickers or strikes.

## 8. Base station (full screen under the Ring overlay, owner decision 2026-12-25)

**Images:** the pictures `ref_base_*.png` and `overlay_base.png` show the older lit plan table
and no longer hold. Regions are in `layout.json` (`base_*`). The frame around it is section 4.

- `base_glass`: the 3D cut-away fills the whole screen, with dark rock on every side of the
  level (`BaseSurround3D`), so it never ends in black. A soft shade at the top and the bottom
  keeps the words over it readable.
- **Rooms:** each kind of room has its own floor and light (`RoomFinish`, drawn by
  `RoomFloors3D`): planks in Quarters, a green checker in the Infirmary, tread plate under
  orange light in the Power Plant. The colours stay muted, so furniture and people stand out,
  and a room that is off is dark. No name is written on a floor. A room that simply runs has no
  tag until it is pointed at (or under the cell cursor); then its name shows. A tag also shows
  when there is more to say: a site and its progress, a room that is off, NO WAY IN, the MW in
  Power, the places taken in Staff.
- **Room card:** a sheet of paper beside the selected room, joined to it by a thin line, and
  gone when nothing is selected. It never covers the tray, the Ring or the readings. The name,
  what the room is doing with a progress bar, staff faces (filled; dimmed while the person is
  not at work there, with a moon while they rest; a press on one unassigns the person), empty
  places (+) and the power switch with its MW. Pressing an empty place opens a picker beside the
  card (owner, 2026-12-26), like the mission sheet's: everyone on base of the room's role, free
  people first, then those in another room (picking one moves them), then those on a team
  (dimmed). An unfinished room's places have no + and cannot be pressed. The key in its corner opens a drawer under it:
  doors, installed items, what can be installed, and Demolish: a red key with a bulldozer, held to
  confirm, its refund and time on its hover.
- `base_levels`: a bronze disc for each level, the current one lit, and under them **DIG**
  (a down arrow; the next level and its cost under it). Pressing it opens a paper
  card beside it (`DigConfirm`) with the cost and the time, and its Dig key starts the dig. While
  a level is being dug the card asks to stop it and gives the refund (owner, 2026-12-27).
- `base_console_modes`: **Build, Power, Staff, Security** as words, the current one amber and
  underlined. Security is there once a Security Post or a blast door exists. The tray
  (`base_console_tray`) depends on the mode, with no plate behind it:
  - Build: a small model of each room (`art/ui/rooms/`, made by `tools/room_models`), its name
    and price. Pick one and a green ghost follows the cursor on the plan; click to place; right
    click or Esc cancels.
  - Power: supply, use and charging on one line; one breaker per powered room (lever up
    amber = on). Rooms on the plan turn amber or grey and show their MW. Pointing at a breaker
    (mouse, or keyboard or gamepad focus) lights its room on the plan and rings its level's key
    (owner, 2026-12-25).
  - Staff: everyone on base as faces (name, role letter, room); drag one onto a room's empty
    slot (a dashed amber line follows), or onto the tray to unassign. Choosing one (a face, or a
    figure in the base) shows their card over the tabs (owner, 2027-01-02): face, name, role and
    skill, any injury, room, what they are doing, where they do better and pay. The key in its
    corner closes it; it hides while a face is dragged, and the room card stands clear of it.
    Pointing at a face writes nothing.
  - Security: squads and doors.
  - Build and Staff open as a grid (owner, 2026-12-31): a small key over the tray's right end,
    there when the row is too long to see whole, grows the tray upwards on a dark plate, six
    tiles to a row; past four rows it scrolls. Picking a room or a person closes it, as does
    Esc; while a face is dragged it folds back to one row, so that no room is covered, and then
    opens again. The choice holds from one of the two tabs to the other.

## 9. Lab station

On the Ring overlay (section 4) since 2026-12-26. The whole screen is a cork board
(`LabCork`); what is known hangs on it on paper. No steel and no glass. Regions `lab_*` in
`layout.json` (`LabLayout`); `ref_lab.png` and `overlay_lab.png` show the look it replaced.
Research rules: `docs/content/research-and-progression.md`.

- `lab_tabs`: one plain word with its symbol per discipline the player has opened; the
  current one is amber and underlined, and a red dot marks NEW projects. A tab appears only
  when its discipline opens.
- `lab_board`: projects are paper cards 270 × 78 held by a pin: a bronze disc with a progress
  ring, the name and one status line (Done with a tick, research points and cost, progress and
  points an hour in amber, Queued n), with a red New tag until it is first opened. Red thread runs from a done project to what it
  opened; from one still to do the thread is pale. Only projects the player can see are drawn;
  nothing locked appears. The selected card has an amber edge.
- `lab_panel` (right): the selected project on a pinned sheet, only as tall as what it says:
  icon and name, discipline and tier, what it GIVES as a list, three tiles for research points, cost and
  the staff needed (and pieces or specimens when they apply), what it NEEDS as a ticked list,
  and Start (amber) and Add to queue at the foot (Remove from queue while the project waits in
  one). The sheet stands on the region's foot and grows upwards, so the keys keep their place from
  project to project (owner, 2026-12-27). Start is off and reads In progress while the project runs; on a busy bench a line above
  it names the project it would set aside. A project set aside reads "62% · paused" on its
  card, one whose building was demolished "62% · stopped"; the sheet shows how far it got in
  place of NEEDS, and Continue in place of Start.
- **A running project that stands still says why** (owner, 2026-12-25): "62% · staff resting" on
  its card, the same words on its bench and on the building's card in the Base, and a sentence
  above the sheet's keys that also says when or how work goes on ("Paused: the staff are
  resting. They work from 06:00 to 22:00."), with Start reading Paused. The reasons: damaged, no
  power, intruders, a requirement that no longer holds, nobody assigned, and staff on the way,
  resting, called to the Gate Room, injured, away, or with no way in.
- `lab_benches` (bottom left, beside the Ring): one paper **bench** card per research building,
  290 wide, scrolling when there are more: the building and its staff of the right field, the
  current project with a progress bar, its queue as small icons, and the research points an hour
  it puts out now ("30 pts/h"; 0 while its staff rest); an idle bench says so with a
  lit amber lamp.
- **The Permits tab** (owner, 2026-12-27) lists what only lets the player build or install
  something: its cards and sheet say the time (they go by the clock, not by points) and "Free", with no tier and no staff tile, and one
  "Permits · no staff needed" bench stands in place of the buildings' benches.

## 10. Office station (owner decision 2026-12-28: the director's desk in 3D)

**Studies:** the owner picked idea B (a modelled desk) with idea A's side tabs. Regions are
`desk_*` in `layout.json` (`DeskLayout`); the things on the desk stand where the 3D scene puts
them (`OfficeDesk3D`, `art/3d/office/`).

The Office opens on one modelled desk seen from the director's chair, filling the window under
the Ring overlay (section 4). Every object on the desk is a control; there are no props (the
lamp is the light). The desk replaces the 2D desk of 2026-12-16 and its filing cabinet.

- **Desk**: a wooden desk under a banker's lamp, a dark office wall behind it. The pointer (or
  focus) warms a thing and shows its name with one line of news under it; the words on the
  things themselves are laid on them, so they stay sharp and translate. In a blackout the lamp
  is out and the room is on red emergency light. The picture is drawn only when something on it
  changes.
- **What each thing opens**: the cork board the request board; the star globe the locations; the
  red telephone the factions; the small Ring the artefacts; the letter tray the documents; the
  card box the personnel; the log book the Log; the clipboard the finances; a photograph its
  world's record; the candidate files the dossier; the orders sheet Base › Energy.
- **Cork board**: up to three request cards, in progress first, then accepted: a letterhead in
  the party's colour with its name, the title, the time left, and a red ORDER corner on an
  issued order. Until the opening checklist is first completed the Committee's **orders sheet** lies on the
  desk: GET THE RING RUNNING with a tick box per line that ticks itself.
- **Clipboard**: FUNDS, the balance, today's net change and a plot of the last 30 daily
  balances.
- **Letter tray**: one sheet per unread document, at most three; the hover line counts them.
- **Photographs**: a print of the Drone's picture for each of the three most recently changed
  known worlds (home never), with the world's name (its address code while it has none), a round
  sticker in its classification colour (green, amber, red; grey while unclassified) and a yellow
  slip with the money the findings would bring if reported now. None lies there before any
  world is known.
- **Candidate files**: the top file shows the face, name, role and skill (diamonds, never
  asterisks); the hover line counts the files. The blotter is empty with no candidates.
- **Open pages**: every section lies on the same desk, soft and dim behind it. The drawers and
  the board open in `desk`; the dossier, the Factions folder and the Log book in `book`, as wide
  as the desk and about the middle of a wider window. A page starts under the call plate, so a call never covers it.
- **Side tabs** (`tabs`, down the right edge, only beside an open page): requests, personnel,
  locations, documents, factions, artefacts, Log and finances, each a manila divider with a
  symbol, its name on hover and a red count of what waits (accepted requests in hand,
  candidates, unread documents). The open section's tab is lighter and joins the page. A tab
  opens its section directly.
- **Request board**: a cork board (Cork004) in a wooden frame over the desk, with three
  columns. ACCEPTED: requests accepted in a call and not started, and the optional ones a
  call pinned there (`RequestDef.optional`: no ORDER corner). IN PROGRESS: the ones
  the player moved there, and every issued order from the start (an order cannot be moved
  back). CLOSED: fulfilled, failed and lapsed requests with a result stamp; the newest two
  are pinned and a slip counts the rest ("+3 FILED IN LOG"). A click on an ACCEPTED card,
  or a drag to IN PROGRESS, starts it; a drag back to ACCEPTED undoes it
  (`WorkOnRequestCommand`, a saved `worked_on` mark on the request with no rule effect and
  no limit). Cards stack down a column, overlapping more as more are pinned; a hovered
  card lifts, and a small card beside it gives the text, what is left to do and the reward. Offers are accepted or declined in the call that brings them, never on the
  board, so offered and declined requests are not on it. DESK goes back.
- **DESK key** ("← DESK", `DeskLayout.KEY`; owner, 2026-12-22): every drawer, folder, book and
  board laid on the desk has it in the desk's top left corner, with the tabs starting to its
  right. It and Esc go back to the bare desk. F4 and the Office key always open the Office.
- **Personnel folder** (owner, 2026-12-22; rebuilt 2026-12-28): a manila folder on the desk with
  ROSTER and CANDIDATES divider tabs. The left sheet lists the people, one line each: an edge
  in the role's colour, the face, name, role, skill as diamonds, the post (red when they have
  none or are hurt; candidates: days left) and the pay. Filter keys over it keep those with no
  post or one role, each with its count; a key with nobody is not shown. The right sheet is the
  chosen person's page: a large photo, the facts, the rooms their role can work in (posts
  taken, and what the person would add), and an amber "Send to <room>" for the chosen room.
  Unassign sits beside the post; Show on plan and Dismiss (hold) at the bottom. A candidate's
  page has the offer and Hire.
- **Documents folder** (owner, 2026-12-22): one paper slip per document on the left, filtered
  by kind, and the open document as a typed sheet on the right; "Read with…" lays a second
  sheet beside it. World dossiers are not documents: what is known of a world is in its
  record in the Locations drawer.
- **Finances folder** (owner, 2026-12-22; the old Command tab, still `CommandView` in code):
  opened from the clipboard and the readings' funds: the money lines on the left sheet, the
  funding summary or the picked line's breakdown on the right. It has no requests: those are
  on the cork board and the request board, and offers in the call and on the wire. These three folders show the same desk and tabs (`DeskBackdrop`).
- **Dossier** (from the candidate files): one large open folder for the chosen candidate (a large
  photo, name, role, skill, preferred work, pay, fee, days left on the list, and the rooms they
  could work in with the posts taken), with a tab clipped
  along the top for every candidate (a click moves between them) and a steel tray with two
  hand stamps beside it (owner, 2026-12-25): a green handle for HIRE and a red one for
  REJECT, the word on a paper label on the mount. A stamp lifts under the pointer and goes
  down on its ink pad when pressed. HIRE files the person onto the roster (the bed count is with the
  readings); REJECT takes the candidate off the list at no cost (`RejectCandidateCommand`). The
  next file then opens; with none left, or on DESK, the dossier closes. A refused HIRE is
  greyed and says why in red (no free bed, not enough funds). The wire's REVIEW key opens
  the dossier. Current staff stay in the Personnel folder and on the Base.

Textures: `art/ui/desk/` (CC0, ambientCG), tinted in code; paper is Paper006 over a flat
paper colour.
