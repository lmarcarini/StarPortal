# M2.6 Staff and money

> **Note (2026-12-12, noise audit):** Committee Confidence, its allocation formula, the analysts' reports and the Confidence 0 warning were removed. Funding is the fixed stipend (location-record.md section 6). See the decision log.

Design for the M2.6 cards: people who work in rooms, hiring, salaries, Committee Confidence
driving the monthly allocation, and the month-end report. It is the second half of the
roadmap's M2 and builds on `docs/content/m25-lean-start.md`, which wins wherever this
document is silent. In the spirit of the owner's M2 feedback, it keeps the start lean, unlocks
things as the player goes, and keeps every effect visible.

Choices beyond the bible are PO proposals; all numbers are starting values for playtesting.
Units as before: money in $k, power in 5 MW blocks, one tick is one in-game minute.

---

## 1. People

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 1: salaries are per 30 days, charged daily.

**Roles in M2.6:** scientist, engineer and analyst. Each has a room to work in now.

**Roles that wait:** medic (M3, with the Infirmary and injuries) and soldier (M3, with
security squads and Threshold teams). Neither has anything to do in M2.6, so neither appears
in the candidate list yet. Scientists are not split into physics, xenobiology and linguistics
until those labs exist (M4); in M2.6 every scientist is a physics scientist, shown simply as
"Scientist".

**What a person has now:**

| Field | Values | Notes |
| --- | --- | --- |
| Name | Given name and surname | Drawn from a name list per pipeline; never the name of someone on base or on the list |
| Role | Scientist, Engineer, Analyst | Fixed for life |
| Skill | 1 to 5 | One number; it is the role's skill |
| Salary | $k a month | Steeper than skill (revised 2026-12-16): skill 1 = $12k, 2 = $27k, 3 = $45k, 4 = $72k, 5 = $105k (about $0.4k, $0.9k, $1.5k, $2.4k and $3.5k a day) |
| Lean | Base or Field | Added 2026-12-16: Base counts one skill point more in their room's work (research, building, defending the base); Field one more in expedition checks |
| Assignment | A room, or Unassigned | |

Nothing is hidden: the player sees every field.

**What waits:**

| Field | When | Why it waits |
| --- | --- | --- |
| Two traits | M3 | Need expeditions and teams to matter |
| Stress | M3 | Comes from off-world work and incidents |
| Injuries | M3 | Need the Infirmary, medics and expeditions |
| Clearance level | M4 | Comes with the intelligence game and plants |
| Hidden loyalty, plants | M4 | Faction play (Continuity, Halcyon) |

---

## 2. Recruitment

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 3; nothing here is monthly any more.

**A monthly candidate list (PO proposal).** A new game starts with a list of **four
candidates**, and on the 1st of each month, with the month-end report, the game draws a new
list of four. The list replaces the previous one;
candidates not hired are gone. Each candidate shows name, role, skill, salary, pipeline,
hiring fee and arrival time.

| Pipeline | Gives | Hiring fee | Arrives after | 1× | 10× |
| --- | --- | --- | --- | --- | --- |
| Academia | Scientists | 1 month's salary | 5 days | 2 h | 12 min |
| Military | Engineers | 1 month's salary | 3 days | 72 min | 7.2 min |
| Intelligence | Analysts | 1 month's salary | 7 days | 168 min | 16.8 min |

The list always holds at least one scientist and one engineer; the other two are drawn from
any pipeline. Skill is drawn 1–5 (current odds: m27-daily-rhythm.md section 3). Draws use the
recruitment system's seeded generator.

**The first list is fixed** so every new game opens the same way. Revised 2026-12-16 (owner:
"I don't need to make any choice, basically build a quarter and hire everyone"): each field's
pair sets a stronger candidate against a cheaper one with the other lean, so the two are a
choice. Revised again 2026-12-28 (owner: some first recruits were too good): each pair is a
skill 2 and a skill 1.

| Candidate | Role | Skill | Lean | Salary a day |
| --- | --- | --- | --- | --- |
| Dr Ines Moreau | Scientist | 2 | Base | $0.9k |
| Dr Kenji Arai | Scientist | 1 | Field | $0.4k |
| Sgt Dan Kowalski | Engineer | 1 | Base | $0.4k |
| Cpl Sara Lind | Engineer | 2 | Field | $0.9k |
| Lt Paulo Viana | Soldier | 2 | Field | $0.9k |
| Sgt Amira Haddad | Soldier | 1 | Base | $0.4k |
| Nadia Petrova | Analyst | 1 | Base | $0.4k |
| Owen Clarke | Analyst | 2 | Field | $0.9k |

Hiring all eight costs $156k in fees and $5.2k a day; with a Lab running, the $15k stipend
leaves about $6k a day for people (about four skill-3 hires). A drawn candidate's lean comes
from their name (no draw from the seeded stream). The salary table is steeper than skill
because skill counts linearly in rooms: cheap staff are better value per dollar, strong staff
better value per bed. The examples in section 7 predate this revision.

- **Hiring:** pick a candidate, press **Hire**. The fee is paid at once, a bed is reserved, and
  the person appears in the roster as "Arriving in 3 d 4 h". On arrival they are Unassigned,
  with a Log line: "Dr Ana Ferreira (Scientist, skill 4) has arrived."
- **Refused if:** funds are short ("Not enough money") or no bed is free ("No free bed. Build
  Quarters.").
- **No clearance check** yet: there is no risk to skip. The "skip clearance" choice comes with
  plants in M4.
- **Firing:** **Dismiss** (hold), from the roster. Immediate, no refund of the fee, no
  severance, no Confidence cost. Their bed frees at once. A person still arriving can be
  cancelled the same way; the fee is lost.
- **Leaving on their own:** nobody leaves in M2.6. Quitting comes with stress and loyalty (M3
  and M4).

**Salaries are paid even when the balance is negative**; going below zero is handled by
Confidence and bankruptcy (section 4).

---

## 3. Rooms and staff

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 2: analysts file +1 every 15 days.

**Slots.** Each staffable room shows its slots on the plan and in its SELECTED panel. Only
people of the matching role can fill a slot.

| Room | Slots | Unstaffed (floor) | Staffed effect |
| --- | --- | --- | --- |
| Research Lab | 4 scientists | Research at **25%** speed | Speed = max(25%, total skill ÷ 6), at most 200% (two skill-3 scientists = 100%); staffing is never slower than empty |
| Workshop | 2 engineers | Sites and digs **10%** faster | Bonus = 10% + 2.5% × total skill, at most 35% (two skill-3 engineers = 25%) |
| Control Room | 2 analysts | The portal cannot dial | The first analyst lets it dial. Each skill point adds 10% steadiness, at most 100% (below) |
| Gate Room, Power Plant, Capacitor Bank, Corridor, Stairs, Lift, Quarters | none | Works as now | |

**The Control Room runs the portal (owner, 2027-01-01).** Without an analyst posted there the Ring
cannot dial; an incoming wormhole and the Shutter work as before. Together the analysts make a
dialled wormhole steadier by 10% for each skill point (a Base lean counts one more), at most 100%:
it stays open that much longer, and whatever passes strains it less (strain ÷ (100% + steadiness)).

| Analysts posted | Steadier | Open time | A Drone flight strains | A team of four strains |
| --- | --- | --- | --- | --- |
| None | – | cannot dial | – | – |
| Skill 1, Base lean | 20% | 72 min | 13 to 29 | 28 to 48 |
| The same and a skill 2, Field lean | 40% | 84 min | 11 to 25 | 24 to 40 |
| Two of skill 5, Base lean | 100% | 120 min | 8 to 18 | 16 to 28 |

They are on call: rest, breaks and the walk to the room do not count against them; the injured and
those away with a team do not help. A wormhole keeps the steadiness it opened with, so an analyst
may go through it with a team. The room's card says what each person gives ("+20%" under the
face) and what they give together, and the person picker and the Personnel folder say what each
candidate would add. Rules: `ControlRoomRules`.

**No other room stops for lack of staff.** Every other room works at its floor rate unstaffed, so nothing
locks up and the M2.5 base still runs if the player ignores the Personnel tab. A room that is
**off** gives no staff effect; its people stay assigned and idle.

**Research speed.** The M2.5 "listed time" becomes the time for a standard crew: two skill-3
scientists (total skill 6). Excavation survey (2 days) takes 8 days with an empty lab, 2 days
with the starting crew, 1.5 days with skill 8, and 1 day at the 200% cap (total skill 12).
Total skill counts the scientists in **every lab that is on**.

**Research stays one project at a time in M2.6 (PO ruling).** Scientists in all labs pool
into the one active project, so a second lab adds four scientist slots, not a second project.
The Research tab keeps its single header and the "One project at a time." refusal. The
project pauses only when no lab is on. The palette note "One lab is enough until staff
arrive." becomes "More labs hold more scientists." (pt_BR "Mais laboratórios comportam mais
cientistas."). The 25% floor and the 200% cap apply to this pooled total for the one active
project: a second lab adds scientist slots, not a higher cap. *Later idea:* several projects at once, one per lab, with Start picking a lab.

**Engineers and building.** Engineers speed building only through the Workshop; there is no
separate per-site engineer bonus, so the speed-up stays in one place and is never counted
twice. The 25% the owner approved for the Workshop is kept as the staffed value; an empty
Workshop now gives 10%. Digs and sites still need no staff to proceed.

**Plants need no staff (owner, 2026-11-02).** A Power Plant always gives its full 30 MW and
has no staff slots in M2.6.

**Rule: supply drops take from charging first (PO ruling).** This extends the M2.5 rule for a
finishing room to every loss of plant output: a plant switched off or demolished. The game first lowers Capacitor Bank charge rates,
newest bank first, by just enough. Only if zero charging is still not enough does it switch
off the newest switchable rooms. It shows a message and a Log line, as in M2.5. This changes
the M2 plant-loss rule (rooms first, then charging) for the implementation card.

**Switching a plant off** is allowed when lowering charging covers the loss. It is refused
("Switch rooms off first") only if rooms would have to go off. This replaces M2's plant
switch-off refusal.

**Quarters: beds cap headcount.** The base starts with **6 beds** in the Control Room's crew
bunks (shown in the Personnel header, "Beds 5 / 6"). Each **Quarters** adds **4 beds**.
Headcount, counting people still arriving, can't exceed beds. Demolishing Quarters is refused
if it would leave more people than beds ("Dismiss someone first.").

**Quarters numbers, re-timed to M2.5:** 3 × 2 cells, **$150k, 2 hours**, 0 MW, upkeep
$10k. It returns to the palette **from the start** of M2.6: hiring is available from day 1,
and the first Quarters is needed as soon as the player hires a second person. Its lines are in the table below.

**New Now/Later lines** (replacing m25 section 4 for these rooms; the Power Plant keeps its M2.5 lines):

| Room | Now (en) | Later (en) |
| --- | --- | --- |
| Research Lab | Holds four scientists. More skill, faster research. | Splits into physics, xenobiology and linguistics labs. |
| Workshop | While on, sites and digs finish faster: 10% empty, 25% with two engineers. | Builds prototypes and equipment. |
| Quarters | Sleeps 4. Beds cap how many people the base holds. | Rest lowers stress. |

| Room | Agora (pt_BR) | Depois (pt_BR) |
| --- | --- | --- |
| Research Lab | Comporta quatro cientistas. Mais perícia, pesquisa mais rápida. | Divide-se em laboratórios de física, xenobiologia e linguística. |
| Workshop | Ligada, as obras e escavações terminam mais rápido: 10% vazia, 25% com dois engenheiros. | Constrói protótipos e equipamentos. |
| Quarters | Abriga 4 pessoas. As camas limitam quantas pessoas a base comporta. | O descanso reduz o estresse. |

**Infirmary: stays locked** until M3. Nothing in M2.6 injures anyone, and no medics exist. Its
locked row now reads "Requires expeditions (M3)".

**Fission plant:** stays a locked research row ("Requires staff" becomes "Requires
expeditions (M3)").

---

## 4. Money

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 1 and 2; nothing here is monthly any more.

**Monthly upkeep** gains salaries. At 00:00 on the 1st of each month the game pays the
allocation and charges room upkeep (half when off, as now) and all salaries, including people
still arriving.

**Committee Confidence, 0–100.** It starts at **50**. At each month-end the month's changes
are added up, capped at **±15 a month**, applied, and the new value sets the **next**
allocation:

> Allocation = $3,000k × (0.5 + Confidence ÷ 100)

| Confidence | 20 | 35 | 50 | 65 | 80 | 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Allocation ($k) | 2,100 | 2,550 | 3,000 | 3,450 | 3,900 | 4,500 |

At the start (50) the allocation is the M2.5 $3,000k, so nothing changes until the player
earns or loses Confidence.

**Causes** (each shown as its own line in the month-end report):

| Cause | Change | Rule |
| --- | --- | --- |
| New world locked | +5 each | First lock on a world ever |
| New world surveyed | +2 each | First pole-camera survey of a world |
| Research finished | +3 each | Each project completed this month |
| Reports filed | +1 each | Each analyst in a Control Room that is on |
| Within budget | +2 | Balance ≥ 0 after the month-end payment |
| In the red | −5 | Balance < 0 after the month-end payment |
| Idle month | −4 | No new lock, survey or finished research this month |

**Not a cause yet: failed dials.** The player is learning addresses by trial; punishing
misses would discourage the Archive work the game is built on. Dials cost energy already.

**Quarterly review, simplest form.** On 1 April, 1 July, 1 October and 1 January (the first is 1 April of year 1; the game's start on 1 January has none), the
month-end report adds a review line from the Committee, by Confidence after the month's
change:

- **70 or more:** "The Committee is pleased." A one-off grant of **$1,000k**.
- **30 to 69:** "The Committee notes your progress." No effect.
- **Below 30:** "The Committee questions this programme." No money; a warning only.

**Order at a month-end:** pay the allocation, charge upkeep and salaries, check Within budget
or In the red, apply the Confidence change, then (in a quarter month) the review and its
grant. The grant never decides the budget check; it lands after it.

Choosing which results to present, overstating them and scandals wait for M3, with the Command
tab.

**Bankruptcy and Confidence 0 only warn (owner, 2026-11-02).** The month-end report tracks
"Months in the red: 1 of 3", reset by any month-end at or above zero. Reaching 3, or
Confidence 0, gives a Log line and a message, not a game over. Ending the game comes later
(M3 or after), when a game-over screen exists.

---

## 5. Month-end report

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 5 (removed; replaced by the Command tab, section 4); nothing here is monthly any more.

At each month-end the report is written to the Log and a **non-blocking message** appears
("Month-end report: Confidence 50 → 65"); the game **does not pause** (owner, 2026-11-02).
Opening the message shows the report below; Close (B / Esc) dismisses it. It replaces the M2
one-line "Month-end:" Log entry and closes the M2 follow-up "month-end Log line".

```
+------------------------------------------------------+
| MONTH-END  1 February                                |
|------------------------------------------------------|
| Allocation                               +$3,000k    |
| Room upkeep                                -$270k    |
| Salaries (7 people)                        -$205k    |
| Balance                       $2,390k ->  $4,915k    |
|------------------------------------------------------|
| COMMITTEE CONFIDENCE                  50 -> 65       |
|   New world locked: SILL                     +5      |
|   Research finished (4)                     +12      |
|   Reports filed (1 analyst)                  +1      |
|   Within budget                              +2      |
|   Capped at +15 a month                      -5      |
| Next allocation                          $3,450k     |
|------------------------------------------------------|
| 4 new candidates.  [Personnel]           [Close]     |
+------------------------------------------------------+
```

The **Personnel** button opens the Personnel tab on the candidate list. In a quarter month a
review line is added under the Confidence block. There is no Settings toggle.

---

## 6. UI

> **Revised 2026-12-28:** the Personnel folder is described in
> [interface-reference.md](interface-reference.md) section 10: filter keys, one line per person, and
> "Send to <room>" in place of Assign….

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 4; nothing here is monthly any more.

**A Personnel tab (F5), available from the start (PO proposal).** It follows the owner's
ruling that research is a place of its own: staff are a list of people with a side panel,
which reads better full-width than squeezed beside the plan. Unlike Research, it is shown
from the start, since staff exist on day 1. **Command, planned for F5, moves to F6** when it
arrives (M3); the bible's tab list needs that one change.

```
+------------------------------------------------------------+----------------+
| PERSONNEL   Staff 5   Beds 5/6   Salaries $145k/month      | SELECTED       |
| [Roster]  [Candidates (4)]                                 | Dr A. Ferreira |
|------------------------------------------------------------| Scientist      |
| > Dr Ana Ferreira    Scientist  ***    $30k  Research Lab  | Skill 3  $30k  |
|   Dr Tom Okafor      Scientist  ***    $30k  Research Lab  | Research Lab   |
|   Sgt Lena Brandt    Engineer   ***    $30k  Unassigned    |  (Level 1)     |
|   Cpl Raul Mendes    Engineer   **     $25k  Unassigned    |                |
|   Mira Kovacs        Analyst    ***    $30k  Control Room  | [Assign...]    |
|                                                            | [Unassign]     |
|                                                            | [Dismiss(hold)]|
+------------------------------------------------------------+----------------+
```

Rows are 48 px, as in Research; at 1280 × 720, ten rows fit before the list scrolls. Skill
shows as 1–5 stars with the number in the tooltip. The Candidates sub-tab has the same layout,
with pipeline, fee and arrival time, and **Hire** in the SELECTED panel.

**Assigning.**

- **Mouse:** in Personnel, select a person, press **Assign…**: a list of rooms with a free
  slot of their role, each with its effect ("Research Lab, L1: 2/4, speed 100% → 150%").
  Click one. **From the Base tab** too: a staffable room's SELECTED panel lists its slots;
  an empty slot's **+** opens the matching unassigned people.
- **Gamepad:** shoulder buttons reach the tab; D-pad moves rows; A opens Assign… on the
  focused person; D-pad and A pick the room; B backs out. Y toggles Roster and Candidates.
- Assigning to a full room is not offered; moving someone is just assigning them elsewhere.
- **Arrival hint:** a newly arrived Unassigned person puts a dot on the Personnel tab until
  assigned.

**On the plan:** each staffable room shows small pips for its slots (filled or empty), so
an unstaffed lab or Workshop is visible at a glance.

---

## 7. Numbers

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 6 for the daily rework of these examples.

**Starting staff: five (PO proposal).**

| Person | Role | Skill | Salary | Room |
| --- | --- | --- | --- | --- |
| Dr Ana Ferreira | Scientist | 3 | $30k | Unassigned (no lab yet) |
| Dr Tom Okafor | Scientist | 3 | $30k | Unassigned (no lab yet) |
| Sgt Lena Brandt | Engineer | 3 | $30k | Unassigned (no Workshop yet) |
| Cpl Raul Mendes | Engineer | 2 | $25k | Unassigned (no Workshop yet) |
| Mira Kovacs | Analyst | 3 | $30k | Control Room |

The scientists wait for the Research Lab and the engineers for the Workshop (R7); each pair is
**assigned automatically** when the first such room finishes (Log: "Research Lab staffed: 2
scientists."); after that, assignment is
manual.

> **Revised 2026-12-17:** nobody is ever assigned automatically; every room, the first
> included, is staffed by hand (see `docs/decision-log.md`).

With these five, every M2.5 number holds: the lab runs at 100%, the opening lock times are unchanged.

- **Salaries at start:** $145k a month. **Beds:** 5 of 6.
- **Starting Confidence:** 50. **Starting funds:** $6,000k (unchanged).
- **Upkeep at start:** $190k rooms + $145k salaries = **$335k**.

**A 30-day example (1 January to the 1 February month-end).** Two players, same start.

| | A: research rush | B: power |
| --- | --- | --- |
| Capacitor Bank, Research Lab | 1,400 | 1,400 |
| Research | R1, R4, R6, R7: 2,000 | R4, R6: 1,100 |
| Second Power Plant | – | 2,000 |
| Second Capacitor Bank | – | 600 |
| Quarters | 150 | – |
| Hires (first list) | Moreau, Arai: 60 | none |
| **Spent** | **3,610** | **5,100** |
| Balance before month-end | 2,390 | 900 |
| Upkeep (rooms) | 270 | 420 |
| Salaries | 205 (7 people) | 145 (5 people) |
| Balance after month-end | 4,915 | 3,335 |
| Confidence | +5 SILL, +12 research, +1, +2 = +20, capped +15 → **65** | +5 SILL, +6 research, +1, +2 = +14 → **64** |
| Next allocation | 3,450 | 3,420 |
| Power | 30 MW: Gate 5, Lab 5, one bank at 20 MW (R6 done, second bank not built) | 60 MW: Gate 5, Lab 5, banks at 30 + 20 MW |

A's four scientists put R1, R4, R6 and R7 through in about 9 days (200% once the hires arrive),
but the base still has one plant and 20 MW of charging. B fills two banks at 50 MW, more
than double A's rate, but it hired no one, ran two projects at the starting speed, and ends the month with
$1,580k less and a slightly smaller allocation. Its two engineers stay idle until it researches
R7 and builds a Workshop.

**Standing still.** An idle month with the starting crew scores −4 idle, +2 within budget
and +1 reports = **−1**, about −$30k of allocation a month. PO proposal: keep it mild. The
real pressure is the + causes the player did not earn: a month with a lock and two projects
is worth +11, about $330k more a month. That is the M2 done-when: power and money balanced
with real trade-offs over a 30-day run.

**Room upkeep check** for A: Control 40 + Plant 150 + Bank 10 + Lab 60 + Quarters 10 = 270.
For B: no Quarters, + second Plant 150 + second Bank 10 = 420 (R5 brings each plant to 100).

---

## 8. Saves and owner decisions

> **Revised by M2.7:** see `docs/content/m27-daily-rhythm.md` section 7: saves move to v14.

**Saves: clean break, v13.** The save gains the roster (people, assignments, arrival times),
the candidate list and its random seed, Confidence, and months in the red.
A v12 base has staffable rooms with no one in them, which would load at floor rates and
surprise the player. As in M2 and M2.5, testers can start a new game in a minute; older saves get
the existing "earlier build" message.

**Approved PO proposals:** three roles now (medic and soldier wait); salary 15 + 5 ×
skill; four candidates a month; one-month hiring fee; floor rates for every staffable room;
plants need no staff;
Quarters back in the palette from the start; Infirmary locked; research one project at a time with pooled scientists;
supply drops take from charging first; Workshop 10% empty, 25%
with a standard crew; five starting staff; Confidence 50 with the formula above; quarterly
grant at 70+; Personnel on F5, Command to F6; save v13.

**Owner decisions (2026-11-02).** The owner approved this design and answered:

1. **Empty plant.** "You can decide on the easier": the PO ruled that a plant always gives its
   full 30 MW, staffed or not. Plants have no staff slots in M2.6; engineers affect only
   building and digging speed, through the Workshop.
2. **Bankruptcy and Confidence 0** only warn (Log line and message). Ending the game comes
   later (M3 or after).
3. **Month-end report** does not pause: a Log entry and a non-blocking message the player can
   open. No Settings toggle.
