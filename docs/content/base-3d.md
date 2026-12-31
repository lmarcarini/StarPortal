# The Base as a 3D cut-away

Design for issue #542 (milestone M16): the Base station's centre view becomes a 3D
cut-away of the base, people walk everywhere instead of appearing where they are needed,
and rooms get real doors.

Bible: [interface-reference.md section 8](interface-reference.md#8-base-station-owner-decision-2026-11-17-the-lit-plan-table-option-b)
(the plan table this replaces), [m4c-incursions.md](m4c-incursions.md) sections 3 and 4
(walking speed, blast doors), [interface-pass.md](interface-pass.md) section 5 (staff
walk, ambient life), [m26-staff-and-money.md](m26-staff-and-money.md) (staff and rooms).

Status: draft for the owner's approval.

## Owner decisions

- **2026-11-17:** the owner preferred the 3D cut-away (option A, mock-up
  `base_A_cutaway.png`) over the lit plan table, but put it in the backlog because the
  interface came first. Management stays as on the plan table (console modes, room
  panel, level keys, DIG); only the centre view changes.
- **2026-12-09:**
  1. **Doors are free.** A room's doors are placed by the player, cost nothing and take
     no time to build.
  2. **The blast door becomes an upgrade of a room door.** The blast doors that close a
     corridor cell today stay, under the name **bulkhead**.
  3. **No cafeteria for now.** People drift now and then to rooms that exist and stop to
     chat.
  4. **Walking is part of the simulation**, not only something drawn: where each person
     is gets saved, and it decides whether they are working.
  5. Parked for later: **fatigue** (a fatigued person works less well for a while, a
     milder kind of injury), which a cafeteria could reduce. Still no morale.

---

## 1. What changes and what does not

| Changes | Stays |
| --- | --- |
| The centre of the Base station: a 3D cut-away instead of the 2D plan | The frame, top bar, wire, station keys and gate monitor |
| People are seen walking room to room on every screen | The console modes BUILD, POWER, STAFF, SECURITY and their trays |
| Rooms have doors the player places | The room panel, level keys L1 to L4 and DIG |
| A person works only while in their room | Rooms, costs, power, research and every other rule |
| A team walks to the Gate Room before leaving | The mission sheet and the Gate hall |

The 2D plan stays in the game until the 3D view does everything it does (section 10).

## 2. The view

- **Camera:** a fixed three-quarter view from above, about 50° down, as in the mock-up.
  It turns in 90° steps (Q and E when nothing is being placed; placement keeps Q and E for
  turning the room), zooms between a whole level and about two rooms, and pans with the
  edge of the screen, the arrow keys or the right stick.
- **One level at a time.** The level keys choose it. The level below shows through
  nothing: levels are separate, and a lift or stairs is marked with an arrow to the level
  it joins.
- **The cut-away:** walls on the two sides facing the camera are drawn low (waist high),
  walls on the far sides full height, so every room's floor and people are visible. When
  the camera turns, the low and high sides swap.
- **Undug rock** is a dark block with the faint grid on top. A dug, empty cell is a bare
  concrete floor. A room being built shows its floor and a hazard-striped outline with the
  progress, as the plan's site tiles do now.
- **Labels:** each room has a small steel tag above it (as in the mock-up): a lamp (on,
  off, site), the name and the staff count present / slots, e.g. `RESEARCH LAB 2/4`. The
  selected room has the amber outline on its floor edge.
- **Power mode** tints room floors amber (on) or grey (off) and shows their MW on the tag,
  as the plan does now.

## 3. How the base is built in 3D

Everything is generated from the base state, in code; nothing is placed by hand. Building,
demolishing and digging update the view at once.

- **Kit:** the Quaternius MegaKit and Sci-Fi Essentials already in `art/3d/` (CC0). The
  MegaKit's pieces are 4 m modules (floors 4 × 4 m, walls about 5 m tall, double doors
  about 4.2 m wide).
- **Scale (owner decision 2026-12-09):** one grid cell is 3 m, and the kit is drawn at
  0.75 scale (walls 3.75 m, doors 3.15 m wide).
- **Tint:** the kit's clean sci-fi materials are tinted to the industrial palette the same
  way the Gate hall does (`gate_hall.gd`), with the hall's concrete and metal textures.
- **Shell:** one floor tile per cell; a wall piece on every cell edge where a room meets
  rock or a different room; corner pieces where walls meet, except between two low walls,
  which simply meet square; a door frame where a room has a door (section 5). Corridors use a darker floor and lower walls.
- **Drawing:** one MultiMesh per kit piece, rebuilt for a level when that level changes,
  so a full level is a few dozen draw calls.
- **Dressing:** each room type has a list of props placed relative to its footprint and
  turned with it: desks, computers, lockers, crates and lights from the kits, plus props
  the kits do not have (beds, generators, capacitors, lab benches, containment cells,
  medical beds), built in code from simple shapes in the kit's style, as the Ring was.
  The list also names each room's **work spots**, where people stand or sit.
- **The Gate Room** shows the Ring from the existing generated mesh, at room scale.

**Artefacts** (2026-12-22) stand on hover pallets in the Gate Room and the storage rooms and glide
between them (`BaseArtefacts3D`); see [m4-core-systems.md](m4-core-systems.md) section 5.

## 4. People

- People are the existing 2D-HD figures (`StaffSprite3D`), the same as in the Gate hall:
  each person keeps their look everywhere.
- Each tick the simulation says which cell each person is in (section 6); the view moves
  the figure smoothly from cell to cell and puts it on a work spot when it arrives.
  Walking, working and resting poses come from the existing sprite sheets.
- Two people stopped next to each other in a corridor turn to face each other: that is a
  chat (section 7).
- In STAFF mode, dragging a figure (or a face tile from the tray) onto a room assigns them
  there, as today; they then walk there.

## 5. Doors

**What a door is.** A doorway on the edge between a room cell and a cell of a corridor,
lift or stairs (a **hall**). Rooms still never open straight into each other.

- **Placing a room** adds one door by itself, on the first edge that touches a hall
  (edges tried in a fixed order). If no hall touches the room yet, the room has no door,
  shows a NO WAY IN lamp on its tag and an alert, and gets a door by itself as soon as a
  hall is built next to it.
- **The player adds, moves and removes doors** in BUILD mode with a DOOR card on the
  tray: click an edge between a room and a hall to add or remove one. Doors are free and
  instant. A room may have any number. Removing the last door is allowed, with the NO
  WAY IN warning.
- **Walking:** a person or intruder steps between a room and a hall only through a door.
  Inside a room and along halls they move freely, as now.
- **Blast door upgrade:** a door can be upgraded to a blast door from the room panel
  ($50k, 2 hours, no power: the numbers of today's blast door). A blast door is OPEN or
  SEALED, toggled by a click or a command, also while paused; intruders breach it as
  today's blast door (15 ticks, Breachers 8), and a breached one goes back to a plain
  door. Door plating fits blast doors as it fits bulkheads now. The Gate Room's doors
  cannot be upgraded (the Shutter closes the Ring).
- **Bulkheads** are today's blast doors, unchanged: built on a corridor cell, sealing the
  corridor. They are renamed in the interface only; saves keep `doors`.

## 6. Walking in the simulation

Path finding already runs in the simulation (`BasePaths`, M4c). Squads and intruders walk
**2 cells a tick, and a lift or stairs takes 1 tick per level**; staff use the same speeds,
so everyone on the base moves alike. A tick is a game minute, one second at 1×, so a walk
across a 36-cell level takes about 18 ticks. Injured people walk 1 cell a tick.

**Each person on base has a position** (cell and level) and a **state**:

| State | Means |
| --- | --- |
| `AT_ROOM` | In a room, staying: working there, resting, or visiting |
| `WALKING` | On a path to a destination, with a purpose |
| `AWAY` | Not on base: on an expedition |

**A purpose** says why they walk: `WORK` (to their assigned room), `REST` (to a bed),
`DRIFT` (a short visit, section 7), `MUSTER` (to the Gate Room for a team, section 8) or
`HOME` (back from the Gate Room after a trip).

- **An assignment counts when the person arrives.** A room's staff for every rule
  (research, workshop, power plant, infirmary, security post) are the people assigned
  to it **and inside it**. All of these rules go through one function, so the change is
  made once.
- **Assigning someone** (any way: slot button or drag) sends them walking to
  the room. Unassigning sends them to rest.
- **Arrivals:** a new hire appears at the base entrance (the top cell of the first lift or
  stairs on L1, or else the Control Room's first door) and walks to their room.
- **Unassigned people** rest in a Quarters (section 7).
- **When the base changes** (a door sealed or removed, a room demolished, a level dug), the
  paths of everyone walking are found again from where they stand. Someone with no path
  waits where they are and tries again each hour. People standing in a room that is
  demolished are unassigned and walk out by its nearest door.
- **Soldiers in a squad** move with their squad (M4c); the squad's position is theirs.
- **During an incursion** work stops (M4c); staff keep the positions they have, and the
  incursion rules decide what civilians do, as now.

## 7. Shifts, rest and drifting

The day and night rules move from the plan's ambient movement into the simulation, with
their own seeded random stream (`walk`).

- **Shifts:** as today, everyone works by day (06:00 to 22:00); at night, one person in
  four stays on shift (by a fixed rule from their id) and the rest go to rest.
- **Rest:** a person resting walks to the Quarters with a free bed nearest them and stays
  there. With no Quarters, or no free bed, people rest where they are. Resting is never
  working, also in one's own room (owner, 2026-12-25).
- **Drifting:** a person at work rolls once an hour; with a small chance (starting value
  3%) they go on a short break: a walk to another room or to a corridor cell where
  another person on a break is, a stay of 10 to 30 ticks, and back. Two people on a break
  in the same corridor cell are chatting. A room never loses its last worker to a break.
- **Cost (owner decision 2026-12-09):** about one break every two days per person (3% an
  hour over 16 working hours), each about 20 minutes of work; the numbers are in
  `balance_config` for the playtest.

## 8. Teams to and from the Gate

- **Picking someone in the mission sheet calls them**: a `MUSTER` command sends them
  walking to the Gate Room while the rest of the sheet is filled in. Taking them off the
  sheet, or closing it without GO, sends them back to work.
- **GO** sends the team once everyone is in the Gate Room. Until then the sheet's GO key
  shows how many are still on the way and the longest walk left; pressing it marks the
  team to leave the moment the last one arrives. A wormhole opened for the trip keeps
  draining while the team gathers, so calling the team before dialling pays.
- **A mission order from a closed gate** calls the team first and dials when they are
  all in the Gate Room.
- **A returning team** walks out of the Gate Room: the injured to the Infirmary if there
  is one, everyone else back to their rooms (or to rest at night).
- **The Gate hall** shows the same people: whoever is in the Gate Room on the base is in
  the hall, walking in at the blast door or standing at a post; the team on the ramp is
  the team that has gathered, not one that appears when picked.

## 9. Data and saves

- `PersonState` gains: `cell` (Vector2i), `level`, `walk_state` (AT_ROOM, WALKING,
  AWAY), `purpose`, `dest` (cell and level), `stay_ticks` and `path_index`. The path
  itself is not saved; it is found again on load.
- `RoomState` gains `doors`: a list of `RoomDoorState` (cell, side, kind PLAIN or BLAST,
  mode OPEN or SEALED, breach ticks, build ticks left, paid, installations).
- `BaseState.doors` keeps today's blast doors, shown as bulkheads.
- Expeditions gain a `MUSTERING` phase before departure.
- New balance values: drift chance, break length, injured speed share.
- **No save version bump.** Every new saved field is optional and its default is worked out
  on load: a person with no position is put in their assigned room, a Quarters or the
  Control Room by `WalkSystem` the first tick it runs (people are placed lazily, so old
  saves load as they were); a room with no `doors` key gets its doors by the placing rule
  in section 5 (`RoomDoors.assign_placed`, called by `GameSetup`); an expedition with no
  `mustering` key has none; expeditions in progress are unchanged.
- The new `walk` random stream is seeded like the others.

## 10. Order of work and switching over

The rules (doors, walking, teams) are built first and shown on the **2D plan**, so the game
stays playable and the rules are tested before the 3D view exists. The 3D view is built
beside the plan, in grey boxes first, then dressed room by room. When the 3D view does
everything the plan does, it becomes the Base station's centre and the 2D plan is removed.

Performance target: a full level with 60 people at 10× holds 60 frames a second on a
modern integrated graphics card (the owner's machine), and stays playable in the
software renderer the workspace tests with.

## 11. Out of this design

Fatigue and a cafeteria (parked by the owner), surface buildings, people sitting on
furniture with matching animations, doors that animate open for each person (they are
drawn open), lights that follow the day and night cycle.

## 12. Questions for the owner

None open. Settled on 2026-12-09: 3 m cells with the kit at 0.75 scale; about one break
every two days per person.

## 13. Cards (milestone M16)

| Card | Issue | Title | Type | Blocked by |
| --- | --- | --- | --- | --- |
| M16-01 | #542 | This design (#542) | design | none |
| M16-02 | #697 | Room doors: state, placing rule, paths through doors, save | contract | 01 |
| M16-03 | #698 | Doors on the 2D plan: DOOR card, NO WAY IN, blast door upgrade | feature | 02 |
| M16-04 | #699 | Walking in the simulation: positions, states, paths, save | contract | 02 |
| M16-05 | #700 | Work counts only in the room | feature | 04 |
| M16-06 | #701 | Shifts, rest and drifting in the simulation | feature | 04 |
| M16-07 | #702 | Teams muster at the Gate Room and walk home; the 2D plan and Gate hall follow the simulation | feature | 04 |
| M16-08 | #703 | 3D kit set-up: scale, tint, piece loading | tooling | 01 |
| M16-09 | #704 | Shell builder: floors, walls, cut-away, rock, sites | feature | 08 |
| M16-10 | #705 | Camera and levels | feature | 09 |
| M16-11 | #706 | Halls, lifts, stairs and doors in 3D | feature | 09, 02 |
| M16-12 | #707 | Using the plan in 3D: select, place, doors, dig, tags, power tint | feature | 10, 11 |
| M16-13 | #708 | People in 3D and drag to assign | feature | 10, 04 |
| M16-14 | #709 | Dressing A: Control, Gate Room, Research Lab, Workshop | content | 09 |
| M16-15 | #710 | Dressing B: Quarters, Infirmary, Personnel Office, Ready Room | content | 09 |
| M16-16 | #711 | Dressing C: Power Plant, Capacitor Bank | content | 09 |
| M16-17 | #712 | Dressing D: Security Post, Artefact Vault, Containment | content | 09 |
| M16-18 | #713 | Dressing E: Bio Lab, Xenotech Lab | content | 09 |
| M16-19 | #714 | Switch over: 3D becomes the Base view, 2D plan removed, flow test, performance, playtest guide | test | all |

Dressing cards are reviewed by the owner from a screenshot beside the mock-up, as UI cards
are (interface-reference.md).
