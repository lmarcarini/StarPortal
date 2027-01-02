# Decision log

Every design or technical decision the owner settles is recorded here, newest last.
Change the bible first, then add an entry.

Each entry has four fields:

- **Date:** when the decision was made (YYYY-MM-DD).
- **Decision:** what was decided, in one or two sentences.
- **Reason:** why, including any alternatives that were rejected.
- **Bible section:** the section that records it, as a link into `docs/bible/`.

## 2026-10-21 — Title: Far Side Protocol

- **Date:** 2026-10-21
- **Decision:** The game is titled FAR SIDE PROTOCOL. It replaces the earlier working titles
  ANNULUS and TENTH SEAL.
- **Reason:** ANNULUS was dropped because another game already uses it; TENTH SEAL was dropped
  as too mythical. A full trademark and Steam search is still due before any public page.
- **Bible section:** [overview.md#locked-decisions](bible/overview.md#locked-decisions)

## 2026-10-21 — Godot `.uid` files are committed

- **Date:** 2026-10-21
- **Decision:** The `.uid` files Godot generates beside scripts and other resources are committed
  to the repository, never ignored.
- **Reason:** Godot 4.4 and later reference scripts and resources by UID. Leaving the `.uid`
  files out makes each machine generate its own, which breaks references on every other machine
  and in CI.
- **Bible section:** [technical-architecture.md#project-layout-and-conventions](bible/technical-architecture.md#project-layout-and-conventions)

## 2026-10-21 — Missing settings file is silent; a corrupt one warns

- **Date:** 2026-10-21
- **Decision:** On first run, a missing settings file is silent: the `Settings` service logs
  no warning. A settings file that exists but is corrupt still logs a warning.
- **Reason:** Fresh installs and CI boots must be warning-free, so real problems stand out. A
  missing file is the normal first-run case; a corrupt one is a real fault worth reporting.
- **Bible section:** [technical-architecture.md#errors-and-guard-clauses](bible/technical-architecture.md#errors-and-guard-clauses)

## 2026-10-21 — Every state class validates its saved data

- **Date:** 2026-10-21
- **Decision:** Every runtime state class has a static `validate_dict()` that returns a list of
  errors, and save data is validated with it before `from_dict()` runs.
- **Reason:** Data from outside is validated where it enters, so inner code can trust it. A
  hand-edited or corrupt save then fails cleanly with an error instead of loading wrong values.
- **Bible section:** [technical-architecture.md#data-model](bible/technical-architecture.md#data-model)

## 2026-10-21 — Gamepad A/B bound to accept and cancel by `InputService`

- **Date:** 2026-10-21
- **Decision:** The gamepad A and B buttons are bound to `ui_accept` and `ui_cancel` by
  `InputService` in code, not in `project.godot`.
- **Reason:** Godot's built-in `ui_accept` has no gamepad binding, so menus could not be
  confirmed with a pad. The bindings stay in code, with `InputService`'s other default
  bindings, rather than in `project.godot`.
- **Bible section:** [technical-architecture.md#input-accessibility-and-localisation](bible/technical-architecture.md#input-accessibility-and-localisation)

## 2026-10-21 — CI must be green before review

- **Date:** 2026-10-21
- **Decision:** A pull request is reviewed only once CI is green on its head commit.
- **Reason:** Once CI existed, a pull request that had already been approved failed lint.
  Machines check first, so reviewers spend their time on what machines cannot check.
- **Bible section:** [roadmap.md#rules](bible/roadmap.md#rules)

## 2026-10-21 — Time controls become an explicit state machine

- **Date:** 2026-10-21
- **Decision:** The time controls become an explicit state machine with the states Running,
  Paused and Held, built in milestone M0.5 Hardening.
- **Reason:** Future system holds (cutscenes, forced decisions) must never undo the player's own
  pause, which a set of booleans cannot guarantee. The bible's code standards already require
  an explicit state machine for anything with modes, the time controls included.
- **Bible section:** [technical-architecture.md#state-machines](bible/technical-architecture.md#state-machines)

## 2026-10-22 — Translation tables are one CSV per area

- **Date:** 2026-10-22
- **Decision:** Translation tables are one CSV per area, not one shared file. Each file starts with a real title key.
- **Reason:** Parallel cards edited one CSV and collided, so each area gets its own table. Godot does not
  import a header-only CSV and boot prints errors, so each table starts with one real title
  key.
- **Bible section:** [technical-architecture.md#input-accessibility-and-localisation](bible/technical-architecture.md#input-accessibility-and-localisation)

## 2026-10-22 — Domain events go through a state outbox

- **Date:** 2026-10-22
- **Decision:** Systems put domain events in an outbox kept in the state, and the tick emits them last, one at a time and never nested. Some event names are reserved for the engine.
- **Reason:** Systems and commands cannot touch Nodes, so they need a way to report events. Emitting last
  in the tick matches the bible's fixed tick order. No nesting and reserved names came from
  review: nested emission reordered events, and systems could have faked clock or save
  signals.
- **Bible section:** [technical-architecture.md#simulation-clock-and-commands](bible/technical-architecture.md#simulation-clock-and-commands)

## 2026-10-22 — Floats in saves are exact hex strings

- **Date:** 2026-10-22
- **Decision:** Floats in save files are stored as exact IEEE-754 hex strings instead of JSON numbers.
- **Reason:** Review found that Godot 4.7.2's JSON parser drops digits (1/300 did not round-trip, and -0.0
  lost its sign). Exact hex bits make saves reload bit for bit, so a reloaded game does not
  drift.
- **Bible section:** [technical-architecture.md#save-system](bible/technical-architecture.md#save-system)

## 2026-10-22 — The galaxy is derived, not saved

- **Date:** 2026-10-22
- **Decision:** The galaxy is derived from a seed and a generator version, and is not written into saves.
- **Reason:** Regenerating from the seed keeps saves small and avoids saving the positions of 300 worlds.
  A generator version guards against changes to the generator.
- **Bible section:** [technical-architecture.md#save-system](bible/technical-architecture.md#save-system)

## 2026-10-22 — Gamepad shoulders switch views; triggers change speed

- **Date:** 2026-10-22
- **Decision:** On the gamepad, the shoulder buttons switch views and the triggers change the time speed.
- **Reason:** The shoulders were already bound to time speed, and tabs on the shoulders is the common
  convention, so the shoulders switch views. The triggers then needed edge detection, so each
  pull makes one step.
- **Bible section:** [technical-architecture.md#input-accessibility-and-localisation](bible/technical-architecture.md#input-accessibility-and-localisation)

## 2026-10-22 — Lock energy uses the distance to seal 1's anchor

- **Date:** 2026-10-22
- **Decision:** Lock energy is computed from the distance to the anchor of seal 1.
- **Reason:** The player must know the charge before dialing a guess, and seal 1's anchor exists for any
  address.
- **Bible section:** [gate-and-address-spec.md#dialing-outcomes-and-energy](bible/gate-and-address-spec.md#dialing-outcomes-and-energy)

## 2026-10-22 — M1 starting reach is a single anchor region

- **Date:** 2026-10-22
- **Decision:** The M1 start is a single anchor region, paid for by the 400 MWh starting bank. This is kept for now and revisited when M2 adds capacitor banks.
- **Reason:** The opening scenario found that only anchor 35 is within 400 MWh of CAIRN. The owner kept
  the bible's 400 MWh; M2's banks widen the reach.
- **Bible section:** [gate-and-address-spec.md#dialing-outcomes-and-energy](bible/gate-and-address-spec.md#dialing-outcomes-and-energy)

## 2026-10-23 — Addresses come from hand-made puzzles

- **Date:** 2026-10-23
- **Decision:** After the M1 playtest, every story address comes from a hand-made puzzle. The constraint tools, candidate counter, clue generator and false clues are removed. Procedural worlds are found through addresses on far Ring consoles.
- **Reason:** The owner playtested M1 and wanted less deduction and more discovery, with a unique hand-
  made source for each address, citing Inscryption and Blue Prince. He disliked false clues
  and the constraint helpers.
- **Bible section:** [gate-and-address-spec.md#where-addresses-come-from](bible/gate-and-address-spec.md#where-addresses-come-from)

## 2026-10-23 — The origin glyph is hidden

- **Date:** 2026-10-23
- **Decision:** The origin glyph is hidden from the player: the console fills seal 8 with CAIRN's mark and it cannot be changed.
- **Reason:** The owner did not understand the origin glyph's purpose in the playtest.
- **Bible section:** [gate-and-address-spec.md#glyphs-and-the-hidden-address-math](bible/gate-and-address-spec.md#glyphs-and-the-hidden-address-math)

## 2026-10-23 — The Workbench becomes the dial console

- **Date:** 2026-10-23
- **Decision:** The Workbench becomes the dial console, and the Address Book replaces the dial queue.
- **Reason:** The owner found dragging glyphs the best input and the dropdown entry painful, and wanted
  the Workbench to become the dial itself.
- **Bible section:** [gate-and-address-spec.md#the-dial-console](bible/gate-and-address-spec.md#the-dial-console)

## 2026-10-23 — Dialing is skippable; an open wormhole has its own screen

- **Date:** 2026-10-23
- **Decision:** Dialing is a skippable sequence under a time hold, an open wormhole has its own screen, and the Ring holds one wormhole at a time.
- **Reason:** In the playtest it was not clear what happened after a lock, or whether a drone could be
  sent. The owner asked for a skippable sequence and easier interaction with an open wormhole.
- **Bible section:** [gate-and-address-spec.md#the-dialing-sequence-and-an-open-wormhole](bible/gate-and-address-spec.md#the-dialing-sequence-and-an-open-wormhole)

## 2026-10-23 — Design cards for progression, lore and puzzle writing

- **Date:** 2026-10-23
- **Decision:** Progression, lore and puzzle writing get their own `design` cards. The owner approves their output before content cards build on it.
- **Reason:** The owner expects progression, lore and puzzles to need their own cards, apart from code.
- **Bible section:** [roadmap.md#working-process](bible/roadmap.md#working-process)

## 2026-10-24 — Galaxy generator version stays 1 until the first public build

- **Date:** 2026-10-24
- **Decision:** `WorldGenerator.GENERATOR_VERSION` stays 1 until the first public build; pre-release saves are not guaranteed galaxy-stable across content changes.
- **Reason:** Content changes (new authored worlds, anchor edits) change the galaxy a seed gives. Bumping the version for every one before release would only lock testers out of saves nobody has promised to keep; testers start a new game on each build instead.
- **Bible section:** [technical-architecture.md#save-system](bible/technical-architecture.md#save-system)

## 2026-10-26 — M1.6: the Gate Room is a hybrid view

- **Date:** 2026-10-26
- **Decision:** The Gate Room shows the Ring large, as if through the control-room glass, with the dial console below it and panels beside it; an open wormhole's actions come from clicking the portal, never from a modal.
- **Reason:** Playtests of M1.5 found the Gate Room read as a form, not a control room. The Ring is the game's centrepiece and must stay in sight while the player acts on it.
- **Bible section:** [overview.md#locked-decisions](bible/overview.md#locked-decisions) (Presentation), [gate-and-address-spec.md#the-dialing-sequence-and-an-open-wormhole](bible/gate-and-address-spec.md#the-dialing-sequence-and-an-open-wormhole)

## 2026-10-26 — M1.6: a lock drops the clock to 1×

- **Date:** 2026-10-26
- **Decision:** When a dial resolves into a lock or hostile lock, a clock faster than 1× drops to 1×. 0.5×, pause and holds are left alone, and the player may speed up again.
- **Reason:** At 10× an open wormhole could burn out before the player noticed it. Dropping to 1× gives every lock the player's attention without pausing the game.
- **Bible section:** [game-design.md#time-real-time-with-pause](bible/game-design.md#time-real-time-with-pause)

## 2026-10-26 — M1.6: the pole camera is a player action

- **Date:** 2026-10-26
- **Decision:** A lock alone delivers nothing. The player extends the pole camera from the portal's actions; it takes a little sim time and brings back the horizon record and the documents tied to that world, once per world.
- **Reason:** It turns each lock into a beat the player chooses, and makes the documents a reward for acting rather than a side effect of dialing.
- **Bible section:** [game-design.md#base-building-and-power](bible/game-design.md#base-building-and-power) (the pole camera, horizon record)

## 2026-10-26 — M1.6: names are delegated to the product owner

- **Date:** 2026-10-26
- **Decision:** The owner delegates in-game names (worlds, documents, UI labels) to the product owner, within the bible's rule of original names; the owner can still overrule any name in review.
- **Reason:** Naming was holding cards up. The product owner sees every card and can keep names consistent.
- **Bible section:** [overview.md#locked-decisions](bible/overview.md#locked-decisions) (Intellectual property)

## 2026-10-31 — M2: FTL-style power; capacitors only for the Ring

- **Date:** 2026-10-31
- **Decision:** Base power is a fixed plant output shared among rooms, each switched on or off; switching on past the supply is refused, so there is no brownout. The capacitors are a separate store used only by the Ring and charged from the supply at a charge rate. Digging and building cost only money and time and draw no power.
- **Reason:** The owner wants power managed simply, like FTL, and kept apart from the portal's energy, so the base needs no micromanagement.
- **Bible section:** [game-design.md#base-building-and-power](bible/game-design.md#base-building-and-power); details in [content/m2-base.md](content/m2-base.md) section 3

## 2026-10-31 — M2: the base plan is a top-down lit diorama, without conduits

- **Date:** 2026-10-31
- **Decision:** The Base tab uses concept B, the lit diorama, seen straight from above. Concepts A (instrument schematic) and C (drafting table) may be used locally, such as on instrument panels, the energy layer and building sites. There are no conduits: power is managed on an energy layer over the plan.
- **Reason:** The owner chose B from the "Base Plan Concepts" mock-ups; conduits added work without adding decisions.
- **Bible section:** [overview.md#locked-decisions](bible/overview.md#locked-decisions) (Presentation); details in [content/m2-base.md](content/m2-base.md) section 6

## 2026-10-31 — M2: underground only, and a clean save break

- **Date:** 2026-10-31
- **Decision:** The base is underground only, Levels 1 to 3 at the start with the Ring on Level 3; there is no surface level for now. M2 does not migrate earlier saves: the save format moves to v11 and any older save is rejected with a message to start a new game.
- **Reason:** A surface level adds nothing to M2's play; migrating M1.6 saves into the new base would cost more than testers starting a new game.
- **Bible section:** [technical-architecture.md#save-system](bible/technical-architecture.md#save-system); details in [content/m2-base.md](content/m2-base.md) sections 2 and 7

## 2026-11-01 — M2: charging continues while a wormhole is open

- **Date:** 2026-11-01
- **Decision:** The banks keep charging at their rates while a wormhole is open; the open wormhole's 20 MWh/h drain is taken from the net flow. At the starting 26 MW the charge out-runs the drain; a wormhole closes on empty capacitors only when the total charge rate is below 20 MW. To be tuned in playtest.
- **Reason:** It keeps the power and Ring rules simple and independent. Whether it makes open wormholes too cheap is a playtest question.
- **Bible section:** [gate-and-address-spec.md#dialing-outcomes-and-energy](bible/gate-and-address-spec.md#dialing-outcomes-and-energy); details in [content/m2-base.md](content/m2-base.md) section 3

## 2026-11-01 — Soak time budget raised to 90 s

- **Date:** 2026-11-01
- **Decision:** The soak test's wall-clock budget is 90 s, a ceiling for slow or shared machines; a normal run takes about 55 s. Making the per-tick power checks faster is a follow-up card.
- **Reason:** At 60 s the soak failed now and then (exit 100) when it shared the CPU with another Godot run, with no fault in the game.
- **Bible section:** [technical-architecture.md#testing-and-tooling](bible/technical-architecture.md#testing-and-tooling)

## 2026-11-01 — M2.5: lean start, research unlocks, 5 MW blocks

- **Date:** 2026-11-01
- **Decision:** A new game starts with one level (the Ring's) holding only the Gate Room, Control Room and one diesel plant, and $6,000k. A Research Lab (replacing the Physics Lab) runs seven projects that unlock digging, stairs and lifts, more plants, cheaper fuel, up to three banks and the Workshop. The Archive room is cut until M4 (artefact store); Quarters and Infirmary stay locked until staff. Build times are 6 to 24 times shorter. Power is counted in whole 5 MW blocks. A room that finishes building switches on by lowering charge rates first and never switches another room off. The Workshop makes sites and digs finish 25% faster while on. The lock estimator waits for M4. Saves move to v12 (clean break).
- **Reason:** M2 playtest: the start offered too much at once, building felt slow even at 10x, room roles were unclear, and power numbers were too fine-grained.
- **Bible section:** [game-design.md#base-building-and-power](bible/game-design.md#base-building-and-power); details in [content/m25-lean-start.md](content/m25-lean-start.md)

## 2026-11-02 — M2.5: Research is its own tab (F4)

- **Date:** 2026-11-02
- **Decision:** Research is a fourth tab, **Research** (F4), after Gate Room, Archive and Base. It is hidden until a Research Lab has finished building and then stays for the rest of the game, even with the lab off or demolished (Start is then greyed: "Needs a Research Lab that is on."). It replaces the planned view swapped into the Base tab with R, L3 or a power-strip button.
- **Reason:** Owner change: research is a place of its own, not a mode of the base plan, and a full-width list reads better than a panel squeezed beside the plan.
- **Bible section:** [game-design.md#research-artefacts-and-transformations](bible/game-design.md#research-artefacts-and-transformations); details in [content/m25-lean-start.md](content/m25-lean-start.md) section 3

## 2026-11-02 — M2.5: refunds are a share of what was paid

- **Date:** 2026-11-02
- **Decision:** Every room remembers what was paid for it (`paid_k` in the save, 0 when missing). Cancelling a site (75%) and demolishing a room (50%) refund a share of that amount, not of the catalogue price.
- **Reason:** M2.5 makes prices vary: a lift segment costs $100k, not the $400k lift, and a lift placed on a shaft from the palette is charged the segment price. Refunding from the catalogue price would pay back more than was spent.
- **Bible section:** [game-design.md#base-building-and-power](bible/game-design.md#base-building-and-power); details in [content/m25-lean-start.md](content/m25-lean-start.md) section 2

## 2026-11-02 — M2.5: lift segments belong to their shaft

- **Date:** 2026-11-02
- **Decision:** A lift segment (the $100k, 1-hour extension started when a dig finishes under a built lift) is its own construction site while it builds: it takes no building slot and can be cancelled alone. Once built it joins its shaft, which is then selected, demolished and refunded as one room on all its levels. Demolishing a shaft also removes its segments still building, at the cancel rate.
- **Reason:** A shaft with a separate finished segment could be demolished in pieces, leaving a lift that joins nothing; one shaft, one room keeps the plan and the refunds simple.
- **Bible section:** [game-design.md#base-building-and-power](bible/game-design.md#base-building-and-power); details in [content/m25-lean-start.md](content/m25-lean-start.md) section 2

## 2026-11-02 — M2.6: staff and money

- **Date:** 2026-11-02
- **Decision:** Staff arrive in M2.6: scientists, engineers and analysts, each with a name, role, skill 1 to 5 and salary ($15k + $5k × skill a month); medics and soldiers wait for M3. A new game starts with five staff and a fixed list of four candidates; a new list is drawn each month (hiring fee one month's salary, arrival 3 to 7 days). Beds cap headcount: 6 at start, +4 per Quarters, which is buildable from the start. Unstaffed rooms work at a floor rate. Research stays one project at a time, with scientists in every lab pooled (speed max(25%, total skill ÷ 6), at most 200%). Plants need no staff and always give their full 30 MW (PO ruling on the owner's "decide on the easier"); engineers affect building and digging only, through the Workshop. Any loss of plant output lowers charging first, newest bank first, before rooms are switched off. Committee Confidence (0 to 100, starting at 50) sets the next allocation, $3,000k × (0.5 + Confidence ÷ 100). Bankruptcy and Confidence 0 only warn for now. The month-end report is a Log entry and a non-blocking message; it does not pause. Personnel is its own tab, F5, available from the start; Command moves to F6. Saves move to v13 (clean break).
- **Reason:** Second half of the roadmap's M2, kept lean in line with the owner's M2 feedback: nothing locks up for lack of staff, and every Confidence change is shown in the month-end report.
- **Bible section:** [game-design.md#personnel-military-and-expeditions](bible/game-design.md#personnel-military-and-expeditions), [game-design.md#resources-and-economy](bible/game-design.md#resources-and-economy); details in [content/m26-staff-and-money.md](content/m26-staff-and-money.md)

## 2026-11-07 — M2.7: everything daily, Command tab

- **Date:** 2026-11-07
- **Decision:** No monthly cycle remains. The allocation is paid daily, $(50 + Confidence)k a day; salaries and upkeep are charged daily (monthly cost ÷ 30, remainder carried); the hiring fee is 30 days' pay. Confidence is kept in tenths and changes at once on each event; it drifts 0.1 a day toward 50 while solvent and loses 0.2 a day in the red, with no idle penalty. The quarterly grant becomes the Committee commendation: $1,000k when Confidence reaches 70 (tested before drift), re-armed below 60. A red warning shows after 7 days in the red. One new candidate arrives every 3 days, list of 4. The month-end report and all monthly code are removed; a Command tab (F6, available from the start) shows funds, daily income and costs, Confidence and its causes at all times, and "Conf." and the funds readout open it. Saves move to v14 (clean break).
- **Reason:** Owner M2.6 playtest feedback: a month is too long even at 10x, and the month-end report was useless; the information should be on a tab available at all times. The owner kept the commendation at 70 and candidates every 3 days.
- **Bible section:** [game-design.md#resources-and-economy](bible/game-design.md#resources-and-economy); details in [content/m27-daily-rhythm.md](content/m27-daily-rhythm.md)

## 2026-11-07 — M3: Beyond the Ring

- **Date:** 2026-11-07
- **Decision:** M3 completes the core loop: dial, probe (sample canister and MOTH drone), read the World Report, plan, send a team of four, check-ins every 24 h, return or rescue, and first contact. The MOTH is a 2D scan screen in M3; the real-time 3D camera feed is a later milestone. A missed check-in pauses the game and opens a 3-day rescue window: dial the world and Signal the team. A rescue is not certain: each member rolls to have survived, by the world's true threat, conditions, injuries and days waited; the deceased leave the roster (Confidence −3 each), and a team with no survivors, or a window that runs out, is lost (−10). Soldiers and medics join the roles; the Directorate lends two soldiers at the unlock. The Infirmary is built from the Base palette when Expeditions unlock. Expeditions is F7. Saves move to v15 (clean break).
- **Reason:** Roadmap M3, shaped for the owner's planned iteration on core mechanics after this milestone. Owner decisions 2026-11-07: 3D feed later; rescue as proposed, but its success depends on what is on the world and some of the team may not survive; Infirmary from the Base tab.
- **Bible section:** [game-design.md#personnel-military-and-expeditions](bible/game-design.md#personnel-military-and-expeditions); details in [content/m3-beyond-the-ring.md](content/m3-beyond-the-ring.md)


## 2026-11-08 — Soak time budget raised to 150 s

- **Date:** 2026-11-08
- **Decision:** The soak test's time ceiling (`BUDGET_MSEC` in tests/soak/test_soak_year.gd) rises from 90 s to 150 s. A normal run now takes about 80 s (88 s wall time with startup) after the M3 probe and expedition systems, and more M3 systems are coming.
- **Reason:** PO ruling on PR #240 (card #229): the old ceiling left about 1 s of headroom. The budget is a ceiling for slow or shared machines, not a target.
- **Bible section:** [technical-architecture.md](bible/technical-architecture.md) (tests); process only.

- **Date:** 2026-11-11
- **Decision:** New phase order from M4: core systems (M4a Factions and contact, M4b Artefacts and technology), then M5 Refinement, M6 Interface, M7 Graphics, M8 Content, M9 Release. Content in M4 is only what is needed to test by hand; pt_BR strings for test content copy the English with an `[EN]` prefix. M3b (puzzle 5, MOORING, K1 to K3) is parked for M8. The open follow-up issues are consolidated in #249.
- **Reason:** Owner, 2026-11-11: earlier milestones mixed content with core functionality.
- **Bible section:** [roadmap.md#milestones](bible/roadmap.md#milestones), [m4-core-systems.md](content/m4-core-systems.md)


## 2026-11-12 — M4 core systems design approved

- **Date:** 2026-11-12
- **Decision:** The M4 core-systems design (factions, conversations, requests, artefacts, modifiers, scalable tech tree, phase order) is approved. Incursions and failure states become a short M4c after M4b. A hostile incoming wormhole sends nothing through in M4. Gate Room holding never goes over capacity: an artefact arriving while holding is full waits at the gate and the player retrieves it when there is room; no Confidence cost.
- **Reason:** Owner review of PR #251 (card #250), section 10 answers.
- **Bible section:** [content/m4-core-systems.md](content/m4-core-systems.md)


## 2026-11-14 — Interface pass: tab order and keys

- **Date:** 2026-11-14
- **Decision:** The seven tabs follow the loop: Gate Room F1, Base F2, Research F3, Personnel F4, Expeditions F5, Archive F6, Command F7. Q/E and the shoulders still cycle and wrap. A player's saved rebinding is kept; only the defaults move. Each tab has a code-drawn icon, lit orange on the current tab, and a dot while something inside needs the player (`GameView.needs_attention()`).
- **Reason:** Owner approval of the interface pass (PR #325, card #324).
- **Bible section:** [content/interface-pass.md](content/interface-pass.md) section 4

## 2026-11-14 — CI runs less often

- **Date:** 2026-11-14
- **Decision:** CI runs only on non-draft pull requests and skips those that change only docs or Markdown; pushes to `main` no longer run it again. The soak moves from every push to `main` to a nightly run (skipped when `main` has no new commits in the last 24 hours) plus a manual trigger.
- **Reason:** Owner request: GitHub Actions minutes were running out before the monthly reset.
- **Bible section:** [technical-architecture.md](technical-architecture.md#testing-and-tooling)


## 2026-11-14 — Advanced rooms are researched before they are offered

- **Date:** 2026-11-14
- **Decision:** The build palette offers only rooms research has unlocked (amended the same day: this covers every room, not only the advanced ones). A greyed room is one that is unlocked but can't be built right now, such as the Capacitor Bank at its cap, and its line says why. The Artefact Vault is no longer unlocked from the start: a new Construction project, Secure storage ($400k, 2 days), unlocks it. Containment keeps its own project.
- **Reason:** Owner request: keep the early palette to what the player can plan for.
- **Bible section:** [content/m4-core-systems.md](content/m4-core-systems.md) sections 5 and 7


## 2026-11-30 — The location record, the Drone, purposes, reports and alignment

- **Decision:** The base opens with a Gate Room, Control Room, Quarters and a power plant switched off; nobody is hired and the capacitor bank is built during the opening. The first trip is scripted and cannot fail. A new location has an empty record named "Unnamed location", renameable; an alien name shows beside it. Through an open Ring the player can Hail, send the Drone or send a team. One Drone, researched first and upgraded with modules, replaces the pole camera, canister and MOTH; it can fail or be lost (small risk at Moderate, real at High). Going blind has no hidden penalty: the blind penalty (M4c-22) is removed and O11 Survival training is retired. Purposes are Survey (replaces Military), Scientific, Archaeological and Contact (medic-led, available from the start), plus Salvage; every profession fills its part of the record on any trip, and the Engineer leads Technological. The stipend stays but barely covers running costs; reports are what lets the base grow, at placeholder prices. Committee Confidence is to be stripped down or revisited. Faction alignment becomes five steps that mostly do not move; some requests move one or more factions.
- **Reason:** Owner brainstorm of 2026-11-28 to 30, section 1 of the location-record design.
- **Bible section:** [content/location-record.md](content/location-record.md) sections 1 to 7; [game-design.md](bible/game-design.md#the-location-record-the-drone-and-reports)


## 2026-12-01 — Act 1 is the Waste

- **Decision:** Act 1 is exploration of a waste zone with no living aliens and danger rising with depth. Locations form a graph rooted at SILL; the first alien civilisations sit at depth 6 or 7, and Act 1 ends at first contact with the Kindred (HEARTH, or SHEAF via the caller). Act 2 is diplomacy; Kindred contact and the first incursion move there. Codenames are development-only: the player names every location and lore text never names another location. From depth 4 some places need a researched kit; some need equipment that cannot be built, a hint of alien technology. Kits are developed once and then available to every team. The long route to HEARTH with no kits is fine. SILL and LINTEL become thin air, and SILL's address comes from the liaison's excavation photo. The traveller's marks puzzle leads straight to a civilised world. A caller arrives on day 25 only if no inhabitants have been reported, and starts a small graph ending at a second inhabited world; who the caller is stays open until Act 2 is designed. Act 1 only: procedural worlds and later regions are connected later.
- **Reason:** Owner review of the Act 1 locations design, 2026-12-01.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 1; [lore-and-arcs.md](bible/lore-and-arcs.md#act-1-and-act-2)


## 2026-12-09 — The stipend is a fixed $15k a day

- **Decision:** The government stipend is a fixed $15k a day, paid at the daily settlement and set at design time; it no longer follows the base's running costs. A minimal portal (Gate Room, Control Room, power plant, one capacitor bank, one Quarters, one Research Lab and a team of four at skill 2) costs about $12.3k a day, so the stipend leaves a small margin and anything beyond it is paid by reports. Everything stays daily: no monthly or quarterly reviews. Difficulty scales it (130 / 100 / 80%). Story and other conditions may add or subtract later. Report prices are tuned so a player exploring steadily with one team earns about $2–3M per 30 days, replacing the old allocation.
- **Reason:** A stipend equal to running costs made every hire and room free after its first month. Owner discussion, 2026-12-09.
- **Bible section:** [content/location-record.md](content/location-record.md) section 6; [game-design.md](bible/game-design.md#the-location-record-the-drone-and-reports)


## 2026-12-11 — One key per speed; events never pause

- **Decision:** The top bar's speed plate has one key per speed (pause, 1×, 3×, 10×, each labelled), the current one lit, instead of play and a fast key that cycled through speeds. Events never pause the game: research done, capacitors installed and a first-photo document post a notice (toast and tone) instead of an auto-pause. Full-screen interactions (calls and conversations, the expedition report, the pause menu) still hold the clock and resume at the player's speed when they close. The incoming wormhole no longer pauses either (it only would if it opened full screen by itself); its answer window grows from 5 to 30 in-game minutes. No "pause on…" setting yet.
- **Reason:** The fast key did not show its speed, and auto-pauses on events felt random. Owner discussion, 2026-12-11.
- **Bible section:** [game-design.md](bible/game-design.md#time-real-time-with-pause); [content/interface-reference.md](content/interface-reference.md) section 4


## 2026-12-12 — The portal view; the dial is seen on the device

- **Decision:** While a wormhole is open the Gate has a portal view: the camera closes in on the Ring and only the actions through it show (send or hail the team, the Drone, hail, CLOSE, LEAVE OPEN). Time stands still while it is up and returns to the player's mode and speed on leaving. A dial that locks leads straight into it; afterwards the glowing open Ring opens it again. Every dial, from a destination card or the alien panel, plays the lock sequence on the device with time held: each glyph flares on the face as its lens locks, then the Ring resolves. GO on a team locks the expedition in: it departs at once, members not in the Gate hall appear at the blast door and hurry to the ramp, and the team walks through together in at most about eight seconds.
- **Reason:** Owner report, 2026-12-12: the glyphs did not light up on the new dial (with the clock running the panel read the queued dial as a refusal), and the portal view discussed earlier had not been built.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4 (Gate)


## 2026-12-12 — The portal console replaces the portal view's keys

- **Decision:** In the 3D hall the portal view's keys become a console panel across the bottom of the screen, in brushed, worn metal lit blue by the open horizon, with four bays: comms (hail the world; a team channel to hail a team), mission (a status screen; opens the mission sheet), a horizon cut-off (a red button under a guard) and the drone bay (the Drone as a small 3D model). The mission sheet sits above it. LEAVE OPEN is a bare back arrow in the corner, and the plate drops its "time stands still" line. Instruments spread around the 3D hall were tried first and dropped: too small and too far to read. Built in five steps; the rail stays behind a gameplay setting until the last. Also settled: the Shutter still cannot close over an open wormhole (its lever is interlocked); a rescue needs no hail (a wormhole to an overdue team's world brings them through, and a few make it home alone); hailing the team becomes an early upgrade; the open drain goes, the lock charge is paid once and instability closes the wormhole (no incursions), shown by a recorder upgrade; the desk view opens at any time; old saves are not migrated.
- **Reason:** Owner design, 2026-12-12 (the "Diegetic portal controls" design document and its answers).
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4 (Gate, The portal console)


## 2026-12-12 — Capacitor banks switch on or off

- **Decision:** A Capacitor Bank is switched on or off like every other room; on, it charges at a fixed 25 MW (was a 0 to 30 MW slider). The charge-rate slider, the half-click and D-pad steps and the set_charge_rate command are gone. A completed bank switches on when its rate fits the spare supply. Supply drops switch whole banks off, newest first. Charge at maximum (the rescue alert) switches on every bank that fits. 25 MW keeps the minimal portal (Gate Room, one bank, one lab) on one diesel plant. A room that finishes building switches on only when it fits, else it finishes off (it no longer takes power from charging, which would now stop a bank whole). Charge-rate research and artefacts (charge_rate_pct) speed charging without raising the bank's 25 MW draw; raising the draw would have left a researched bank too big to switch on with one plant.
- **Reason:** Owner, 2026-12-12 (noise audit): the slider's only sensible settings were full and off.
- **Bible section:** [content/m2-base.md](content/m2-base.md) section 3


## 2026-12-12 — Slow reasons and the slow lamp are retired

- **Decision:** The clock has two ways to change: the player's speed keys and holds (full-screen moments stop it). Slow reasons (dialling, gate operations, waiting for an answer, incursion), the SLOW lamp beside the clock, the Faster override and the slow speed balance value are gone, with the saved `slows` and `overridden` lists. Locks, calls, field decisions, rescues and incursions keep their own prompts and alerts and run at the player's speed. The gate's `operating` flag stays and is cleared when the wormhole is no longer an outgoing lock.
- **Reason:** Owner, 2026-12-12 (noise audit item 6): the portal view and the lock sequence already hold time, so slows overlapped with holds and added a third time mechanism with its own lamp and override.
- **Bible section:** [content/event-time.md](content/event-time.md) sections 2 and 4


## 2026-12-12 — Committee Confidence is removed

- **Decision:** Committee Confidence is deleted, not parked: the meter, its causes and drift, the commendation, the analysts' 15-day reports, the Confidence 0 warning, the Shutdown failure, the top bar's Confidence cell, the Command tab's Confidence figure and causes, and the Committee's reaction to incursions. Money is the government's only pressure: the fixed stipend plus report income, with the week-in-the-red and bankruptcy warnings. The Committee becomes a faction like any other, with a saved alignment step starting at Neutral: story effects, requests and the Committee liaison research (O07, now at Friendly) move or read that step; the check-in and HEARTH survey moves became one step each. A missed call no longer costs standing. Older saves load; their Confidence keys are ignored.
- **Reason:** Owner, 2026-12-12 (noise audit item 1): Confidence was already parked and invisible, but every card still had to think about both paths.
- **Bible section:** [bible/game-design.md](bible/game-design.md) (Resources, Failure states); [content/m27-daily-rhythm.md](content/m27-daily-rhythm.md); [content/m4-core-systems.md](content/m4-core-systems.md) section 2


## 2026-12-12 — Expedition texts summarise by profession

- **Decision:** The mission sheet's "Brings back" hover gives one summary line per profession on the team (Soldier: threats, landmarks and the Ring site; Engineer: terrain, hazards and technology; Scientist: climate, life, minerals and the sky; Medic: water, biohazards and medicines; Analyst: ruins, inscriptions and objects) instead of every field. The team report and the location record's trip pages say what each profession added as a count ("Scientist +7 · Medic +2") instead of naming every field. The record itself is unchanged for now.
- **Reason:** Owner, 2026-12-12 (noise audit item 3): the player decides who goes, not which field gets filled, so listing every field restated the profession table each time.
- **Bible section:** [content/location-record.md](content/location-record.md) section 3 (mission sheet)


## 2026-12-12 — The location record groups by profession; only known threats show

- **Decision:** The location record's Environment, Discoveries and Resources sections become one section per profession (Soldier, Engineer, Scientist, Medic and Analyst findings), each folded to "N of M known" until opened. The star system and Ring site move there from the Overview. A field's state of knowledge is a small dial; the words and the source ("Estimated · Drone 2 Jan") move to its hover, so the source column goes. The Threat assessment and the mission sheet's stars list only the categories the base knows something of, then "Unknown threats: N". The stars are whole: a backup still adds +5% to the roll, said in the hover, but no longer draws a half star, so a backup no longer turns a red lamp off. The Overview's Classification (the overall Green, Amber or Red) stays: it is the one line that sums up the threats at a glance. The "Brings back" line reads "Threats · Soldier · Medic".
- **Reason:** Owner, 2026-12-12 (noise audit item 3): the record restated every field with its source in a column, and the stars panel drew rows of dashes for threats nobody knew. Grouping by profession matches how the player fills the record: by choosing who goes.
- **Bible section:** [content/location-record.md](content/location-record.md) section 5 (the record)


## 2026-12-12 — Teams pack their own kits

- **Decision:** The mission sheet packs the kits itself: the developed kits for the conditions the record shows on the destination, Extreme ones first, up to the team's slots. A covered condition reads "Packed: <kit>"; a missing one still reads "Needs <kit>". Kit keys appear only when the needed kits outnumber the slots, and the player's pick then stays. No kits are packed for unknown conditions. Saved teams match and load on their people only; their stored kits are ignored. The nine develop projects stay as they are for now.
- **Reason:** Owner, 2026-12-12 (noise audit item 5): once the photo shows the conditions the right kits are obvious, so picking them was a chore, not a choice. The only real choice left is what to leave behind when the slots run out.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 3 (the loadout)


## 2026-12-12 — Factions show from first contact

- **Decision:** The Command tab's Factions sub-tab and the wire's "alignment changed" cards appear once people have been found on some world. Committee liaison (O07) shows once the first report is sent instead of at Committee standing Friendly, so nothing in Act 1 depends on standing. The Committee's standing still moves in Act 1 and is there when the panel appears. The Requests sub-tab stays from the start, since the Committee's Act 1 requests begin on day one.
- **Reason:** Owner, 2026-12-12 (noise audit item 8): in Act 1 the only faction is the Committee, so the panel was a single bar for a meter that decided nothing.
- **Bible section:** [content/m4-core-systems.md](content/m4-core-systems.md) section 2 (Factions)


## 2026-12-12 — The defence layer waits for first contact

- **Decision:** The Security Post's plan (E09) shows only after the first conversation with aliens. Every other defence project hangs off it (blast doors E10, sentry gun E11, door plating E12, and through the built post Squad doctrine O08 and Rapid response O09), and the build palette, the blast UPGRADE key and the Security sub-tab already stay hidden until research unlocks them. So in Act 1 none of the defence layer shows. Room doors stay, since they shape the paths. Keeping a single door system (room doors with a blast upgrade, dropping the M4c corridor blast doors) is left for when Act 2 brings incursions back.
- **Reason:** Owner, 2026-12-12 (noise audit item 7): Act 1 has no living aliens, and incursions through the open wormhole were removed, so the defence layer had nothing to defend against. It opens at first contact rather than at the first incursion, so the player is not caught by that incursion with no way to prepare.
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) section 10 (E09)


## 2026-12-12 — Unbuilt systems dropped from the bible

- **Decision:** The bible's unbuilt systems are dropped: Exposure, morale and stress, Materials, Anterite as a resource, per-person traits, clearance and hidden loyalty (with recruitment pipelines and plants), outposts, artefact fates with Prototype and Production, and quarterly Committee reviews. game-design.md lists them under "Dropped systems"; the arcs keep their story beats without the meters. Anterite stays in the lore as the Builders' metal.
- **Reason:** Owner, 2026-12-12 (noise audit item 9): "drop them for now"; some ideas (the alien material) may come back, rethought, if the need arises. Left in the bible, future cards would build them by default.
- **Bible section:** [bible/game-design.md](bible/game-design.md) (Dropped systems)


## 2026-12-13 — The Drone is a scout

- **Decision:** The Drone is a scout: the player watches one live feed and decides who to send. A flight is free and takes no game time; the loss roll happens at launch and the feed plays it out (static partway through on a loss, the photo before the cut kept). The feed is the world's 3D set drawn live at screen resolution, full screen over the top bar, one slow pre-set sweep of about 12 seconds with only Skip and Return; the record photo is taken by itself from that same feed at the sweep's best-framed moment, so feed and photo match. The 2D camcorder sketch, the Wide/Sky views and the readings column go. In the portal view the Drone is first seen lifting from the console's bay and flying into the horizon. The measuring modules (Atmospheric sensor S03, Sampler arm E15, Long-range flight, Field spectrometer S14) are dropped with their installations and the partial-readings failure; upgrades become ways of seeing, starting with a thermal camera (E16) that shows warm bodies through cover. The relay (E17) stays and now needs only E03. Loss chances are unchanged (none at Low, about 3% at Moderate, about 12% at High).
- **Reason:** Owner, 2026-12-13: with the portal view holding time, a flight that took game minutes never landed; the feed and the record photo were two different renderers and hard to read; and the modules made the upgrades complex without adding anything to look at.
- **Bible section:** [content/location-record.md](content/location-record.md) section 4 (Steps 2 and 3)

## 2026-12-18 — Room workers stay home; the long stay is removed

- **Decision:** Someone who works in a room cannot join a team until they are unassigned (`works_in_room`); the mission sheet lists them dimmed with a base badge. The long stay and its research, Field camp (E19), are removed; Outpost kit (E24) now needs Ready Room (E18). A trip's field days come from its purpose alone.
- **Reason:** Owner playtest, 2026-12-17: a worker sent through the Ring left their room idle with no way to restaff it. The long stay only doubled the risk and the time away for more field events, with no larger reward, so it goes until it has a real purpose.
- **Bible section:** [content/m9-expeditions-first.md](content/m9-expeditions-first.md) sections 2 and 4

## 2026-12-18 — Staffing is always manual

- **Decision:** No one is placed in a room automatically. The first Research Lab and the first Workshop no longer take the Unassigned scientists and engineers when they finish building; every room is staffed by hand. `StaffChanges.auto_assign()` and the saved `staff.auto_assign` list are removed; older saves that still carry the key load and ignore it. The `auto_assigned` log reason stays only so old log entries still read.
- **Reason:** Owner, 2026-12-17: with no starting crew, the rule only fired when scientists or engineers had been hired before the first Lab or Workshop finished, so some professions looked auto-placed and others not. "I would rather the assignment to be manual always."
- **Bible section:** [content/m26-staff-and-money.md](content/m26-staff-and-money.md) section 7

## 2026-12-19 — The simple location record

- **Decision:** A location has one threat level (the highest of its categories), learnt only by a Survey, and every field check uses it; the categories still pick which events happen and who rolls. The Drone reports only Biome, Atmosphere and Temperature. Fields are known or not (no Estimated, Measured, Confirmed), and a finding pays its full value once known. The record drops the internal name for the player's name plus an address code, and opens on an objective block (Biome, Temperature, Atmosphere, Threat level, six study icons, points of interest) with the rest as scrolling field notes. The mission sheet shows the team's stars per threat type and the study icons the team will fill, with no lamps; slots open a person picker and swap by drag. "Worlds" becomes "Locations", and the cabinet drawer becomes a filterable card index.
- **Reason:** Owner, 2026-12-19: the record and the mission sheet carried too much text and too many states to read at a glance; the player should judge hazards from the Drone's picture, and the simpler model is easier to learn. If playtests show players are confused, the hints improve rather than the answer being given.
- **Bible section:** [content/m18-simple-record.md](content/m18-simple-record.md)

## 2026-12-20 — Factions folder, Log book, no internal names

- **Decision:** No location is ever named by its internal name: the player's name, else "Unnamed location" with the address code, everywhere (Log, wire, alerts, top bar, team cards, document titles). The Archive's Worlds tab and the old World Report are removed. Factions open from a sixth cabinet drawer as a folder with a tab per faction: seal, standing scale, temperament (shown from the start), what the standing means, their locations, open requests and dealings. The Log becomes a logbook grouped by day with divider tabs (All, Gate, Teams, Base, People, Factions, Papers), location links and open keys (Report, Read, Photo).
- **Reason:** Owner, 2026-12-20: after M18 the Factions list and the Log were the last plain screens, the Log still used internal names, and the old Worlds tab duplicated the Locations drawer.
- **Bible section:** [content/m19-factions-and-log.md](content/m19-factions-and-log.md)

## 2026-12-20 — Send keys only in the portal view

- **Decision:** Back on the Gate station with a wormhole still open, the send rail (Drone, send or hail the team, hail the world, STAND BY) no longer shows and the keys 1 to 5 no longer press it there. The keys live only in the portal view. A click anywhere on the open Ring, its stone as well as the horizon, opens the portal view again.
- **Reason:** Owner, 2026-12-20: the leftover keys on the standard view duplicated the portal view, and the open portal should be the way back into it.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4 (Gate, The portal view)

## 2026-12-21 — A team's send-off is always seen in the portal view

- **Decision:** The mission sheet that sends through an open wormhole shows only in the portal view and closes with it. Asking for it from elsewhere (a location's plan, a destination card's TEAM key) opens the view first. When a mission order's team goes through, the game switches to the Gate and opens the portal view with time held, then closes it once the team is through so the order can shut the wormhole. The person picker opens on the sheet's left when the right has no room. Each person stepping into the horizon starts a ripple there. The plate at the top of the view no longer shows the open time left.
- **Reason:** Owner, 2026-12-21: the picker opened off the right edge in the portal view and could not be clicked; the sheet stayed on the standard view, where sending with time running let the wormhole close on people still walking; and the team's passage had no splash like the Drone's.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4 (Gate, The portal view)

## 2026-12-21 — No more lent soldiers

- **Decision:** The Directorate no longer lends Maj. Ruth Adair and Sgt Owen Hale at the first lock, nor replacements for them. Every soldier is hired from the candidate list, uses a bed and is replaced by hiring. The first lock still unlocks expeditions and the Infirmary. Save format v41 drops the `lent` and `lent_due` keys; soldiers lent in an older save stay as ordinary soldiers.
- **Reason:** Owner, 2026-12-21: the two soldiers were a leftover from before the player hired their own crew, and appeared without a reason the player could see.
- **Bible section:** [content/m3-beyond-the-ring.md](content/m3-beyond-the-ring.md) section 4

## 2026-12-21 — Field training on the congratulations call

- **Decision:** The liaison's third call rings the moment the first team is home instead of waiting for the Committee's cooldown. It pins four optional requests to the request board, one per expedition purpose except Contact (Survey, Scientific, Archaeological, Salvage), with no deadline, $400k each (placeholder). The three opening calls and their requests are rewritten in plainer words.
- **Reason:** Owner, 2026-12-21: no random waits in the story; the player should be taught what each kind of trip does; lines such as "The Ring is yours, and it is cold" said nothing. Marking the four as orders was rejected, because the player may ignore them.
- **Bible section:** [content/location-record.md](content/location-record.md) section 1

## 2026-12-21 — Drone footage: one land out to the horizon

- **Decision:** The ground of a Drone set is one surface from the Ring to the last ridge: the ridges are slopes that rise out of it, not separate bands standing behind it. One fade by distance (`DroneAirRules`) covers the ground, props, ridges and landmark. The set's own trees, fungus, scrub, boulders and ruins carry on all round it, trees and boulders to about 430 metres, ruins to 230 and scrub to 200 (`DroneOutlandLayer`). Only kinds the photo's cues already show are used, so the wider land gives the player no new clue.
- **Reason:** Owner, 2026-12-21: the 3D ground was cut off from the horizon by an obvious gap, and props in a small area made each place look tiny. The gap was the strip of ground made on 2026-12-17 to join the two: its faces were turned down, so it was never drawn.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 6

## 2026-12-21 — Drone footage: far water, paths, movement and sky

- **Decision:** A sea runs from a shore past the Ring to the horizon, a lake has a far bank, and a river winds away across the land; the ground is cut to hold them (`DroneWaterBody`), and ice floats on them on a frozen world. Some worlds have a way leading off: an old road with broken pillars where ruins show, a trodden track where the Ring is guarded, a dry riverbed on dry ground, a trail where animals live. The rest have none and look abandoned. Far off, birds fly where animals live, and dust, blown snow, mist, rain and cloud shadows cross the land by its weather and ground; nothing moves where there is no air. The sky deepens from the horizon's colour, with banks of cloud far off, or stars where there is no air.
- **Reason:** Owner, 2026-12-21, to make the places in the footage feel bigger. A settlement gives no path, because only the thermal camera may reveal it.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 6

## 2026-12-21 — Act 1 ends on contact, the Committee calls on the report

- **Decision:** Act 1 ends the moment living people are first contacted (an answered hail or a Contact trip), with its own full-screen card. Contact puts "Living people" on that location's record, a finding worth $500k (placeholder); the liaison calls two hours after the player first reports it, and never if they do not.
- **Reason:** Owner, 2026-12-21: the call came at a random time and knew of people nobody had reported. Later the player will be able to hide aliens from the Committee by not reporting them. A Survey that sees people does not count, so the act is always over before the call.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 1

## 2026-12-22 — A drone station in the hall, and comms as a first upgrade

- **Decision:** The two console banks beside the ramp are gone. The Drone rests on a 3D launch station right of the ramp, in view once the Drone bay is built, and the portal console's drone bay becomes the Drone's controls: an empty slot until the Survey Drone is researched, then a warning until the bay is built and again when the Drone is lost. The console's Comms slot is empty until the Research Lab makes the Ring radio (S18, $50k, 2 hours); without it nobody can be hailed, and a missing team comes through on its own when the base opens a wormhole to its world.
- **Reason:** Owner, 2026-12-22: the banks looked crude, the Drone in the panel had an odd perspective, and hailing should be earned early and cheaply. The rescue without a hail (Claude) keeps a team from being lost only because the radio was not made yet.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4

## 2026-12-22 — The Spine and the artefacts screen

- **Decision:** The first artefact is the Spine: a floating column of 36 discs in the Ring's own metal, one for each glyph. Artefacts get one full-screen screen with Examine (a close look in 3D), Study and a choice of where to keep them. Study never needs a Vault.
- **Reason:** Owner, 2026-12-22: the first artefact should be big, alien and tied to the Ring's mysteries; the Vault stays for storing more artefacts later, and the player may keep one in the Gate Room and still study it.
- **Bible section:** [content/m4-core-systems.md](content/m4-core-systems.md) section 5

## 2026-12-22 — The Spine in play, on a hover pallet

- **Decision:** The Spine stands on HOLLOW and comes home with a Salvage team. Wormhole stabiliser and Power profiling wait for its study, a Xenotech project, so the Research Lab starts with three projects. Artefacts come out of the wormhole and move between rooms on a metal hover pallet, and the Spine's discs swing out and glow for the glyphs of the address being dialed.
- **Reason:** Owner, 2026-12-22: the first artefact should open gate research that had no requirement, show in the portal room, and have a way of moving.
- **Bible section:** [content/m4-core-systems.md](content/m4-core-systems.md) section 5

## 2026-12-22 — Location photos need no research

- **Decision:** The Drone's photo shows on a location's cards, folders and reports as soon as the Drone has taken it. The Horizon photography project (S02) is removed; old saves that finished it still load.
- **Reason:** Owner, 2026-12-22: the cards stayed dark after a location was photographed, surveyed and reported, and nothing said a project was missing. The location's folder already showed the same photo without it.
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) section 10

## 2026-12-22 — Focus after a tab change is hidden

- **Decision:** Changing tab, like a mouse click, moves the focus without showing it: no focus ring and no hover card until the player moves the focus with the keyboard or the gamepad.
- **Reason:** Owner playtest, 2026-12-22: every tab change left some button lit with its hover card open, sometimes with old text.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 2

## 2026-12-22 — Power and charge back on the top bar

- **Decision:** The top bar shows MW allocated over the plants' supply and MWh stored over the capacitors' capacity again, on every station. Once Gate calibration (S01) is done the charge cell has a lamp, lit while the charge is enough to dial the address selected at the Gate, or with none selected the cheapest address in the Address Book (the fallback is Claude's choice). Before it, nothing on the bar says what a dial needs.
- **Reason:** Owner, 2026-12-22: both are needed at a glance away from the Base and the Gate, and the lamp gives Gate calibration a use the player sees everywhere. Reverses the 2026-12-16 removal.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) section 4

## 2026-12-22 — Our Ring is the first artefact

- **Decision:** The Office's artefacts drawer opens the artefacts screen over the desk, and closing it returns to the desk. The screen always lists our Ring first, to read about and examine in 3D. It stays in the Gate Room and does not count as an artefact held, so conditions, holding and theft ignore it.
- **Reason:** Owner, 2026-12-22: the drawer led to the Gate Room, because the screen did not open with no artefact held, and the portal the player starts with is the first artefact.
- **Bible section:** [content/m4-core-systems.md](content/m4-core-systems.md) section 5

## 2026-12-22 — No world dossiers in Documents, and Command becomes Finances

- **Decision:** The four authored world dossiers are gone from the game; a first horizon record still delivers the next puzzle's documents. Save format v42 takes the dossiers out of older saves. The Command folder is restyled as a paper folder on the desk and is called Finances. Its Requests tab is gone: the desk's request board shows the same requests, and offers are answered in the call or on the wire.
- **Reason:** Owner, 2026-12-22: the Locations drawer already holds what is known of each world, and it was not clear what the Command folder was for. The new name is Claude's proposal.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) section 10

## 2026-12-23 — Gate instability

- **Decision:** An open wormhole can close from instability, not only from time or lack of power. Its age and everything sent through it (a Drone flight, each member of a team) add to it, and it collapses at 100, even while the portal view holds the clock. The collapse always comes after the Drone is back and after the team is through. A start project of the Research Lab, the Instability gauge (S19), puts a plasma device on the portal console that shows it in four rough steps. Save format v43 keeps the strain.
- **Reason:** Owner, 2026-12-23: the open gate should carry risk beyond its timer, and this leaves room for later designs. The numbers are Claude's: a Drone and then a team of four sent at once always get through, so the usual visit is safe and a second flight is the gamble. Unchanged: the open drain still empties the capacitors. A team coming home adds no strain for now.
- **Bible section:** [game-design.md#time-real-time-with-pause](bible/game-design.md#time-real-time-with-pause)

## 2026-12-23 — Fewer notifications, one per event

- **Decision:** The wire shows at most three cards, only for what needs the player, the most pressing first; a key opens the others. Everything that only informs shares one slim, silent news line that leaves after 6 seconds. One cause is one card, and what the top bar or the gate monitor already shows (beds full, low charge, an open wormhole) has no card. An event told on the wire has no toast as well, and an event with its own sound adds no notice tone. The Capacitor Bank's rising whine is now two contactors and a low hum, and the room finished bell is lower and softer.
- **Reason:** Owner, 2026-12-23: too many notifications, overwhelming even with timers and dismiss keys, and an annoying high rising sound when a room is complete. The split and the order are Claude's proposal. Changes the five cards and the timed info-only cards of 2026-12-16.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) section 4

## 2026-12-23 — An opening video on New game

- **Decision:** New game opens with a 49-second video: Gallow, 1958, miners break into the Ring and dig it out of the salt; its lamps die one by one; then the same Ring in Site CAIRN today, and the title. It leaves out 1961. The first key or click shows how to skip and the second skips. Captions are drawn by the game in its language. It counts toward the cutscene budget as one of the short videos.
- **Reason:** Owner, 2026-12-23: asked for the opening video of the gate being unburied, played on a fresh new game. The shots and the skip are Claude's proposal.
- **Bible section:** [art-and-audio.md](bible/art-and-audio.md#drone-feed-and-cutscenes)

## 2026-12-23 — The Spine's seven discs lead to a buried Ring

- **Decision:** The seven discs that drift while the Ring is quiet spell the address of a Ring closed in with fitted stone. A new project, What the Ring remembers ($600k, 36 hours, after the Spine's study), files the same address: the last one Earth's Ring dialed before it was buried. The dial is Blocked, as at every buried Ring, and the first one files a note. What lies behind the stone, and how it is cleared, is not decided.
- **Reason:** Owner, 2026-12-23: go with the buried Ring for now, without deciding yet what is there. Rejected for now: a hall of Spines, the builders' sealed door, a first human camp, and Earth's own address. A wormhole that opens onto stone was also dropped, since a buried Ring already blocks a dial. Cost, time and the texts are Claude's proposal.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 5

## 2026-12-24 — The opening video ends in the game

- **Decision:** New game loads first, with the game held still and silent behind the opening video. The video then clears straight to the Gate, and the first phone call rings only then.
- **Reason:** Owner, 2026-12-24: the loading break after the video broke the immersion; loading before it is fine. Loading during the video was rejected: building the game holds the main thread, which would stop the picture and sound.
- **Bible section:** [art-and-audio.md](bible/art-and-audio.md#drone-feed-and-cutscenes)

## 2026-12-24 — A loading screen with a tip

- **Decision:** Loading from the main menu shows a black screen with a small Ring in the bottom right corner, its lamps lit one after another, and a random gameplay tip on its left, never the same twice in a row. New game shows it before the opening video; Continue, Load and Scenarios show it before the base. There are 14 tips, all about how to play, and none tells anything of the story.
- **Reason:** Owner, 2026-12-24: asked for the screen, its layout and tips without spoilers. The tips' texts are Claude's proposal. Loading is not stretched so that a tip can be read.
- **Bible section:** [art-and-audio.md](bible/art-and-audio.md#ui-and-typography)

## 2026-12-24 — A sharper, louder opening video

- **Decision:** The opening video is 1920 x 1080 instead of 1280 x 720. It is stored with its shadows lifted, and the game puts them back and adds the film grain. Its sound is mixed again with less deep bass and more of what small speakers play.
- **Reason:** Owner, 2026-12-24: the picture looked too compressed, and the sound was lower than the rest of the game even after changing the sound settings. The level in the file already matched the game's loud sounds, but most of it was bass.
- **Bible section:** [art-and-audio.md](bible/art-and-audio.md#drone-feed-and-cutscenes)

## 2026-12-24 — Finds are announced, and say where they are

- **Decision:** The team report lists everything the trip brought home, one row each, with what it is, where it is now and a press to go there. When that includes an object, a paper or a new address, the team leader calls first and names them. The 1958 papers do not come from a team but from the Drone's first photo of a world: the Drone's summary now names them and one NEW PAPERS card waits until they are read. On the Destinations rack, the player's own guesses that reached nothing sort last.
- **Reason:** Owner, 2026-12-24: finds arrived unannounced; everything a team brings back must be spelled out on the expedition sheet, and the leader could call if it is important enough. What counts as important, the papers' card and the rack order are Claude's proposal. Unchanged: at most three cards, and the scripted first trip keeps the liaison's call in place of the leader's.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4, [content/interface-reference.md](content/interface-reference.md) section 4

## 2026-12-24 — The soak bot plays by today's rules

- **Decision:** The soak bot has beds for its crew, keeps its analyst free to lead teams once the opening checklist's last call has rung, skips worlds that turn a team without kits straight back, and sends a team at most every four days so that report income lasts all year. Its 200 s time budget is unchanged: the simulation's tick was made faster instead, with identical results. A loaded game drops the holds of screens that were open when it was saved, so the soak checks that and has the bot open them again.
- **Reason:** The soak had been red on main since at least early December, as the rules changed under it (beds, 2026-12-09; nobody who works in a room can go, 2026-12-17; Extreme conditions). A bot that sends no teams tests little: with teams back, the soak found that a loaded game turned specimen counts into decimals.
- **Bible section:** [technical-architecture.md#testing-and-tooling](bible/technical-architecture.md#testing-and-tooling)

## 2026-12-24 — The Drone's picture shows its dangers without naming them

- **Decision:** Radiation, biohazard, spores, swamp gas and old works that still have power each have a sign in the Drone's picture. No text names them. Pictures that misled readers are mended: heat no longer bends the Ring, no snow falls where there is no air, pools can be seen, and the Drone no longer faces a mountainside.
- **Reason:** Owner, 2026-12-24: a player should read a location's threats somewhat reliably from the footage and two short paragraphs, without the game spelling them out. The choice of signs is Claude's, from the misses of readers who knew only the picture and the guidance.
- **Bible section:** [content/location-record.md](content/location-record.md) section 4

## 2026-12-24 — A team leader asks for a Drone, and the Drone comes with a manual

- **Decision:** The leader of the second team to come home calls once to say that going in blind is dangerous and suggests a Survey Drone, unless it is researched or on its way. The Drone's research puts a short manual in Documents: where to build its bay, how to fly it and how to read a picture for danger. A key on the Drone's result card opens the manual beside the photo.
- **Reason:** Owner, 2026-12-24: the guidance is essential, and should come early but not at the very start, without disrupting play or feeling like a tutorial. The call and the manual are the owner's idea. The wording, one call for finds and advice together, and the key on the card are Claude's proposal.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4, [content/location-record.md](content/location-record.md) section 4

## 2026-12-24 — The Ushen are first contact; the Kindred become a side story

- **Decision:** Act 1 ends when a Contact team meets the Ushen, a new people who are not human, face to face at HEARTH or SHEAF. A hail there gets knocking and no longer meets anyone. The Kindred become an optional side story of Act 2: old human writing, a dead city that misleads, a trail of camps, refugees under threat, friendship. The Oru are the second people. Until that story is built, the Kindred's conversations, requests and gift cannot be reached in play. The clues at STILLWATER, MIRE and HARBOUR change to fit.
- **Reason:** Owner, 2026-12-24: the Kindred should not be the first alien encounter and make a better side story; the owner chose the Ushen, then the Oru, from three proposals. The scene, its choices, ending Act 1 only at a face-to-face meeting, and how Act 2 plays and ends are Claude's proposal.
- **Bible section:** [lore-and-arcs.md](bible/lore-and-arcs.md), [content/first-contact.md](content/first-contact.md), [content/act1-locations.md](content/act1-locations.md)

## 2026-12-24 — The Relay is cut, and projects say what they do

- **Decision:** The Drone's Relay (E17) is gone, with its rule; a save that names it loads without it. A project's line now says what it lets the player do and what that is good for: a project that unlocks a room or an installation names it and says what it does, and a kit says whether it removes a difficulty or lets a team stay at all.
- **Reason:** Owner, 2026-12-24, after a blind playtest: the Relay cost $3M and nobody knew what it did, while dialing a team's world already hails it. Lines such as "Plan: the Ready Room" did not say what the player gets. Dial records, Ring echo analysis, the Instability gauge and Xenolinguistics keep their lines until they are reworked. The wording is Claude's.
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) section 10

## 2026-12-24 — Research can ask for something to be done first

- **Decision:** A project can show a task to do in the field, with its progress, before it can start. The first is the Precise scale: after two collapsed wormholes, the plasma device also reads the instability in percent. Dial records and Ring echo analysis are cut. Talking to one's own team no longer counts as talking with aliens, so Xenolinguistics and the Security Post wait for real first contact.
- **Reason:** Owner, 2026-12-24: prerequisites that give the player something to look forward to, rather than quests; the number is a cheap nice-to-have; nobody is expected to guess addresses, and closed Rings are rare; documents that stay untranslatable for a while are good. The early Xenolinguistics was a bug: any hail to a team revealed it. The Precise scale's task, price and name are Claude's proposal.
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) section 10

## 2026-12-24 — The Kindred trail starts with footprints, old writing and a dead city

- **Decision:** The first level dug under the base uncovers human footprints going to the Ring. HARBOUR, VIGIL and MARKET hold an old human writing; any one copy starts the research "The old writing" (S22, $300k, 24 hours), whose address leads to DISTAFF, a human city burned about 200 years ago. The rubbing itself shows the seven glyphs, so a careful player can skip the research. After the player reports the city, the Committee calls it extinct and closes the file; the player may point out what does not fit, and the file closes anyway. All of it is optional and nothing is timed.
- **Reason:** Owner, 2026-12-24: the player finds out that humans were taken thousands of years ago, then finds the remains of their civilisation, dead, which is a clue and a red herring. The places, the finds, the numbers, the call and all wording are Claude's proposal and have not been playtested.
- **Bible section:** [content/first-contact.md](content/first-contact.md) section 3, [content/act1-locations.md](content/act1-locations.md) section 5, [content/research-and-progression.md](content/research-and-progression.md) section 10

## 2026-12-24 — Five more projects ask for something first

- **Decision:** The thermal camera asks for the Drone over 3 worlds with animals, teams of five for 5 trips with nobody hurt, and Xenolinguistics (after first contact) for 3 papers with alien writing. Two new projects: the Gear rack (E34, $500k, 36 hours, after 3 trips in harsh conditions) gives teams a third kit; Ring breaching (S23, $1M, 72 hours, after 3 ruined worlds) lets a dial open buried Rings and shows with the first buried Ring found, whichever it is. The Drone gets no anomaly warning.
- **Reason:** Owner, 2026-12-24: prerequisites give the player something to look forward to; the Drone's job is a picture the player judges alone; Ring breaching must not be tied to the Spine. Names, prices and hours are Claude's proposal. No hand-made Act 1 world calls for three kits, so the Gear rack also removes the difficulty left under a kit for an Extreme condition (Claude's proposal).
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) section 10, [content/act1-locations.md](content/act1-locations.md) sections 3 and 5

## 2026-12-25 — The Spine leads to the dead city

- **Decision:** The ruined city of the Kindred story lies behind BARROW's buried Ring, at the address the Spine spells and "What the Ring remembers" reads. DISTAFF, its separate location, is gone. The old writing ends with the same seven glyphs, as a second clue. Ring breaching (S23) opens the way. One new find: the Ring was closed after the fire, by somebody else.
- **Reason:** Owner, 2026-12-25: the story should be part of the Spine, and the ruined city the place it points to; the owner then chose to keep the Ring buried, so that Ring breaching has a destination. The second clue, the new find and the wording are Claude's proposal.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) section 5, [content/first-contact.md](content/first-contact.md) section 3

## 2026-12-25 — The Ring overlay

- **Decision:** The steel bars round the screen give way to an overlay built on the Ring: half of it at the bottom centre holds the time, the charge and the four stations; readings stand plain at the top left, pause and speed at the top right; alerts are discs; the base fills the screen, with a paper card beside the selected room. It is built station by station, the Base first.
- **Reason:** Owner, 2026-12-25: the old overlay was too plain and took too much space. The owner chose this among three mocked-up directions (the Ring, paper, stencil) and moved the speed keys to the top right.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) sections 4 and 8

## 2026-12-25 — Symbols on the Ring, floors instead of names, a new typeface

- **Decision:** The Ring overlay shrinks to 298 × 160 px and its station keys become symbols, named only under the pointer. Rooms carry no name on their floor: each kind has its own flooring and light colour (`RoomFinish`), goes dark when it is off, and is named when pointed at. Demolish is a red key with a bulldozer, held as before. Gemunu Libre replaces Barlow Condensed for labels and headings.
- **Reason:** Owner, 2026-12-25: the Ring took too much space, painted names were hidden by furniture, Demolish should stand out, and the typeface should set the game apart without looking odd. The typeface and the floors' looks are Claude's proposal.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) sections 3, 4 and 8, [bible/art-and-audio.md](bible/art-and-audio.md)

## 2026-12-26 — The Gate on the Ring overlay

- **Decision:** The Gate station takes the Ring overlay: its hall fills the screen; the main key stands on the overlay Ring's top clamp and says where it leads; the destinations are paper photo cards in a row at the bottom right, with the address in glyphs until the Drone has a photo; the team in the field is a paper card at the bottom left. The green CRT, the charge gauge, the seal lamp row and the steel panel go: the Ring's blue arc shows the charge and marks what the dial needs. The console of the open wormhole stays as it was.
- **Reason:** Owner, 2026-12-25 and 26: the Ring direction was chosen for every station, and the owner asked to go on with the revamp. The layout follows the mock-up shown to the owner; the glyph cards and the key's second line are Claude's proposal.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) sections 4 and 5

## 2026-12-26 — The Lab on the Ring overlay

- **Decision:** The Lab station takes the Ring overlay: the whole screen is a cork board, projects are pinned paper cards joined by red thread to what they opened, the selected project is a pinned sheet only as tall as what it says, and the benches are paper cards beside the Ring. The steel plate, the dark glass and the tab keys go. A new project shows its time and cost beside its New tag.
- **Reason:** Owner, 2026-12-25 and 26: the Ring direction was chosen for every station, and the owner asked to go on with the revamp. The cork board and the thread are Claude's proposal.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) sections 4 and 9

## 2026-12-26 — The portal console is a 3D panel

- **Decision:** The flat painted console of the portal view becomes a Blender model hung from the hall's camera: worn steel with bronze edges, wings that turn in, picture tubes, a guarded red button in the middle, a launch lever, a microphone key and a charge dial. The parts move and the hall and the wormhole light them. The panel has no printed words; a label floats above a control under the pointer. It stands lower than the old one and leaves the ramp in view.
- **Reason:** Owner, 2026-12-26: the controls should be diegetic and need not be flat; after the first look, no printed labels, less green steel and no clipping at the joints and borders. The panel's layout and the charge dial are Claude's proposal.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4 (Gate, The portal console)

## 2026-12-26 — The Office on the Ring overlay, and the bars are gone

- **Decision:** The Office takes the Ring overlay, the last station to do so. The wood fills the screen under one lamp, the ledger moves to the bottom left corner, the filing cabinet stands below the speed keys, and folders lie straight on the wood with no dark slab behind them. The steel bars, their clock plate, charge cell, gate chip and gate monitor are removed from the game.
- **Reason:** Owner, 2026-12-25 and 26: the Ring direction was chosen for every station, and the owner asked to go on with the revamp. The lamp light and the new places on the desk are Claude's proposal.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) sections 2, 4 and 10

## 2026-12-26 — Address puzzles show their glyphs, and Glyph frequency is cut

- **Decision:** A puzzle's papers always show its glyphs; the player only works out the order. The lintel's four pieces fit edge to edge, the stone disc is read clockwise from a notch in its rim, and the night watchman draws the seven glyphs on two nights instead of singing about them. No paper names a glyph by a picture. Glyph frequency (S04) is gone; a save that names it loads without it. The addresses are unchanged.
- **Reason:** Owner, 2026-12-26, after the second blind playtest: the clues described the old picture glyphs, so the puzzles were outdated and too hard. Glyph frequency mostly made up for that. How each puzzle now gives its order is Claude's proposal, approved by the owner.
- **Bible section:** [content/m15-puzzles.md](content/m15-puzzles.md), [content/research-and-progression.md](content/research-and-progression.md) section 10

## 2026-12-27 — Room workers can join a team, and lose their post

- **Decision:** Someone who works in a room can be picked for a team. The first GO shows who leaves which room, and a second GO sends them. As the team departs they are unassigned, so the room can be staffed again, and they come home without a post. They do not go back to it by themselves yet. This replaces "Room workers stay home" (2026-12-18).
- **Reason:** Owner, 2026-12-27, after the upgrade playtest. The old rule existed because a room stood idle with no way to restaff it; leaving the post for good solves that.
- **Bible section:** [content/m9-expeditions-first.md](content/m9-expeditions-first.md) section 2

## 2026-12-27 — Fixes from the upgrade playtest

- **Decision:** An address that needs more than a full bank holds says "Not enough capacity", and the Ring's arc turns red for it once Gate calibration is done. HOLDING is now FINDS. Failed guesses leave "Where to?" for a list of their own. The dial console has a key that clears the address. Digging, and stopping a dig, ask first. The Lab sheet grows upwards so its keys stay in place. A Harsh average temperature shows the cold or the heat in the loadout before a team has measured the extremes.
- **Reason:** Owner, 2026-12-27: the findings of the playtest were fair and should be fixed. The word FINDS, the list of failed dials, the question before stopping a dig and the rule for the average temperature are Claude's proposals.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) sections 5, 8 and 9, [content/act1-locations.md](content/act1-locations.md) section 3

## 2026-12-27 — Permits cost only time, and three gate projects cost double

- **Decision:** Projects that only let the player build or install something are permits, in a tab of their own in the Lab. They cost no money and need no building or staff; one runs at a time with a queue, beside normal research, at the hours they had before. Ring radio, Instability gauge and Precise scale cost twice as much and take twice as long. The Survey Drone stays Engineering research and comes built: finishing it puts the Drone and its bay in the Gate Room, with nothing to install or remove; a lost Drone is still rebuilt.
- **Reason:** Owner, 2026-12-27, after the upgrade playtest: research that only gave permission to build felt bad, and the three gate projects were too cheap. The Drone was the only thing the player had to open a room to build. Counting add-ons (sentry guns, the Shutter) as permits, one at a time with a queue, and keeping the hours are Claude's proposals.
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) sections 3 and 10, [content/interface-reference.md](content/interface-reference.md) section 9

## 2026-12-27 — A smaller base and cheaper digs

- **Decision:** A level of a new game is 20 × 13 cells instead of 36 × 20, and digging Levels 2, 3 and 4 costs $600k, $1,000k and $1,400k instead of $1,500k, $2,500k and $3,500k. The first Act 1 rooms fill the corridor of Level 1; a second Power Plant then needs Level 2 or a side corridor planned early. Digging takes as long as before. A game already started keeps its level size and pays the new price.
- **Reason:** Owner, 2026-12-27, after the upgrade playtest: the base was too big, so nothing drove the player to dig, and the dig cost too much. The sizes and prices are Claude's proposal.
- **Bible section:** [content/m25-lean-start.md](content/m25-lean-start.md) sections 1, 2 and 5

## 2026-12-27 — Research points, and the Spine opens one project

- **Decision:** Research work is shown in points instead of hours, and each research building shows the points an hour it puts out now, down to 0 while its staff rest. One hour of a standard crew is 60 points, so nothing takes longer or shorter than before. Permits still show hours, since they go by the clock. The study of the Spine opens only What the Ring remembers. Wormhole stabiliser follows Precise scale; Power profiling follows Gate calibration and becomes tier 2 ($500k, 2,160 points).
- **Reason:** Owner, 2026-12-27: the listed hours did not match the time research took, mainly because of the night, and one artefact should open one project. Which project stays with the Spine, where the other two go, the scale of 60 and the new price of Power profiling are Claude's proposals; the price went up because the project no longer waits for a trip to HOLLOW.
- **Bible section:** [content/research-and-progression.md](content/research-and-progression.md) sections 3 and 10, [content/interface-reference.md](content/interface-reference.md) section 9

## 2026-12-28 — The event horizon is water, and opens in view

- **Decision:** The horizon opens, in picture and sound, once the dialing screen has gone; until then the Ring shows its eight locked seals. The surface is lit water with depth. It closes in from the rim, throws out a column of white water on the sound's bang, and drains into the centre on a close. People stepping in and the Drone send real waves over it. The Drone's splash lasts 0.8 s instead of 0.45 s so its waves are seen. The pulsing ring drawn over the open horizon in the hall is gone; the glow round the rim stays.
- **Reason:** Owner, 2026-12-28: the opening played behind the dialing screen, and the surface and its ripples looked flat. The order and times of the opening and the close and the longer splash are Claude's proposals.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) section 7

## 2026-12-28 — Teams call while the portal is open, a health tracker, night work and a split Bank array

- **Decision:** A field day's event happens during the day instead of at its end. While the base holds the portal open to a team and has the Ring radio, the event comes after 30 minutes, and if it goes wrong the leader calls before anyone is hurt: wait it out, leave it or come home. With the portal closed it strikes at a hidden hour as before. The new Health tracker (Science, $300k, 24 hours, after Ring radio) shows the condition of a team away with the portal closed and warns when it is cut off; without it, injuries away stay unknown until the base hears from the team. The new Automated instruments (Engineering, $500k, 36 hours) keep a research building at 10 points an hour while its staff rest. Bank array is split: Faster charging gives +50% charge speed for $200k; Bank array then gives +25% and the second Capacitor Bank for $300k. Older saves with Bank array get both.
- **Reason:** Owner, 2026-12-28: keeping the portal open should be more valuable because it means more safety; the Lab should do a little at night; the tracker should work with the portal closed; Bank array was too strong. Before this, trouble could never happen while the portal was open, because a day only ended once it closed. The hidden hour, the 30 minutes, the three answers, hiding injuries without the tracker, and every price and number are Claude's proposals.
- **Bible section:** [content/m3-beyond-the-ring.md](content/m3-beyond-the-ring.md) section 4, [content/research-and-progression.md](content/research-and-progression.md) sections 3 and 10, [content/interface-rethink.md](content/interface-rethink.md) section 4

## 2026-12-28 — Early recruits are weaker and rarer, and HR research improves them

- **Decision:** Nobody on the first list is above skill 2: each profession offers a skill 2 and a skill 1. One candidate arrives every 3 days instead of two a day, with skill 1, 2 or 3 at 55, 35 and 10%. Fast-track I and II bring arrivals every 2 days, then every day. Recruitment drive I and II each add a candidate per arrival and two places on the list. Headhunter network I and II raise new candidates to mostly skill 2 to 4, then mostly 3 to 5.
- **Reason:** Owner, 2026-12-28: some first recruits were too good, and two candidates a day gave no reason to research HR. Fast-track and Headhunter network had set flags that nothing read, so they did nothing until now. The rates and odds are Claude's proposals.
- **Bible section:** [content/m27-daily-rhythm.md](content/m27-daily-rhythm.md) section 3, [content/m26-staff-and-money.md](content/m26-staff-and-money.md) section 2, [content/research-and-progression.md](content/research-and-progression.md) section 10

## 2026-12-28 — A critical injury can kill

- **Decision:** A serious injury away from the base turns critical on a High threat world, or when the person was seriously hurt already. A critical person dies after 24 hours unless they are home by then; home in time, they heal as from a serious injury. A medic on the team prevents it, and so does Field medicine. Without the Ring radio, a team with a critical member comes home by itself when the base opens a portal to its world. The Health tracker shows who is critical and the time left, and raises an alarm. The dead leave the roster when the trip ends.
- **Reason:** Owner, 2026-12-28, choosing among four options: people could only be lost when a whole team was cut off, and the player should get a chance to save the person. Coming home by itself without the radio, healing as from a serious injury and telling the base of a death only through the tracker or at the trip's end are Claude's proposals.
- **Bible section:** [content/m3-beyond-the-ring.md](content/m3-beyond-the-ring.md) section 4

## 2026-12-28 — Someone untrained steps in for a missing profession

- **Decision:** When nobody on the team has the profession of a field check, one of the least hurt members steps in: they roll at skill 0, at least 5%, and a failure hurts them. A specialist keeps at least 10%. The trip's page says who stepped in untrained.
- **Reason:** Owner, 2026-12-28: bringing someone weak should be better than bringing nobody, and even someone of no matching profession should have a low chance. Before, a check with no specialist rolled at skill 0 but hurt nobody, so leaving a profession at home was safer. Who steps in and the 5% are Claude's proposals.
- **Bible section:** [content/m3-beyond-the-ring.md](content/m3-beyond-the-ring.md) section 4

## 2026-12-28 — The Office is a 3D desk with side tabs

- **Decision:** The Office opens on one modelled desk: a banker's lamp, a star globe (locations), a cork board (requests), a red telephone (factions), a small Ring (artefacts), a letter tray (documents), a card box (personnel), a log book, a clipboard (finances), photographs of recent worlds and the candidate files. A thing shows its name on hover and opens its section. Open pages lie on the same desk, blurred, with manila side tabs down the right edge that show a symbol, the name on hover and a count. The 2D desk, its request rail, field report folders and filing cabinet are removed.
- **Reason:** Owner, 2026-12-28, choosing among three ideas drawn over the real scene: idea B (the 3D desk) with idea A's side tabs. The things on the desk and what each stands for are Claude's proposals.
- **Bible section:** [content/interface-reference.md](content/interface-reference.md) section 10

## 2026-12-30 — The Drone's footage shows the open portal

- **Decision:** The Ring in the Drone's live feed and in its photos holds the open wormhole: the same water as in the base's Ring, its eight lamps lit and a blue light on the ground round it, faint under a bright sun. To the thermal camera the water is cold. A team's own ground photos keep the closed Ring, because the portal may be shut while they are out. Saved Drone photos are drawn again.
- **Reason:** Owner, 2026-12-30: the portal is open during a flight, so the footage should show it open. The lit lamps, the light and leaving the ground photos as they were are Claude's proposals.
- **Bible section:** [content/location-record.md](content/location-record.md) section 4 (Step 3)

## 2026-12-30 — Incoming calls play in the portal view, and the Shutter answers them

- **Decision:** Every wormhole dialled into the base takes the player to the portal view with time held. Its eight seals lock over 12 seconds, in which the player may close the Shutter (3 seconds). Our own teams are callers like any other: let in, they walk out and then their report opens; shut out, they wait and call again 6 hours later, their injured one step worse. The Shutter no longer opens for a team's code. The portal console gains the Shutter's lever and an address screen, and the Drone's controls shrink to the right wing. Origin tracing (S06) comes earlier and spells the caller's address; Team signature (S25), much later, says when it is ours. Strangers call from Act 2, not often; in Act 3 hostile calls are more common.
- **Reason:** Owner, 2026-12-30: a returning team should be a moment of tension and a decision, not a report that opens by itself; he chose that a team shut out waits and calls again, and when strangers call. The times, the worsening injuries' steps, raids being stopped at the eighth seal or jamming the Shutter open, what strangers do, their chances, and the two projects' costs are Claude's proposals.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4 (Incoming calls)

## 2026-12-30 — The phone waits while a full screen holds the clock

- **Decision:** The telephone does not ring while a full screen such as the team report holds the clock. The call still waits, and rings once the screen is closed.
- **Reason:** Owner, 2026-12-30: a call triggered by the team's return started ringing behind the mission report, where it could not be answered.
- **Bible section:** [content/m17-sound.md](content/m17-sound.md) section 4

## 2026-12-31 — No cable trays above the corridors

- **Decision:** The trays with two cables along the corridor walls of the 3D base are removed.
- **Reason:** Owner, 2026-12-31: the tubes above the corridors make no sense and can go. They were only decoration and never showed where power goes.
- **Bible section:** [content/base-3d.md](content/base-3d.md) section 3

## 2026-12-31 — The team report is one short screen that shows the odds

- **Decision:** The report opens on one short screen: how the job went and how the team is in one line, the leader's words, why a job was not done and what it takes to go back, each day's check with the chance it had, and what came home. The rest waits behind DETAILS. The chance of each check is saved with its day and shows in the location's history too. The rules of success and failure do not change.
- **Reason:** Owner, 2026-12-31, after the blind playtest: the report should say what the odds and the check were, the failure state was confusing, and there was too much to read at once. In that playtest 12 of 22 trips read "Mission complete" although every field day had gone wrong. The owner chose this layout from mock-ups. It makes an exception to the 2026-12-19 rule of fewer numbers, for checks already rolled.
- **Bible section:** [content/interface-rethink.md](content/interface-rethink.md) section 4

## 2026-12-31 — A team in trouble dials home for a decision

- **Decision:** With the Ring radio and the portal closed, a team whose check fails and would hurt or cut off someone opens its own Ring and calls before the setback lands. The call comes like any other: time holds, the seals lock, and the Shutter may keep it out. Answered, the leader's screen shows the check, its chance and what each of the three answers costs. The team dials once; if the Ring is busy or the call is missed or shut out, it takes its chances.
- **Reason:** Owner, 2026-12-31: he likes the team calling for decisions, but contact must stay possible only through an open portal. He chose "The team dials home" over the other ways to keep that rule. That it dials once, that a shut-out call counts as missed without making injuries worse, and that a team about to be cut off dials too are Claude's proposals.
- **Bible section:** [content/m3-beyond-the-ring.md](content/m3-beyond-the-ring.md) section 4 (Trouble during the day); [content/interface-rethink.md](content/interface-rethink.md) section 4

## 2026-12-31 — Low wall corners are square

- **Decision:** Where two low walls of the 3D base meet, no corner piece is drawn, so the corner is square like the tall ones.
- **Reason:** Owner, 2026-12-31: the rounded corners at the bottom of some rooms do not make sense visually. The kit's low corner piece is a wide curve that stood inside the square corner of the straight walls.
- **Bible section:** [content/base-3d.md](content/base-3d.md) section 3

## 2026-12-31 — Any contact with aliens ends Act 1

- **Decision:** Act 1 ends on the first contact with any alien people: an answered hail, an answered incoming wormhole, or a team of any purpose on the Ushen's world. This replaces the 2026-12-24 rule that only a Contact team face to face counts. The Ushen's knocking becomes a scene that ends with a voice and a word, and the face-to-face meeting still plays once afterwards. The card's picture fits how contact was made.
- **Reason:** Owner, 2026-12-31, after the blind playtest: a radio call or any kind of contact should start Act 2, with a scene. The player had the Ushen's address and heard the knocking, but only a team led by a medic could end the act. The words of the scene and the two new pictures are Claude's proposal.
- **Bible section:** [content/first-contact.md](content/first-contact.md) section 2, [content/act1-locations.md](content/act1-locations.md) section 1

## 2027-01-01 — A new location must be named at the first look

- **Decision:** The player must name a location the first time they see it: at the first team's report or at the first Drone flight's summary, whichever comes first. Time is held, the way out stays shut until there is a name, and a SUGGEST key fills one in. A trip nobody came home from does not ask. The name can still be changed in the folder.
- **Reason:** Owner, 2027-01-01, after the blind playtest ended with nearly every world called "Unnamed location". The owner proposed the first return of a team and left the moment open; the Drone's flight was added because later in Act 1 it is the first look. The SUGGEST key and its names are Claude's proposal, needed for a gamepad.
- **Bible section:** [content/location-record.md](content/location-record.md) section 1

## 2027-01-01 — Portraits move on calls and in the team report

- **Decision:** Whoever is on a call or reports a trip is a filmed 3D face: it blinks, looks about, shows an expression that follows what is said or how the trip went, and its mouth follows the sound of the voice. Four moods are added (worried, sad, surprised, pained). The Committee's liaison is no longer a still, and has a man's voice to match the face.
- **Reason:** Owner, 2027-01-01: animation on the portraits on calls and the mission report, expressions by content, and mouths in time with the voice. Which mood each line has, moving the liaison (a still since 2026-11-15) and the change of voice are Claude's proposal.
- **Bible section:** [content/portraits.md](content/portraits.md) "Moving faces", [content/m17-sound.md](content/m17-sound.md) section 5

## 2027-01-01 — Only a puzzle gives a puzzle's address, and papers use the player's names

- **Decision:** No far log lists MILESTONE or STILLWATER any more, as already for LINTEL: each address comes only from its own paper puzzle. SILL's log lists QUARRY, QUARRY's gains CISTERN, and CISTERN's lists ORCHARD and HOLLOW, so the way to HEARTH is as long as before and no puzzle is needed to finish the act. Documents, requests and calls name a location by the player's name for it (the address code until it has one), and the pictures of documents carry no location name.
- **Reason:** Owner, 2027-01-01: some papers still used old location names, and a playtest player was disappointed to solve a puzzle (the stone disc) for an address they already had. STILLWATER had the same flaw through CISTERN's log. The new links between logs are Claude's proposal. Addresses already in a saved game stay.
- **Bible section:** [content/act1-locations.md](content/act1-locations.md) sections 4 and 5, [content/m19-factions-and-log.md](content/m19-factions-and-log.md) section 5

## 2027-01-01 — The soak lets some teams get cut off, and its time budget is 300 s

- **Decision:** When a trip is due, the soak bot dials worlds where a team can be cut off, once the Drone has seen one, and it lets the call of a team about to be cut off ring out. The soak test's time ceiling (`BUDGET_MSEC` in tests/soak/test_soak_year.gd) rises from 200 s to 300 s.
- **Reason:** Since 2026-12-31 a team in trouble dials home, and the bot's answer (wait it out) saved the only team of the year that would have gone missing, so no rescue was tested. The time limit failed by machine, not by game: runs with identical results took 125, 156 and 219 s on GitHub on three nights, and the year takes the same time locally before and after the changes of 2026-12-31. A real slowdown such as the one of mid-December (344 s and more) still fails.
- **Bible section:** [technical-architecture.md#testing-and-tooling](bible/technical-architecture.md#testing-and-tooling)

## 2027-01-01 — The Control Room's analysts run the portal

- **Decision:** The Ring cannot dial without an analyst posted in the Control Room. Each skill point of the analysts there (a Base lean counts one more) makes a dialled wormhole 10% steadier, at most 100%: it stays open that much longer and each passage strains it that much less. The wormhole keeps the steadiness it opened with. The room's card, the person picker and the Personnel folder show what each analyst gives. A new Science project, Seal damping (S26, $800k, 48 hours, after Origin tracing and Iris studies), makes the seals of an incoming call lock in 20 seconds instead of 12.
- **Reason:** Owner, 2027-01-01: since Committee Confidence went (2026-12-12) the analysts there did nothing after the opening mission. No dialing without one, more stability that follows their skill, a clear card and longer calls from the Lab are his. The 10% a point, the 100% limit, analysts on call at night, the injured not counting, steadiness fixed at the dial, and the project's price and place are Claude's proposals.
- **Bible section:** [content/m26-staff-and-money.md](content/m26-staff-and-money.md) section 3, [content/research-and-progression.md](content/research-and-progression.md) section 10, [game-design.md](bible/game-design.md) (Time)
