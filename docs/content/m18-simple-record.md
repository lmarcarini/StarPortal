# M18 The simple location record

Owner design, 2026-12-19, worked out in the project thread and approved with mock-ups. It
simplifies the location record, the Drone, the threat model and the mission sheet, and turns
the office cabinet's Worlds drawer into a Locations card index. It replaces parts of
`location-record.md` (sections 2 to 5) and of `interface-reference.md`; where they disagree,
this document wins.

Mock-ups (1920 x 1080, drawn over the current build):

- `docs/playtest/ui-redesign/m18-report-surveyed.png`: a surveyed location's folder.
- `docs/playtest/ui-redesign/m18-report-drone-only.png`: a location seen only by the Drone.
- `docs/playtest/ui-redesign/m18-mission-sheet.png`: the mission sheet.
- `docs/playtest/ui-redesign/m18-mission-sheet-picker.png`: the sheet with the person picker open.
- `docs/playtest/ui-redesign/m18-locations-drawer.png`: the Locations drawer pulled out.
- `docs/playtest/ui-redesign/m18-study-icons.png`: the six study icons, close up.

## 1. Owner decisions (2026-12-19)

1. **No internal name.** The record never shows the world's authored name or its generated
   designation. A location is the player's name for it, else "Unnamed location", plus a short
   **address code** derived from its address (section 2).
2. **The top of the record is objective:** name and code, Biome, Temperature, Atmosphere,
   Threat level, the six study icons, and the points of interest. Everything else (the flavour)
   is below, in Field notes, which scroll.
3. **One threat level per location.** It is the highest real level of the location's threat
   categories (`ThreatRules.highest_level`): None, Low, Moderate or High. Only a **Survey**
   (a soldier-led trip) learns it; until then the record shows a "Not surveyed" stamp.
4. **Every field check uses that one level.** An event's difficulty is its base plus the
   location's threat level (None 0 to High 3). The categories still exist under the hood: they
   decide **which** events happen (a cold world still throws Environmental events, weighted as
   today) and **who** rolls (the lead profession of the event's category). The player reads
   which hazards to expect from the Drone's picture and the three Drone facts. Nothing tells
   them outright; if playtests show players are confused, we improve the hints, not give the
   answer.
5. **The Drone reports only Biome, Atmosphere and Temperature.** It no longer estimates
   threats, photo fields or anything else. Its photo and feed stay. A loss still rolls at launch,
   now against the one threat level (none at None or Low, about 3% at Moderate, about 12% at
   High); a loss adds the "Drone lost: cause unknown" history line and nothing else.
6. **The thermal camera (E16)** stays as a way of seeing on the feed. It no longer fills
   anything in the record.
7. **No knowledge steps.** A field is known or not. Unknown, Estimated, Measured and Confirmed,
   the knowledge dial, threat ranges and "from photo" notes are gone from the interface.
8. **Reports pay a finding's full value once it is known** (any confidence counts as known).
   Biome, Atmosphere and Temperature pay nothing: the Drone gives them for free. The threat
   level, learnt by a Survey, pays as one finding (section 5).
9. **The mission sheet** shows one threat stamp, the team as faces, the team's stars per threat
   type (Hazards), and the six study icons the team will fill (Will study), with a green NEW tag
   on those the record does not have yet. No lamps, no "every check at ..." line, no individual
   skill dots.
10. **Team slots:** click a slot to open the person picker; drag a face onto another slot to
    swap them (any two slots, the leader's included).
11. **Locations, not Worlds,** everywhere the player reads it (the cabinet drawer, its card
    index, the desk).
12. **Many locations:** the Locations drawer pulls out as a card index with divider tabs as
    filters, biome chips, and a sort switch. The folder tabs above an open record only hold the
    pinned and the most recently opened locations.

## 2. The address code

A short, stable label for a location the player has not named, and a second handle for one
they have. Built from the location's address key (`AddressEntry.address_key`, or the world
record's address): a 32-bit FNV-1a hash of the key, written as `L D · D L` (a letter, a digit,
a middle dot, a digit and a letter, e.g. `K7·3A`), letters from `ABCDEFGHJKLMNPRSTUVWXYZ` (no I,
O, Q). Pure (`AddressCode.of(address)`), the same on every machine and every load. Two locations
may collide; the code is a label, never an id.

## 3. The record (a location's folder)

The office's record folder replaces `LocationRecordPanel`'s plain controls. Two pages:

**Left page, the objective block (no scrolling):**

| Row | Shows | Known from |
| --- | --- | --- |
| Photo | The Drone's latest photo, clipped on; a blank frame before any flight | Drone |
| Name | The player's name, else "Unnamed location" in grey; a pencil to rename (RenameWorldCommand) | Player |
| Code | The address code in a box | Dial |
| Status line | "SURVEYED · 2 TRIPS", "DRONE ONLY", "LOCKED" | Derived |
| Biome | Barren, Ice, Desert, Steppe or Forest | Drone (CLIMATE fact) |
| Temperature | Average at the Ring, °C | Drone |
| Atmosphere | None, Thin, Breathable or Toxic | Drone |
| Threat level | A rubber stamp in the level's colour with one to three pips; "NOT SURVEYED" stamp before a Survey | Survey (THREAT fact) |
| On file | The six study icons (section 4), each in its colour when on file, grey until then | Teams |

Unknown values show "—".

**Right page, scrolling:**

- **Points of interest:** one line per landmark, notable structure, water source and
  recoverable object the record knows, with a pin. "None found yet." before any.
- **Field notes:** everything else, grouped by trip and by subject, newest first: the trip
  pages (who went, days, what happened), climate, day length, plants and animals, water,
  resources, lore, and the Drone's flights and hails as one-line entries. A soft fade and a
  scroll bar say there is more below.

**Beside the folder:** three steel console keys in the frame's style: **DIAL** (ring icon;
dimmed without the address), **PLAN TRIP** (team icon; dimmed before Expeditions unlock or
before the location is reached), **REPORT** (funds icon; lit amber with the money due, e.g.
"+$420k", dark with nothing to report).

## 4. The six study icons

Six subjects replace the five profession sections. Each is a line icon with its own colour
when on file (grey when not), and a caption. Hover: the subject, what is on file, and who
studies it.

| Icon | Caption | Colour | Facts | Studied by |
| --- | --- | --- | --- | --- |
| Shield | THREATS | red | THREAT | a Survey (soldier leader) |
| Two peaks | TERRAIN | brown | TERRAIN, RING_SITE, LANDMARKS | Engineer, Soldier |
| DNA helix, tilted 45° | LIFE | green | PLANTS, ANIMALS, BIOLOGICAL_RESOURCES | Scientist, Medic |
| Cut gem | RESOURCES | purple | MINERALS, WORKABLE, RARE_MATERIAL, ENERGY_POTENTIAL | Scientist, Engineer |
| Open teardrop | HYDROLOGY | blue | WATER | Medic |
| Column | RUINS | stone grey | STRUCTURES, INSCRIPTIONS, TARGETS | Analyst |

A subject is **on file** once any of its facts is known. "Studied by" is derived from
`ProfessionReturns.FIELDS` (a profession studies a subject when it fills any of the subject's
facts), except Threats, which only a Survey fills. The same icons and colours are used on the
record, the mission sheet, the desk's field report folders and the Locations cards' hover.

## 5. Money

`ReportRules` keeps its table and its "first of its kind" and repeat rules, with three changes:

- A finding pays **100% of its value once known**; the 10% / 50% / 100% steps go. Findings
  already reported at a lower step pay the difference once on the next report.
- CLIMATE, ATMOSPHERE and TEMPERATURE pay nothing.
- The five per-category threat lines become one **Threat level** finding worth **$200k**,
  paid when a Survey learns it.

## 6. The mission sheet

Top: MISSION SHEET, the team number and purpose; the destination's photo, name, code, the
Drone line ("Temperate forest · 14 °C · Breathable") and the threat stamp.

- **Team:** one face per slot (the leader's framed in the purpose colour), name and profession.
  An empty slot is a dashed outline with a "+". Clicking any slot opens the **person picker**
  beside the sheet. Dragging a face onto another slot swaps the two (the leader's included; a
  new leader re-stamps the purpose). Gamepad: A on a slot opens the picker, Y then a second
  slot swaps.
- **Person picker:** a paper card beside the sheet. Profession filter tabs (All, Sol, Eng, Sci,
  Med, Ana); one row per person: face, name, profession, skill dots, and FREE or the room they
  work in (pickable since 2026-12-27; GO warns that they leave the post). Hovering a row previews the change on the sheet
  (amber stars under Hazards, and the study icons it would add). Clicking places the person in
  the slot and closes the picker; Esc or the cross closes it.
- **Hazards:** one row per threat category the player sees (Environmental, Biological, Hostile,
  Technological, Anomalous; Inhabitants once people are found), each with the team's stars
  (`TeamStars`, unchanged rules: the best member of the lead profession, whole stars, at most
  five). No known-threat column and no lamps.
- **Will study:** the six study icons. Coloured when someone on the team studies it, grey when
  nobody does; a green NEW tag on a studied subject the record does not have on file yet.
- **Kits** and **SEND** as today.

## 7. The Locations drawer

The office cabinet's WORLDS drawer is relabelled LOCATIONS. Pressing it slides the drawer out
over the desk as a card index:

- **Divider tabs** (filters): All, Not surveyed, Report due, Team there, Pinned, each with its
  count. One is active at a time.
- **Biome chips** under them: Barren, Ice, Desert, Steppe, Forest; toggles, any combination,
  none means all.
- **Cards**, one per known location except home: a threat-coloured edge (grey until surveyed),
  the Drone photo, the name (grey "Unnamed location" when unnamed), the code, biome, threat
  level ("—" before a Survey), status, a yellow slip with the report money due, a red pin when
  pinned, a team icon when a team is there. Hover lifts a card; clicking opens its record.
- **The drawer front:** a brass sort switch (Name, Address, Threat, Last visit; default Last
  visit) and the total count. The list scrolls (wheel, drag, gamepad).
- **Pins** are saved (they already are: `AddressEntry` pins); pinning from the record or the
  card's corner.

The folder tabs above an open record hold the pinned locations and the last opened ones, at
most six. Everything else is reached through the drawer.

## 8. What changes in the code (outline)

- `FieldCheck.difficulty` and `DroneRules.risk_level` use `ThreatRules.highest_level`.
- `DroneFlightEffects.fly` raises only CLIMATE, ATMOSPHERE and TEMPERATURE; photo cues, threat
  estimates, the thermal record effects and the loss's category estimate go. `PhotoCues`,
  `KnownThreats` and `DroneRules.estimate_after_losses` go when nothing else uses them.
- A Survey's return keeps confirming THREAT (and the categories, still used for reasons in the
  field notes).
- `ReportRules` pays per section 5.
- `AddressCode` (new, pure), `StudySubjects` (new, pure: the six subjects, their facts, on file,
  studied by roles).
- The record UI (`src/ui/record/`) is rebuilt as the folder; `RecordText`'s profession
  sections, knowledge icons and threat rows go.
- `TeamStars` keeps its stars and drops the known-threat column and the lamp;
  `TeamStarsPanel` and `BringsBackText` are replaced on the sheet by Hazards and Will study.
- The mission sheet's free-faces strip is replaced by the person picker and slot drag.
- `FilingCabinet` / `CabinetDrawer` gain the Locations card index; `FieldReportRules` and
  `ReportFolder` use the six study icons.
- Save format: no bump expected. Old confidence entries stay valid; anything above NONE counts
  as known. Drone-only estimates in old saves (photo fields, threat categories at POOR) may stay
  in the data but are not shown or paid.

## 9. Open for later

- Night vision and a long-range lens for the Drone (still ideas only).
- A label-maker search on the drawer front, if the drawer gets long.
- Whether the threat level should ever be learnt without a Survey (for example after several
  trips): not now.
