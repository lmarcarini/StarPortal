# M2.5 Lean start: one level, quick building, minimal research

Design for the M2.5 cards. It revises `docs/content/m2-base.md` after the owner's M2 playtest
(2026-11-01): the start had too much, building took too long even at 10×, rooms did not say
what they do (the Archive above all), and energy was too fine-grained. Two changes are already
decided on their own cards: the reserved capacitor alcove goes (#158) and building is one
click, with no hold (#156).

Where this document and `m2-base.md` disagree, this one wins. Everything not mentioned here
(the FTL-style power rules, the energy layer, placement rules, cancelling and demolishing, the
look of the plan) stays as in `m2-base.md`. Choices beyond the owner's feedback are PO
proposals; all numbers are starting values for playtesting.

Units as in M2: money in $k, one tick is one in-game minute, power in MW, energy in MWh.
Real time: **1 game hour = 60 s at 1× and 6 s at 10×**; 1 game day = 24 min at 1×, 2.4 min
at 10×.

---

## 1. Starting base

A new game has **one level, Level 1**, holding the Ring. It is **20 × 13
cells** (36 × 20 until 2026-12-27): small on purpose, so that the player soon wants to dig.

| Pre-built on Level 1 | Cells | Draw | Upkeep ($k/month) |
| --- | --- | --- | --- |
| Gate Room (the Ring) | 8 × 8 | 5 MW | 0 |
| Control Room | 5 × 3 | 0 MW | 40 |
| Power Plant (diesel, on) | 5 × 4 | +30 MW | 150 |
| Quarters (since M14-01) | 3 × 2 | 0 MW | see its card |
| Corridor spine, one row across the level | 20 × 1 | 0 | 0 |

Nothing else is pre-built: no Archive, no lift (there is only one level to
serve). Free space: 260 − 64 − 15 − 20 − 6 − 20 = **135 cells**. Along the corridor that holds
the first Act 1 rooms (Workshop, Research Lab, Capacitor Bank, Personnel Office, one more
Quarters) and then no second Power Plant: the player digs, or plans a side corridor to the back
of the level, which holds a little more. No site is reserved.

- **Starting funds: $6,000k** (was $12,000k). **Monthly allocation: $3,000k** (unchanged).
  **Starting upkeep: $190k a month.**
- **Starting power:** 5 MW used of 30 MW; 25 MW spare.
- **Buildable from the start:** Capacitor Bank, Research Lab, Corridor. Everything else is
  unlocked by research (section 3).

**The opening** stays "build a bank, charge it, dial SILL":

1. The game opens in the Gate Room. The gauge reads "No capacitors installed" and offers
   **Build capacitor bank**, which switches to the Base tab with the bank picked in the
   palette and its ghost following the cursor near the Gate Room.
2. One click on any valid site builds it: **$600k, 1 hour** (60 s at 1×, 6 s at 10×).
3. When it is built the spare **25 MW** charges it by default: SILL's 366.6 MWh takes
   366.6 / 25 = **14.7 hours** (full, 400 MWh, in 16 hours).

**A finished room switches on, taking power from charging first** (rule in section 3). The
clock starts at 00:00 on 1 January. Lock timings for SILL (366.6 MWh):

- **Bank only:** bank done at 01:00, charging at 25 MW; lock ready about **15.7 h** in
  (15:40 on day 1). M2 took about 20.1 h.
- **Bank, then lab** (lab started when the bank is done): 200 MWh stored by 09:00, when the lab
  finishes and charging drops to 20 MW ("Research Lab on: charging lowered to 20 MW"); lock
  ready about **17.3 h** in, still day 1.
- **Lab first, then bank:** lab done at 08:00, bank at 09:00, charging at 20 MW from the start;
  lock ready about **27.3 h** in, on **day 2** (03:20). The player who builds the lab first
  pays most of a day; the Gate Room button keeps pointing at the bank.

After the bank, $5,400k pays for the lab ($800k) and all seven projects ($3,400k), with
$1,200k left before the first month-end.

---

## 2. Levels

Only Level 1 exists at the start. Digging needs research: **Excavation survey** unlocks
Level 2, **Deep excavation** unlocks Levels 3 and 4 (section 3). Every
level of a new game is 20 × 13 (owner, 2026-12-27: the base was too big to need a dig; an
older save keeps the 36 × 20 it began with). The digs cost less too, in step with the area.

| New level | Unlocked by | Cost ($k) | Time | 1× | 10× |
| --- | --- | --- | --- | --- | --- |
| Level 2 | Excavation survey | 600 | 3 days | 72 min | 7.2 min |
| Level 3 | Deep excavation | 1,000 | 4 days | 96 min | 9.6 min |
| Level 4 | Deep excavation | 1,400 | 5 days | 120 min | 12 min |

M2.5 stops at Level 4. As in M2: one dig at a time, it takes no construction slot, it costs
only money and time, and cancelling refunds 50%. New levels go **below** the deepest one, so
the Ring now sits on the top level, not the deepest; the bible line "the Ring sits on the
deepest original level" stays true, since Level 1 is the only original level.

**Reaching a new level.** A dug level arrives empty, with no lift. The player joins it with
Stairs (unlocked with Level 2) or a Lift (its own project). Placement rule 3 is relaxed for
these: stairs or a lift placed from a level above need to touch a corridor on that upper
level only; on the empty level below they become the anchor that corridors join.

**A lift and a new dig.** A lift built before a dig extends into the new level when the dig
finishes, as one **lift segment: $100k, 1 hour**, charged and started automatically when the
dig ends. It uses no building slot and shows on the plan as a normal construction site with
its own Cancel (hold). It is refused with a message if funds are short; the player can then
build it from the palette. A lift built after the dig takes its 2 × 2 cells on every existing level, at the
full lift price.

---

## 3. Research, minimal

Building a **Research Lab** enables research. Like every room, it switches on when it
finishes when its draw fits (rule below). With no lab, or with the lab switched off, the
Research view shows the projects but **Start** is greyed: "Needs a Research Lab that is on."

**Rule: a finished room switches on when it fits (owner, 2026-12-12).** When a room finishes
building and its draw fits the spare supply, it switches on. Otherwise it finishes **off**, with
the existing refusal reason ("Needs 5 MW; 0 MW spare."), and nothing else changes: a Capacitor
Bank is on or off at a fixed 25 MW, so taking power from it would stop charging whole. The
player switches something off to run it. *(Superseded: the earlier PO ruling lowered charging
by just enough.)* "Switch off the newest switchable rooms first" applies only to losing a plant
and to demolition, and banks go off before any room there.

**Projects.** One at a time. Each has a money cost, paid in full when started, and a time in
days. There are no staff, so speed is fixed: a project takes exactly its listed time while
the clock runs and a lab is on. If the lab is switched off or demolished, the project pauses
and keeps its progress. Cancelling refunds 50%. A second lab gives nothing in M2.5 (the
palette says "One lab is enough until staff arrive.").

**Later, with staff:** each lab gets scientist slots, and the listed time becomes the time
for a lab with a standard crew. More, or more skilled, scientists shorten it; an empty lab
works at a slow floor rate. Several labs then run several projects at once, one per lab.

**Research unlocks the right to dig; the dig itself is built on the Base tab.** A project such
as Excavation survey changes no level by itself. When it finishes, the Log says "Level 2 can
now be dug from the Base tab.", and on the Base tab's **Build** sub-tab the next level is there
to dig at once: a ghost level tab ("L2 +") and a "Dig Level 2" palette entry with its cost and
time, held to dig like any construction. Before the research both are greyed, saying "Unlock:
Excavation survey". Starting the dig turns the ghost tab into the level's tab with its
progress ("L2 45%"); when the dig ends the tab shows the empty level. Construction upgrades
(efficiency, more plants or banks, unlocking a room) stay on the Research tab.

**The M2.5 list** (7 projects):

| # | Project | Needs | Cost ($k) | Days | Unlocks |
| --- | --- | --- | --- | --- | --- |
| R1 | Excavation survey | – | 400 | 2 | Dig Level 2; Stairs |
| R2 | Lift shaft | R1 | 300 | 2 | Lift |
| R3 | Deep excavation | R2 | 800 | 4 | Dig Levels 3 and 4 |
| R4 | Second plant | – | 500 | 3 | Build more diesel Power Plants (+30 MW each) |
| R5 | Fuel contracts | R4 | 300 | 2 | Diesel plant upkeep $150k → $100k a month |
| R6 | Bank array | – | 600 | 3 | Up to 3 Capacitor Banks (was 1) |
| R7 | Field engineering | – | 500 | 3 | Workshop (sites build faster, section 4) |

All seven cost $3,400k and take 19 days back to back: about a month of play, roughly 46 min
of real time at 10×. Days at 10×: 2 days = 4.8 min, 3 days = 7.2 min, 4 days = 9.6 min.

**Not in the list, and why.** Quarters and the Infirmary have no effect without staff; they
**stay locked until staff arrive** (M3) and are not research unlocks yet. The Archive room is
cut (section 4). The workshop's prototype role waits for M4.

**Slots for later** (shown as locked rows at the bottom of the list, so the tree visibly has
room; their names are hidden as "Unknown", with the reason in the Comes from column as the
row's label: "Requires an alien find" or "Requires staff"):

| Later unlock | Comes from |
| --- | --- |
| Capacitor lattice (much larger banks; the ninth-seal charge) | Requires an alien find (M4) |
| Anterite cell plant | Requires an alien find (M4) |
| Containment and Quarantine | Requires an alien find (M4) |
| Archive room (artefact store) | Requires an alien find (M4) |
| Xenobiology and Linguistics labs | Requires an alien find (M4) |
| Fission plant | Requires staff (research once staff exist, M3 or M4) |
| Quarters, Infirmary | Requires staff (M3) |

**Where it lives.** A **Research tab** (F4), after Gate Room F1, Archive F2 and Base F3.
The tab is hidden until a Research Lab has finished building; F4 does nothing before then.
Once a lab has finished, the tab stays for the rest of the game, even if the lab is switched
off or demolished (Start is then greyed: "Needs a Research Lab that is on."). The tree and
the SELECTED panel fill the whole view area. *(Changed by the owner on 2026-11-02: it was a
view swapped into the Base tab with R, L3 or a power-strip button.)*

**Tech tree** *(card #181, from the owner's M2.5 playtest)*. The list above became a tech
tree with category sub-tabs: **Construction** (R1, R2, R3, R7), **Energy** (R4, R5, R6),
**Gate** (empty for now: "Nothing to research yet"), **Alien** (the five alien-find slots)
and **Staff** (the staff slots). The categories are data (`ResearchCategoryDef` under
`data/research/categories/`); each project names one, and the validator checks it. The
bible's Gate, Defence and Life branches can map onto new categories later without code. A
sub-tab with a project to start shows a small dot ("Energy •").

```
+-------------------------------------------------------------+---------------+
| RESEARCH   Current: Excavation survey   1 d 6 h left  [=== ]| SELECTED      |
|-------------------------------------------------------------| Lift shaft    |
| [Construction •] Energy •  Gate  Alien  Staff               | $300k  2 days |
|                                                             | Build Lifts.  |
|  +-----------------+   +-----------------+   +------------+ |               |
|  |Excavation survey|---|Lift shaft       |---|Deep excav. | | [Start] greyed|
|  |$400k · 2 d      |   |$300k · 2 d      |   |$800k · 4 d | | Needs         |
|  |1 d 6 h left [==]|   |needs Excavation |   |needs Lift  | | research: ... |
|  +-----------------+   +-----------------+   +------------+ |               |
|  +-----------------+                                        |               |
|  |Field engineering|                                        |               |
|  |$500k · 3 d Start|                                        |               |
|  +-----------------+                                        |               |
+-------------------------------------------------------------+---------------+
```

Layout rule: the column is the prerequisite depth within the category (0 for a project that
needs nothing in it), the row is the order within the column, by list order. A line joins
each need to the project that needs it. A need in another category does not move the node;
it shows as a short labelled stub ("from Second plant"). Node states: available (Start),
active (progress bar and time left), done (ticked), needs (dimmed, naming the missing
project) and locked ("Unknown" with its reason). The tree scrolls if it grows. The SELECTED
panel shows the project's line and **Start** (or **Cancel**, refund shown). Starting while
another project runs is refused: "One project at a time." A finished project pauses the game
like a finished building and writes a Log line: "Research done: Bank array. Up to 3
Capacitor Banks."

**Input.** The mouse clicks a node. On a gamepad the tab is reached like the others; the
D-pad moves along the tree (left and right by column, to the nearest row; up and down within
a column), the shoulder buttons switch sub-tabs (past the first or last sub-tab they switch
the main tabs, so the player can always leave), and A starts or cancels the focused project.
On the keyboard, Q and E still switch the main tabs; the sub-tabs are clicked or reached by
moving focus up to them.

---

## 4. Room roles

Rooms offered in M2.5, with the lines for the palette and the SELECTED panel. "Now" replaces
the current `ROOM_*_DESC`; "Later" is shown under it in grey, as "Later: …".

| Room | Now (en) | Later (en) |
| --- | --- | --- |
| Gate Room | The Ring and its dial console. Always on. | Gains the Shutter, telemetry and new seals. |
| Control Room | Runs the Gate Room. Always on. | Commands defence; losing it ends the game. |
| Power Plant | Gives 30 MW while on. Upkeep is fuel. | Upgrades to fission and beyond. |
| Capacitor Bank | Stores 400 MWh for the Ring, charged from spare power. | Larger banks from alien designs. |
| Research Lab | Runs one research project at a time. | Scientists make research faster. |
| Workshop | While on, building sites and digs finish 25% faster. | Builds prototypes and equipment. |
| Stairs | Joins one level to the next. | Squads move between levels. |
| Lift | Joins every level through the same 2 × 2 cells. | Moves squads faster than stairs. |
| Corridor | Connects rooms. One cell. | Blast doors make chokepoints. |

| Room | Agora (pt_BR) | Depois (pt_BR) |
| --- | --- | --- |
| Gate Room | O Anel e seu console de discagem. Sempre ligada. | Ganha o Obturador, telemetria e novos selos. |
| Control Room | Opera a Sala do Portal. Sempre ligada. | Comanda a defesa; perdê-la encerra o jogo. |
| Power Plant | Gera 30 MW enquanto ligada. A manutenção é combustível. | Evolui para fissão e além. |
| Capacitor Bank | Armazena 400 MWh para o Anel, carregado com a energia livre. | Bancos maiores a partir de projetos alienígenas. |
| Research Lab | Conduz um projeto de pesquisa por vez. | Cientistas aceleram a pesquisa. |
| Workshop | Ligada, as obras e escavações terminam 25% mais rápido. | Constrói protótipos e equipamentos. |
| Stairs | Liga um nível ao seguinte. | Esquadrões circulam entre os níveis. |
| Lift | Liga todos os níveis pelas mesmas células 2 × 2. | Leva esquadrões mais rápido que a escada. |
| Corridor | Liga as salas. Uma célula. | Portas blindadas criam pontos de estrangulamento. |

**Workshop (PO proposal).** Its one effect: while it is on, every construction site and dig
progresses 25% faster (a 4-hour site takes 3.2 hours). It costs 5 MW, so the player trades
charge rate for build speed: a small, real decision. A second workshop adds nothing.

**Research Lab** replaces the Physics Lab (4 × 3, $800k, 5 MW, $60k a month). It splits into
physics, xenobiology and linguistics labs once staff and alien finds arrive. Name strings:
`ROOM_RESEARCH_LAB_NAME`, en **Research Lab**, pt_BR **Laboratório de Pesquisa**.

**Archive: cut from M2.5 (PO proposal; open question 1).** The Archive tab (F2) works without it, and
the only role found for it, "+10% research next to the lab", is a 3 × 3 room for a bonus the
player can't feel with one fixed-speed project. It returns in M4 as the artefact store. The
"Lab next to the Archive" adjacency bonus goes with it.

**Locked until staff:** Quarters and Infirmary are removed from the palette.

---

## 5. Build and dig times

| Room | Cells | Cost ($k) | Build time | 1× | 10× | Draw | Upkeep |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Capacitor Bank | 3 × 2 | 600 | 1 h | 60 s | 6 s | charge 0–30 | 10 |
| Corridor | 1 × 1 | 5 per cell | 10 min per cell | 10 s per cell | 1 s per cell | 0 | 0 |
| Stairs | 2 × 1, two levels | 100 | 2 h | 2 min | 12 s | 0 | 0 |
| Lift | 2 × 2, every level | 400 | 4 h | 4 min | 24 s | 0 | 10 |
| Workshop | 5 × 4 | 700 | 6 h | 6 min | 36 s | 5 | 50 |
| Research Lab | 4 × 3 | 800 | 8 h | 8 min | 48 s | 5 | 60 |
| Power Plant | 5 × 4 | 2,000 | 1 day | 24 min | 2.4 min | +30 | 150 (100 after R5) |
| Dig Level 2 / 3 / 4 | 20 × 13 | 600 / 1,000 / 1,400 | 3 / 4 / 5 days | 72 / 96 / 120 min | 7.2 / 9.6 / 12 min | 0 | 0 |

In M2 a plant took 10 days and a dig 20: the new times are 6 to 24 times shorter (bank and corridor 6×, digs about 7×, plant 10×, lab 15×, workshop 20×, lift and stairs 24×). Demolishing
still takes a quarter of the build time. Up to three sites at once, as before. The Workshop
bonus (section 4) shortens all of these by a fifth.

---

## 6. Energy granularity

The early base read as 2, 1, 1, 4 and 26 MW: too many small numbers.

- **Option A, 5 MW blocks (recommended).** Keep MW, but every draw, output and charge rate is
  a multiple of 5. The plant is 30 MW, shown as 6 segments, not 30. Gate Room 5, Control Room
  0 (folded into the Gate Room), Research Lab 5, Workshop 5, others 0. The bank's charge rate
  steps 0, 5, 10 … 30 with − and +. The starting base reads in whole blocks: 1 used, 5 spare.
- **Option B, abstract power units.** Drop MW from the base: plant 6 units, rooms 1 unit.
  Simpler still, but charging must then convert units to MWh per hour, which hides the link
  between the plant and the capacitors that the Gate Room shows in MWh.

**Fallback if the owner defers the blocks:** keep M2's draws (Gate 2, Control 1, Research
Lab 4, Workshop 5) and the 1 MW charge-rate steps. Spare at start is then 27 MW: bank only,
lock about 14.6 h in; bank then lab (23 MW from 09:00), about 15.5 h; lab first, about
24.9 h (day 2). Every other number in this document stands.

**Recommendation: apply Option A now.** It is only data changes (draws and the meter's
segment size), the catalogue is being re-timed anyway, and every number in this document
already uses it. Finer tuning waits for playtest, as the owner said. Note on the open
wormhole: its 20 MWh/h drain is below the 25 MW default charge, so a wormhole held open from
the start never runs dry; at 20 MW (lab on) it holds level.

---

## 7. Saves

**Clean break, v12.** The starting base, the room catalogue and its ids (Physics Lab becomes
Research Lab, Archive, Quarters and Infirmary leave the palette), the alcove's removal and the
new research state all change what a save holds. Migrating v11 saves would mean rewriting
bases that no longer fit the rules, for testers who can start a new game in a minute. Any
older save is rejected with the existing message: "This save is from an earlier build and
can't be loaded in this one. Start a new game."

The save adds the research state: the active project id and its minutes done, and the set of
finished project ids.

---

## 8. Owner decisions (2026-11-01)

The owner approved this design and answered the open questions:

1. **Archive.** Cut from M2.5; it returns in M4 as the artefact store.
2. **Energy blocks.** Apply the 5 MW blocks now.
3. **Workshop.** "Sites and digs finish 25% faster while on" is its role for now.
4. **Lock estimator.** Waits for M4's Gate branch.

**Also decided (PO proposals, approved with the design):** one level at start with Gate Room,
Control Room and one diesel plant; $6,000k start; seven projects; the Research Lab replaces the
Physics Lab; Quarters and Infirmary locked until staff; the Ring stays on Level 1 and digs go
downward; save v12.
