# M10 Many teams

Design for M10: more than one team can be out at once, one per address, and the mission
sheet shows how good the team being picked is at each kind of check. Builds on
`m9-expeditions-first.md` (sending, purposes, Hail team, mission orders) and
`m3-beyond-the-ring.md` section 4 (field days, checks, rescue).

**Owner brief (2026-11-28):** we are limited to one team out. Allow one team per
address/planet. While building a team, show a team status: a star rating for how good the
team is at the different checks (military, scavenging, ...), based on the members'
professions and ranks.

**Owner decisions (2026-11-28):**
1. A team due home while the Ring is linked elsewhere **waits for a free Ring**. Rescue clocks
   keep running.
2. Stars = **best rank in the profession, plus a depth bonus** for extra members of it.
3. Stars appear on the **mission sheet while picking** and on the **mission order sheet**.
4. **No cap** on teams out: one per address, limited only by free staff.
5. **Rescues first:** a MISSING team calling for rescue takes the free Ring before any
   routine return.
6. **Talk only through an open portal:** a team can be heard, hailed or ordered only while the
   Ring is open to the world it is on (the M9 rule, kept for every team).
7. **Backups count:** extra people in the same profession raise that check's chance (in M10,
   so the stars and the odds agree).
8. **Archaeology** will be the way to retrieve addresses that are "free" today; the owner
   reviews that after M10. M10 only shows the row.

Everything else is a PO proposal. Numbers are starting values to tune in the playtest.

---

## 1. One team per address

- `ExpeditionRules.gate_error` stops refusing with `BUSY` when *any* team is out. It refuses
  only when a team is already at **the connected world** (`TEAM_THERE`, replacing `BUSY`).
- The send rail follows from that. Dial a world with a team on it and the key shows
  **HAIL TEAM**. Dial a world with no team and it shows **SEND TEAM**. Nothing else on the
  rail changes.
- People already out are not on base, so `free_people` already leaves them out. Nobody can
  be on two teams.
- Mission orders: an order to a world that has a team on it when it fires fails with
  `TEAM_THERE`, the same way an order with someone not free fails today.

## 2. Teams and the Ring

The Ring links to one world at a time, so every team-to-base contact still needs the Ring
open **to that team's world**.

- **Field days** end on time, silently, for every team. Nothing about that changes.
- **Returns and calls** need the Ring. When a team is due home, or calls for rescue, and the
  Ring is linked to another world (outgoing or incoming), the team **waits**. The same rule
  already holds while CAIRN's wormhole is open. When the Ring goes idle, waiting teams take it
  one at a time: teams calling for rescue first, then the others, earliest due first. The incoming lock from team A's world must close before
  team B's can open.
- **Rescue windows and overdue timers keep running while a team waits.** Keeping the Ring
  busy elsewhere has a cost, and the alert says so: "Team T-2 is waiting for the Ring."
- **Hail team** talks to the team at the connected world only. Come through, Recall and
  Come home now act on that team.
- **Charge at maximum** and anything else that reads "the team out" read the team at the
  connected world, or (top bar, alerts) the list of teams.

## 3. Naming and seeing several teams

- Each trip gets a **team number** at departure: T-1, T-2, ..., counting up for the whole
  game. The Log already says "T-1 (Purpose, leader)"; that number becomes the real one.
- **Team card:** the card shows the team at the connected world. When the Ring is idle, a
  small strip lists every team out (number, purpose stamp, world, days left or MISSING).
  Picking one shows that team's card, read-only, with no hail.
- **Top bar / alerts:** a rescue alert per missing team; the "team away" indicator shows a
  count ("3 teams out").
- **Hall:** the ramp crew and the leader mark show the team going through or coming home.
  Nothing else changes.

## 4. Team stars

A panel on the mission sheet (and the order sheet) under the picked team, live as people
are added, removed or made leader. One row per check:

| Row | Profession that rolls it | Typical events |
| --- | --- | --- |
| Military | Soldier | loose scree, stalkers, watchers |
| Science | Scientist | dust front, spore bloom, false bearings |
| Salvage | Engineer | thin ice, buried chamber |
| Archaeology | Analyst | none yet (no field event rolls an analyst) |
| Medical | Medic | no roll: any medic turns a serious injury into a light one |

Today only three professions roll field checks. Proposal: keep all five rows so a team's
shape reads at a glance. The Archaeology row is greyed "no checks yet" for now. The owner
plans to make Archaeology the way to retrieve addresses that are "free" today, and will
review that after M10. The
Medical row shows the medic's stars, with the tooltip "Softens serious injuries."

**Stars per row** (0 to 5, in half stars):

```
stars = check_skill(best member of the profession)   # rank 1-5; seriously injured counts 1
      + 0.5 x (other members of that profession)      # depth bonus
      capped at 5
```

No one of the profession on the team means 0 stars, drawn as five empty outlines with a
red "none" tag, because the check rolls at skill 0 then.

- The row for the **purpose's own check** (the leader's profession) is highlighted in the
  purpose colour, so a Military team shows its Military row lit.
- Each row has a tooltip, and the gamepad focus shows it too. It names the person who would
  roll, e.g. "Rolled by Sgt. Okafor (rank 4). +1 backup."
- **Backups in the roll (owner decision 7):** the best person still rolls, and each other
  member of the same profession adds **+5%** to the chance (`FieldCheck.BACKUP_PERCENT`), up to
  the usual 95% cap. An injured backup still counts; one with a serious injury does not.
  `FieldCheck.chance(skill, difficulty, backups)`. A half star on the panel is a +5% backup on
  the roll, so the stars and the odds agree.

Code: a pure `TeamStars` (`src/expedition/team_stars.gd`):
`rows(state, pick) -> Array[TeamStarRow]` with `profession`, `stars` (float), `roller_id`,
`backups`, `is_purpose`. A `TeamStarsPanel` draws them, kept separate because
`mission_sheet.gd` is at 381 of 400 lines.

## 5. Data and saves

- `GameState.expedition: ExpeditionState` becomes `GameState.expeditions: ExpeditionsState`.
  It holds `teams: Array[ExpeditionState]` (only teams out; a cleared team is removed),
  `next_team_number`, and `documents` (moved out of `ExpeditionState`, since it is base-wide).
- Lookups: `at_world(world_id)`, `connected(state)` (the team at the Ring's world),
  `is_out_at(world_id)`, `any_out()`, `waiting()` (due, earliest first).
- `ExpeditionState` gains `number: int`. `mode` keeps AWAY / MISSING. IDLE goes, because an
  idle team is not in the list.
- **Save v33 with migration:** a v32 `expedition` that is AWAY/MISSING becomes the only entry
  of `teams` with number 1. Its `documents` move up. This is a simple wrap, so a migration is
  cheap, unlike the clean breaks of v29 to v31.
- The `&"expedition"` random stream stays one stream. Teams resolve in team-number order each
  tick, so runs stay deterministic.

## 6. Cards (milestone M10)

| Card | Title | Blocked by |
| --- | --- | --- |
| M10-01 | Contract: `ExpeditionsState` list, team numbers, documents moved, lookups; save v33 + migration; callers read `connected()` (no behaviour change yet) | none |
| M10-02 | One team per address: `gate_error` → `TEAM_THERE`; ExpeditionSystem/Rescue run every team; Ring queue for returns and calls (earliest due first); "waiting for the Ring" alert | M10-01 |
| M10-03 | Hail and orders per world: Hail team / Recall / Come through / Charge at maximum act on the connected team; mission order `TEAM_THERE` | M10-02 |
| M10-04 | Seeing many teams: team-card strip, top bar count, per-team rescue alerts, Log numbers | M10-02 |
| M10-05 | Team stars: `TeamStars` rules + `TeamStarsPanel` on mission sheet and order sheet, purpose row lit, tooltips | M10-01 (independent of 02-04) |
| M10-07 | Backups in the roll: `FieldCheck.chance(skill, difficulty, backups)`, +5% per backup of the profession, serious injuries excluded; expedition text shows it | none |
| M10-06 | Flow test (two teams, crossing returns, rescue while the Ring is busy), soak, playtest guide `docs/playtest/m10.md` | all |

M10-05 can land first if the owner wants the stars sooner. It reads only the pick, not the
team list.

## 7. Owner answers (2026-11-28)

- Waiting order: **rescues first**, then the earliest due.
- Talk to a team only while the Ring is open to its world. The strip shows other teams
  read-only.
- Backups raise the chance: card M10-07, in this milestone.
- Archaeology retrieves addresses that are "free" today: reviewed after M10.
