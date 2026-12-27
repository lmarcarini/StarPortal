# M9 Expeditions first

Design for M9: exploration through the Ring becomes the core of the early game. Any open gate
with no team on the far side can take a team, picked freely there and then; the leader's
occupation sets what the expedition is for; one key talks to a team that is out; the far
Ring's console goes. Builds on `m3-beyond-the-ring.md` section 4 (expeditions),
`interface-rethink.md` section 4 (Gate station) and the M4.9 cards (send rail, mission sheet,
team talk, mission orders).

**Owner brief (2026-11-28):** early on, exploration should be essential and part of the core
gameplay.
1. Unify Signal and Hail team: once a team is sent, that key stands where Send team was.
2. Sending is simple: while the gate is open and no team is on the other side, fill a team
   and send it.
3. No required places and no auto-fill: anyone can go. One place is the expedition leader;
   the leader's occupation sets the purpose (a military leader makes a military
   expedition). The purpose is shown clearly and the leader is visibly marked.
4. No far Ring console. Some expeditions will return addresses instead; the full address plan
   comes later.

**Owner decisions (2026-11-28):** five purposes, one per role; the purpose **replaces** the
Survey / Recover choice; a team is **1 to 4 people**, anyone on base and not injured; mission
orders stay, with the team picked on the order sheet in the same free way.

Everything else is a PO proposal. Numbers are starting values, to tune in the playtest.

---

## 1. The early loop

```
dial a world -> look (pole camera, canister, MOTH) -> send a team -> hear from it
     ^                                                                 |
     +---- new addresses, targets and people <---- the team comes home +
```

The first lock already unlocks Expeditions (unchanged, `ExpeditionUnlock`), so the second
thing a new player can do at the Ring, after looking, is send people through. Who leads
decides what comes back: soldiers first to an unknown world, scientists to survey it,
an analyst to read its Ring's log and its ruins, an engineer to bring something home, a
medic to meet whoever lives there. Since the console is gone, **an analyst-led trip is the
way to new addresses** (section 6), so every new region needs people going through.

## 2. Sending a team

**When TEAM is ready:** the Ring holds an outgoing wormhole (not an answered incoming one),
Expeditions are unlocked, no team is out (AWAY or MISSING), at least 10 minutes of open time
are left (time and charge, `MARGIN_TICKS`, unchanged), and at least one person is free (on
base, not injured). The hover reason names the first that fails.

**Pressing TEAM** opens the mission sheet on the open world, **empty**. The player fills it
(section 3) and presses **Go**. Go needs only a leader; the team walks through at once and the
sheet closes. There is no planning step any more: the `PLANNED` mode goes, and so does the
plan memory (`last_plans`, `MissionDefaults`).

There is no long stay and no duration dial: the long stay and its Field camp research (E19) were removed until they have a real reward (owner, 2026-12-18).

## 3. The team

- **Four places, one marked LEADER.** Only the leader is required; places 2 to 4 are
  optional. No place asks for a role.
- **Picking.** The sheet lists everyone free, each with portrait, role icon and skill. Tapping a
  person puts them in the first empty place, so the first person tapped leads. Tapping a person
  on the sheet takes them off. **Make leader** on a member swaps them with the leader. Gamepad:
  A adds or removes, Y makes leader.
- **Who cannot go:** people away, injured, or already on the team. Someone who works in a room can go: the first GO lists who leaves which room and a second GO sends them. They lose the post and come home unassigned; going back to it by themselves is not built yet (owner, 2026-12-27).
- **The rest of the team still matters.** Field checks already roll the team's best person in
  the event's role, at skill 0 when nobody of that role went (`FieldCheck`). The sheet shows
  what the team is weak in: one line per missing role that this purpose's events check, for
  example "No soldier: hostile encounters roll at skill 0."
- A team of fewer than four is lost or rescued the same way; "all four" in the rescue rules
  becomes "the whole team".

## 4. The purposes

The leader's role sets the purpose. Each purpose sets the days in the field, which field events
can happen, and what comes back.

| Leader | Purpose | Days | Comes back with | Its edge |
| --- | --- | --- | --- | --- |
| Soldier | **Military** reconnaissance | 1 | Threat raised to GOOD with its reasons; the world's targets marked recoverable (as a MOTH Close look) | Never blind; soldier checks are 1 easier; later trips to this world are not blind |
| Scientist | **Scientific** survey | 2 | Today's Survey: world SURVEYED (Confidence +3 the first time), threat and biohazard GOOD, a survey report | None beyond the survey |
| Engineer | **Salvage** | 1 | One recoverable target brought home (today's Recover); with none known, the team searches and marks targets recoverable but brings nothing | The only purpose with a choice: the target, on the sheet, each one by its name |
| Analyst | **Archaeological** | 2 | The far Ring's log copied (section 6); on ruins, a 30% chance of one more address and any marks document on the targets | Addresses |
| Medic | **Contact** | 1 | On a world with people or a controller: they are met (`FactionRules.meet`), standing +2, and the world's first conversation opens at the debrief. Elsewhere: nothing new, and no warning on the sheet | Injuries in the field are one step lighter for the whole team |

**Blind runs** (M4c-22): any purpose but Military sent to a world never Probed goes blind
(threat one step higher in its rolls, first contact later). Survival training still removes it.
A Military trip counts as Probed for later trips.

**Field events by purpose** (the pool of 8): `false_bearings` fits Scientific and
Archaeological; `buried_chamber` fits Salvage and Archaeological; the rest fit any purpose, as
now.

**A failed trip:** a wasted day fails Salvage (as Recover today) and Archaeological (the log is
not copied); the others bring back what they did on their good days.

## 5. The leader and the purpose, seen

The purpose is never just a word in a list. Each has a colour and an icon (the leader's role
icon) used everywhere it appears:

- **Mission sheet:** the leader's place is first, larger, under a brass chevron plate stencilled
  LEADER. Across the top, a rubber stamp in the purpose colour: "MILITARY EXPEDITION", with one
  line on what it brings back and the days. With no leader the stamp reads "NO LEADER" and Go is
  off. Changing the leader re-stamps the sheet with a short thump, so the change is noticed.
- **Team card** (rail, hail, debrief, team report): the leader's portrait first with the chevron,
  the stamp beside the world name.
- **On the floor:** the leader walks through first and back first, with an armband in the purpose
  colour (an outfit layer on the M8 body sprite; if the kit cannot take one yet, a small chevron
  marker floats above the leader).
- **The wire and the Log** name both: "Military expedition under Maj. Ruth Adair went to
  KESTREL."

## 6. The far Ring's console goes

The CONSOLE key, `ReadConsoleCommand`, the "console read" world flag and its Log lines are
removed. The far Ring's log (`ConsoleLog`: two to four nearest worlds, stable per world) stays
as data; what changes is who reads it.

**Until the address plan is written (owner: "we can plan this out later"):**
- An **Archaeological** expedition copies the far Ring's log into the Address Book on its first
  successful trip to each world, the same addresses the console gave. Ruins add the 30% extra
  address that Survey used to roll; Scientific no longer rolls it.
- The MOTH **Ring** scan keeps reading the older log (1 to 2 more addresses), unchanged.
- Story documents still give addresses as now.

This keeps the galaxy fill-in the bible describes (story puzzles open regions; the far logs fill
them in) but makes it cost a trip. The bible's gate spec ("Ring consoles" in where addresses come
from, and the wormhole actions) is updated by the removal card.

## 7. Hail team (Signal folded in)

Once a team is out, the rail's TEAM key **becomes HAIL TEAM** (the team's icon with a speech
mark). The separate HAIL key is then only for the world's people or controller.

**HAIL TEAM is ready when** the base has the Ring radio (S18, 2026-12-22) and the wormhole goes
to the team's world, it is not an answered incoming
lock, and no conversation is running.

**Pressing it:**
- **Team AWAY:** the team answers as today (status, days done, injuries) with the orders Carry
  on, Come home, Stay longer.
- **Team MISSING:** the same card as the team's own call, with Come through and Hold on. Come
  through is the old Signal: the team reaches the Ring 15 minutes later if the gate stays open,
  and each member rolls to have survived (unchanged). The Signal key and command go.

The team's own call (incoming) is unchanged: answer it and the same card opens.

## 8. Mission orders

The order sheet (dial, send and close in one go) gets the same free picker, leader place and
purpose stamp. The team is picked when the order is given and held on the order.

**Owner decision (2026-11-28, #594 closed):** when the order reaches its send, the team picked
goes exactly as picked. If anyone on it is no longer free (injured, away, gone), the send is
refused: the order fails, the gate closes and the wire gives the reason. Nobody is dropped and
no one is promoted, so the purpose never changes behind the player's back.

## 9. Data and saves

- `ExpeditionState`: `Objective` becomes `Purpose` (NONE, MILITARY, SCIENTIFIC, SALVAGE,
  ARCHAEOLOGICAL, CONTACT), set from the leader's role at Go and kept for the trip. `team`
  becomes `leader_id` plus `member_ids` (0 to 3). Modes: IDLE, AWAY, MISSING. `last_plans`
  goes. The purpose table (role, days, events, colour, icon) is data, not code.
- `WorldsState`: the console-read flag goes; a "log copied" flag takes its place.
- `MissionOrder` holds the picked team.
- **Save v31, clean break** (as v29 and v30): no migration; scenarios are rewritten.

## 10. Owner answers (2026-11-28)

1. **Saved teams** come as a second step, after M9: the player can save a team as a favourite
   and load it on the sheet with one press (never automatic). Not in M9's cards; filed as a
   backlog card.
2. **Contact anywhere, no warning.** A Contact trip to a world with nobody there is allowed and
   the sheet says nothing about it: judging the trip is the player's job.
3. **The full far-log copy is fine for now.** Expedition rewards get a thorough review later.

## 11. Cards (milestone M9)

| Card | Title | Depends on |
| --- | --- | --- |
| M9-01 (#585) | Design: expeditions first (this document) | none |
| M9-02 | Contract: free team, leader and purpose in ExpeditionState; send without a plan; save v31 | M9-01 |
| M9-03 | Purposes: returns, days, field events, blind rule and edges | M9-02 |
| M9-04 | Remove the far console; the Archaeological log copy; bible gate spec | M9-03 |
| M9-05 | Mission sheet: free picker, leader place, purpose stamp, no auto-fill | M9-02 |
| M9-06 | HAIL TEAM replaces Send team; Signal folded into Come through | M9-02 |
| M9-07 | The leader seen: team card, debrief, wire lines, armband on the floor | M9-05 |
| M9-08 | Mission orders pick their team (closed: not needed, section 8) | M9-05 |
| M9-09 | Flow test, soak bot and playtest guide (docs/playtest/m9.md) | all |
