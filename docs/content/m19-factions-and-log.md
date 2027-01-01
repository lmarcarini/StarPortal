# M19 Factions folder, Log book and location names

Owner design, 2026-12-20, worked out in the project thread and approved with mock-ups ("go
with your recommendations"). It follows M18 (`m18-simple-record.md`): the Factions list and the
operations Log get the same diegetic treatment as the Locations drawer, the internal location
name disappears everywhere the player reads it, and the Archive's old Worlds tab goes.

Mock-ups (1920 x 1080, drawn over the current build):

- `docs/playtest/ui-redesign/m19-factions-folder.png`: the Factions folder.
- `docs/playtest/ui-redesign/m19-log-book.png`: the Log book.

## 1. Owner decisions (2026-12-20)

1. **No internal location name anywhere.** Every place that names a location (the Log, the
   wire, alerts, the top bar, the gate monitor, team cards, debriefs, conversations, specimens)
   uses the player's name for it, else "Unnamed location" plus its address code (section 2).
2. **Authored document titles** that carry an internal name ("World dossier: LINTEL") use the
   location's address code instead ("World dossier: N8·0P").
3. **The Archive's Worlds tab is removed,** with the old World Report panel. Every location is
   reached through the Office's LOCATIONS drawer and its folder (M18).
4. **Factions open from a sixth cabinet drawer,** FACTIONS, under LOCATIONS. The Command
   folder's Factions sub-tab goes.
5. **Temperament is shown from the start** (not learnt).
6. **The Log becomes a logbook** grouped by day, filtered by divider tabs, with location names
   as links.

## 2. How a location is named

`LocationName.of(world_id, state)` (new, pure, in the UI layer) returns:

- the player's name when they gave one: "Verdant";
- else "Unnamed location K7·3A" (the `WorldNames.DEFAULT_KEY` text and the address code).

`LocationName.with_code(world_id, state)` returns "Verdant (K7·3A)" for the places that have
room and benefit from the code (the Log's search text). Home is "Site CAIRN" as today.
`AddressBookText.name_of_world` delegates to it, so its ~20 callers change at once; the
authored `WorldDef.name_key` is no longer shown anywhere (it stays as content data).

## 3. The Factions folder

The cabinet has six drawers, top to bottom: DOCUMENTS, LOCATIONS, FACTIONS, PERSONNEL,
ARTEFACTS, LOG. FACTIONS opens a manila folder over the desk with one tab per faction met, in
the order met, each tab with a swatch of the faction's accent colour. The DESK key goes back.

**Left page:**

| Row | Shows |
| --- | --- |
| Seal | A round seal in the faction's accent colour with its initial |
| Name | The faction's name, large |
| Kind line | EARTH AUTHORITY or ALIEN PEOPLE · MET <date> (the Committee: from the start) |
| Standing | Five segments, Hostile to Allied, coloured; the current step is solid and circled, the others faded |
| Temperament | One tag per trait (ANTAGONIST, TERRITORIAL, RECEPTIVE, STEADFAST) with its one-line effect; "Nothing unusual." when none |
| What their standing means | Ticked and crossed lines derived from the rules (section 3.1) |
| Their locations | The known locations they hold (`WorldRecord.controller`): photo, name, code; a click opens the location's folder |

**Right page (scrolls):**

- **Open requests:** one card per open request from this faction: title and time left.
  "None open." when empty.
- **Dealings:** the kept causes (last ten), newest first: date, reason, and an arrow up or down
  with the step it reached. "First spoken to" closes the list for an alien faction.

### 3.1 What their standing means

Derived, never authored per faction:

- **Raids:** "Raids on the base" (crossed, red) while Hostile and the faction can raid
  (`IncursionRules`); "No raids on the base" (ticked) otherwise, for a faction that can raid.
- **Their worlds:** for a Territorial faction, "Teams are welcome on their worlds" (ticked) at
  Friendly or above, else "Surveys and salvage on their worlds anger them" (crossed).
- **Contact:** for a Receptive faction, "A first Contact trip to their world wins a step" until
  it has, then nothing.
- **Research:** one line per research project revealed by a `StandingAtLeastCondition` on this
  faction: ticked "Research: <name>" when the step is reached, else crossed "Research: <name>
  (<step>)".

## 4. The Log book

LOG opens a cloth-bound logbook over the desk: one ruled page with a red margin.

- **Day headings:** "FRIDAY 09 JANUARY 2026" bands; entries under them newest first.
- **An entry:** the time (HH:MM), the group icon in the group's colour, the line. A dial keeps
  its glyph strip at the right.
- **Location links:** a location in a line is drawn as its name (blue, underlined when named;
  grey "Unnamed location" when not) and its code in a box. Clicking opens its folder on the
  Office desk.
- **Open keys:** a small amber key at the right of the entry: REPORT on a team's return (the
  team report, as today), READ on a received document (opens it in the Archive), PHOTO on a
  Drone flight that took a photo (opens the location's folder).
- **Divider tabs** above the book replace the kinds dropdown, each with its count:

  | Tab | Kinds |
  | --- | --- |
  | ALL | every entry |
  | GATE | dial, lock, close, console, horizon, drone |
  | TEAMS | expedition |
  | BASE | power, research, incursion |
  | PEOPLE | staff |
  | FACTIONS | faction, committee |
  | PAPERS | document |

- **The book's foot:** a FIND strip (searches the line text, location names and codes
  included) and the count of entries shown.

The Archive keeps Documents and Artefacts; its Log tab is replaced by the book (the LOG drawer
and every "go to the Log" link open the book).

## 5. What changes in the code (outline)

- `LocationName` (new, pure, `src/ui/record/location_name.gd`);
  `AddressBookText.name_of_world` delegates to it.
- Documents: the titles and opening lines that name SILL, LINTEL or MILESTONE use the player's
  name for it, else the code, written as `{@world_id}` tokens that `LocationName.fill` fills at
  runtime (codes depend on the galaxy's seed; the name since 2027-01-01). Pictures of documents
  carry no location name.
- Removed: `WorldsSection`, `WorldReportPanel`, `WorldReportText` (whatever only they use), the
  Archive's Worlds tab, `ArchiveView.open_record` / `show_worlds` (callers go to the Office).
- `FilingCabinet.DRAWERS` gains `factions`; `FactionsFolder` (new, office) with
  `FactionFolderRules` (new, pure: the standing lines, the locations, the dealings); the
  Command view's Factions sub-tab, `FactionsPanel` and the wire's "go to Factions" re-point.
- `LogBook` (new, office) with `LogBookRules` (new, pure: groups, day bands, links, open
  keys), `LogBookLine` (an entry worded and wrapped), `LogBookPaint` and `LogBookParts`; the
  wording of an entry moves to `LogLineText`, and the Archive's `LogList`, `ArchiveLogRow` and
  `LogKindIcon` go.
- No save change.
