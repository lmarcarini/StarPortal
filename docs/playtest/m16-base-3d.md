# Playtest guide: M16, the 3D base

The Base station's centre is now a 3D cut-away of the base, and the people in it walk. This guide
lists what to try and what you should see, and then asks you some questions. (The older
`docs/playtest/m16.md` is the M1.6 guide for the Gate console; this one is the M16 milestone.)

There is no setting to switch any more: the 3D view is the only Base view. The old 2D plan still
exists underneath it, unseen, and takes the clicks.

Plan on 30 to 45 minutes. Keep notes as you play (see "Questions for the owner").

## 1. Look around

Start a **new game** and open **Base** (F3). You should see the whole level as a cut-away: rooms
with steel name tags, corridors between them with muted cable trays, the Ring on its platform in
the Gate Room.

- **Wheel** or the triggers zoom; a **right drag**, the arrow keys, the right stick or the screen
  edge pan. The closest zoom shows about two rooms across.
- **Q** and **E** (or the stick clicks) turn the camera 90 degrees. The two walls nearest the
  camera drop so you can see in (the cut-away).
- **PageUp / PageDown** or the **L1..L4** keys change level.

## 2. Furnished rooms and people

Zoom in on the Control Room, the Gate Room, the Power Plant and the Quarters. Each room has its
own furniture; screens glow a dim grey-green, never cyan; machines are lit warm when the room is on.

People stand at desks, benches and beds; a small dark disc sits under each figure. At the start of
a day shift most people stand at their work spot; during the day some walk off for a short break
in a corridor or another room and come back. At night about one person in four works and the rest
sleep in **Quarters**.

Check: does a worker stand at a desk spot at noon? Do figures read at the default zoom?

## 3. Build, doors and the DOOR tool

1. In **BUILD** pick a room and place it beside a corridor. It gets **one door** on the first edge
   that touches the corridor. A room beside no corridor shows a red **NO WAY IN** lamp until one
   comes.
2. Pick **DOOR** in the palette. Hover an edge between the room and a corridor: the hint says
   add or remove. Click to remove the door, click again to give it back.
3. Upgrade a door to a **blast door** (needs the blast door research) and seal it from the room
   card or the SECURITY tab.

## 4. Assigning people and walking

1. Assign a person (STAFF tab, drag a face onto a room, or click the figure and then the room).
   They **walk** there. The room card counts **present / slots**; a walker counts only on arrival.
2. Drag a figure (it lifts and goes dim) onto another room. Drop it on the tray to unassign.
3. Let a night pass (use the fast speed). People off shift walk to Quarters and sleep; a room can
   be empty at night. They walk back at 06:00.

## 5. Teams and the Gate

Pick a team and press **GO** (open a wormhole first). The team **musters**: they walk to the Gate
Room while the sheet shows who is still on the way. They leave in the tick the last one arrives.
When they come back they appear in the Gate Room and walk to their rooms (the injured to the
Infirmary).

## 6. Power and security

- **POWER** mode tints rooms amber (on) or grey (off) and the tags show MW. Switch rooms from the
  tags as before.
- During an incursion, **intruders** you can see are red diamonds with their count; where a group
  was last seen a hollow diamond fades. Squads are numbered square tags.

## Questions for the owner

1. **Walking feel.** Is the walking speed right (the same as the squads' at normal speed)? Does
   the glide between a spot and the corridor look natural?
2. **Break rate.** Do people drift off on breaks too often, too rarely? Is an empty-looking room
   at night a problem?
3. **DOOR tool.** Is it clear which edge you are about to change? Do you miss a keyboard or
   gamepad way to pick an edge?
4. **Cut-away.** Do the two dropped walls help or get in the way? Would you rather turn the camera
   less often, or have a button?
5. **Figure size.** Are people big enough at the default zoom (they are 1.3 times their first
   size now)? Do you want a closer maximum zoom, or a toggle that shows names over heads?
6. **Furnishing.** Which rooms look empty or cluttered? Does the Gate Room read as the centre of
   the base? Any room that you cannot tell apart from another?
7. **Performance.** Does it stay smooth with 60 people on your machine?

## Decisions you may want to revisit

Collected from the earlier M16 pull requests (#715 to #731).

- **Doors.** Doors are assigned when a room is placed, sites included. A hall placed beside a room
  with no doors gives it one, even if you removed its last door. Gate Room doors are allowed like
  any room. The blast upgrade needs the same research as the bulkhead; removing an upgrade still
  being built refunds 75 percent, a built one refunds nothing; a breached blast door loses its
  plating. The DOOR tool is mouse only.
- **Walking.** People are placed lazily by the walk system (assigned room, else Quarters, else
  the Control Room). The entrance is the first built lift or stairs on Level 1. Walking to a room
  aims at its first cell, then the figure goes to its work spot. Injured people walk at half
  speed (at least one cell a tick). A room being demolished sends its people to Quarters. With
  no reachable Quarters they stay and retry hourly.
- **Present counts.** Soldiers standing outside a post that has a squad count as with the squad.
  Civilians sheltering in an incursion still count where the room says. Walkers keep their slot
  but are shown dim; the headline number is the people present.
- **Shifts.** Night work is one person in four, chosen by a stable hash of the id (it differs from
  the old rule). Rooms may be empty at night. Breaks only by day (06:00 to 22:00), rolled hourly.
  Anyone may take a corridor break once someone is in a corridor (the first corridor cell is a
  hangout). A person already in a full Quarters is never evicted. There is no rest pose: sleeping
  people use the idle pose on their bed spot.
- **Teams.** Mustering is a record on the expeditions state (one team at a time); releasing any
  member drops it. A team whose wormhole closes stays mustered. Lent soldiers never walk and
  count as gathered. A team that can no longer go is released and walks back. A base with no
  Gate Room sends teams at once. The soak bot's GO now needs ticks for the team to gather.
- **The 3D shell.** One cell is 3 m; walls are 2.25 m (the kit's 3 m at 0.75). Corners only where
  two equal walls meet. A site shows floor and a hazard outline, no walls. Levels are dug whole.
  Quarter 0 looks from the south-east. The camera is orthographic.
- **Controls in 3D.** Q and E turn the camera and no longer cycle stations on the Base tab (the
  F-keys still do); placing a room keeps Q and E for the room. On a pad the stick clicks turn
  the camera, the triggers zoom and the right stick pans. Arrow keys pan the camera and move the
  cursor; the pad moves the cursor only.
- **Tags.** Fixed pixel size; a small room gets a shorter tag; neighbouring tags can overlap.
- **Dressing.** Props at the kit's 0.75 scale, yaw 0 faces south; a desk's sitter sits on its
  south side; work spots equal staff slots; the Ring is the existing mesh. One bunk per two beds
  (Quarters has 2 bunks); the Infirmary has 8 beds, the Personnel Office 6 desks (3 with spots).
  Power machines glow warm and dim when running, never blue; the labs differ by their main prop,
  not by colour. Artefacts show as crates up to the room's slots (the Gate Room shows none).
- **People drawn.** Figures with no appearance record are not drawn. Gamepad assigning uses the
  select-then-place flow, not a drag.
- **This card.** The 2D plan is not deleted: it keeps the input and rules the 3D view uses. The
  old target brackets and the squad path preview of the 2D security layer are not redrawn in 3D.
