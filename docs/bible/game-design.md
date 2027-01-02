# Game Design

## Core loop

The core loop is: find a document or object, solve the address it hides, dial, probe, send a team, bring back artefacts, documents and new addresses, research, then spend the results. Base, power, money and politics are the pressure around that loop.

*Diagram (see the live design doc): core loop · 6 steps inside the pressure of the base*

Dialing is the one step that spends the scarcest resource, so every other step exists to make a dial worth it.

The player moves between tabs that share one clock, in the order of the loop (interface pass, owner-approved 2026-11-13): Gate Room (F1), Base (F2), Research (F3, available once a Research Lab is built; owner change 2026-11-02), Personnel (F4), Expeditions (F5), Archive (F6) and Command (F7), plus the drone feed (decided 2026-10-26; screen map in docs/content/interface-pass.md section 4). What each covers:

| View | What the player does |
| --- | --- |
| Base | Dig levels, build rooms, share power among rooms, assign staff, defend during incursions |
| Gate Room | Build an address on the dial console, dial, watch the sequence, act through an open wormhole, work the Shutter |
| Analysis | The player's database: documents and objects (and their puzzles), the Worlds database (every world touched and what is known about it), the Codex (factions, people, glyphs, artefacts, contested entries) and the operations log of everything that happened |
| Expeditions | Choose teams and loadouts, watch the drone feed, make field decisions |
| Research | Analyse artefacts, run the tech tree, decide what each technology becomes |
| Command | Budget, Committee, faction relations, requests, news |

A typical in-game day: a Committee request arrives, and a dossier appears because the player first met something the Directorate has a file on. The player works a document's puzzle, charges the capacitors, dials and sends the Drone. A team goes through while research ticks along. Then an unscheduled incoming wormhole forces a decision.

## Time: real time with pause

The simulation runs on a fixed tick of one in-game minute. At 1× a tick lasts one real second, so an in-game day takes 24 real minutes. Speeds are pause, 1×, 3× and 10×, each with its own key on the top bar (the current one lit), and every command works while paused.

Real time earns its place through windows and drains:

- **Open-wormhole drain.** An open connection draws power every minute, so each probe and transit is a race. A lock always drops the clock to 1× so a high speed never burns the window by accident.
- **Maximum open time.** A wormhole closes itself after 60 in-game minutes, longer with good analysts in the Control Room (content/m26-staff-and-money.md section 3). Teams must reach the far Ring and dial home in time.
- **Instability.** An open wormhole also grows unstable, from 0 to 100, and collapses at 100. Its age counts for the share of the maximum open time that has passed. Everything sent through strains it: 15 to 35 for a Drone flight, 8 to 14 for each member of a team, rolled each time and softened by the Control Room's analysts. The strain comes after the passage, so the Drone is always back first (or lost to the world, as before) and a team is always through. A passage can bring the wormhole down even while the portal view holds the clock. A Drone and then a team of four, sent at once, always get through; a second flight or a long wait is the gamble. Sent through nothing, a wormhole closes on its open time as before. Incoming wormholes take no strain.
- **Incoming wormholes.** When someone else dials CAIRN, the klaxon sounds and the game goes to the portal with time held. The Ring's eight seals lock one by one; before the last, the player closes the Shutter or lets the caller in. It may be a team of ours, a people, a stranger or a raid: only the Lab's work tells them apart (content/interface-rethink.md section 4).
- **Check-ins.** Teams report on a schedule. A missed check-in opens a rescue window.
- **Calendar.** Money settles daily; there are no monthly or quarterly reviews.
- **Parallel clocks.** Research, recruitment, construction and faction plans all advance at once, so priorities matter.

Nothing demands reflexes, but events never pause the game. Each event is told once: what needs the player is a card on the Wire, what only informs passes on its news line, and a document arriving shows a short toast. Only full-screen interactions stop the clock: a call or conversation, the expedition report and the pause menu hold time while they are open, and on closing the clock runs again at the speed the player had chosen. An incoming wormhole does not pause either; it waits 30 in-game minutes for an answer at the player's speed (the slow-down to 1× was retired on 2026-12-12). It would only pause if it opened full screen by itself. A setting to pause on chosen events may come later, off by default.

## Resources and economy

Money and power are the two hard limits; faction standing decides what else the player can get.

| Resource | Comes from | Spent on | Edge case |
| --- | --- | --- | --- |
| Budget ($M) | Committee stipend, reports, Halcyon contracts, black funds | Salaries, construction, upkeep, research, purchases | Below zero at three month-ends in a row = bankruptcy |
| Power (MW output, MWh stored) | Generators and reactors; capacitor banks store it | Rooms, research, dialing, the Shutter, defences | A lock and an open wormhole draw only from the capacitors; rooms draw only from output |
| Personnel | Recruitment pipelines, alien volunteers | Staffing rooms and teams | See Personnel below |
| Faction alignment (five steps: Hostile to Allied) | Some requests and story choices, one step at a time | Unlocks trade, gifts and joint operations | Low standing invites incursions |

Funding is the stipend: a fixed $15k a day, enough to run a minimal portal (see the location record section). Growth is paid for by reports. Money is the government's only pressure: Committee Confidence was removed on 2026-12-12. Black funds come from Continuity or covert sales, and each use raises the chance of a scandal. There is no second material currency and no Exposure or morale meter: see "Dropped systems" below.

## Base building and power

The base is a straight top-down plan in the lit-diorama look (concept B, decided 2026-10-31): each level dug under the salt works is a 20 × 13 grid of 3 m cells (36 × 20 before 2026-12-27) with rooms as rectangles, and tabs move between levels. Levels are dug whole. There are no conduits. Power works like FTL: the plants give a fixed output that the player shares among rooms, switching each on or off; what is switched on can never exceed the output. The Ring's energy is separate: capacitor banks store it for dialing and holding a wormhole open, and charge at the rate of the power allocated to them. Digging and building cost money and time, not power. The instrument (A) and drafting-table (C) looks may be used locally, for example on instrument screens and documents. Full layout: docs/content/presentation-and-systems.md. The player grows it downward, and the Ring sits on the deepest original level.

- **Levels.** The base is underground only for now: the game starts lean, with only Level 1, which holds the Ring, the Control Room and one diesel plant; deeper levels, more rooms and more banks are unlocked by research in a Research Lab (decided 2026-11-01; numbers in docs/content/m25-lean-start.md). Each new level costs money, materials and days of excavation. Rooms take rectangles of cells sized by type; lifts and stairs connect levels.
- **Rooms.** Each room has staff slots, a power draw and upkeep. Neighbours give bonuses, such as a lab beside the Archive researching faster.
- **Blast doors.** Every level has them. Their placement decides chokepoints during incursions.

| Room | Purpose |
| --- | --- |
| Gate Room | The Ring and its dialing rig; fixed |
| Control Room | Its analysts run the Ring: none, no dialing; the better they are, the steadier the wormhole. Losing it is fatal |
| Power Plant | Generates power; upgrades through tiers |
| Capacitor Bank | Stores energy for dialing |
| Labs: physics, xenobiology, linguistics, engineering | Research |
| Analysis Centre | Analysts work clues and verify sources |
| Archive | Stores dossiers and artefacts; holds the Codex |
| Workshop | Builds equipment |
| Barracks and Armoury | House and equip soldiers |
| Infirmary | Treats injuries, illness and contamination |
| Quarters and Mess | Housing |
| Containment and Quarantine | Hold dangerous artefacts, prisoners and the exposed |
| Hangar (late) | Vehicles and, later, alien craft |

**Power** is supply against demand, settled every tick. The player shares the plant output among rooms and the capacitor charging, FTL style; there is no shortfall, because nothing can be switched on beyond the output. Dialing needs a full charge in the capacitors before the first seal. The base starts with no capacitors: building the first bank, anywhere near the Gate Room, is the first thing the player does. The console never states what an address will cost until the lock estimator is researched. On a lock the player may push a camera and sampling line through the horizon on a pole (one 5-minute push per lock; the horizon record): the first look at a new world. On a hostile lock the camera can be dragged through and lost. It stays for the whole game; probes from M3 go further, they do not replace it.

Power plants upgrade through tiers: diesel, fission, and the Halvane tap from Arc 4. In an emergency the player can tap the national grid: instant energy, at a price.

## Personnel, military and expeditions

People are the scarcest thing in the base: they take weeks to recruit and clear, and every one can be lost, hurt, or turned.

- **Roles:** scientist (physics, xenobiology or linguistics), engineer, soldier, medic, analyst.
- **Each person has** a name, a role, a skill rated 1 to 5 and injuries.
- **Recruitment** brings candidates to the Personnel Office; each has a cost.
- **Soldiers** are hired like the rest of the staff; vehicles are lent by the Directorate. Security squads defend the base, Threshold teams go off-world, vehicles arrive mid-game. Using them on faction business costs Committee standing.

A Threshold team has four members: a leader, a scientist, a soldier and a specialist. An expedition runs in six steps:

1. **Dial and lock.** The address must be known and the capacitors charged.
2. **Probe.** The Drone reports on the far side (see the Gate spec and the location record below). Sending it is optional.
3. **Plan.** Choose the purpose (Survey, Scientific, Salvage, Archaeological or Contact; see below). Then pick the team, loadout, duration and check-in schedule.
4. **Transit.** The team steps through while the open-wormhole drain runs.
5. **Field.** Events play out on a timeline. Skill checks resolve most; key moments auto-pause for a decision. News arrives only at check-ins.
6. **Return.** The team dials home inside its window, or a rescue is mounted.

### The location record, the Drone and reports

Every dialled address gets a **location record**, filled in step by step (design: [content/location-record.md](content/location-record.md)). A new record holds only the address and the name "Unnamed location", which the player can rename; an alien name, once learned, shows beside it. Each field is a decision (it changes the risk of a trip), a value (it pays when reported) or flavour. A field is Unknown, Estimated (from a photo), Measured or Confirmed, and sections such as Civilisation appear only once earned.

- **Through an open Ring** the player can Hail, send the Drone, or send a team. The first trip is scripted and cannot fail.
- **The Drone** replaces the pole camera, the canister and the MOTH. It is researched first and then upgraded with modules; each module adds what it brings back on every flight. Its main job is the first photo, from which the player judges biome, threats and hazards. It can fail or be lost: a small risk at Moderate threat, a real one at High.
- **No hidden penalty for going blind.** A team may go anywhere without a Drone flight and faces the location's real threats; not knowing them is a risk the player weighs, nothing more.
- **Five purposes:** Survey (soldier-led), Scientific, Salvage, Archaeological (analyst-led, the heart of the Stargate feel) and Contact (medic-led, available from the start). Every profession on the team fills its part of the record whatever the purpose; the Engineer leads Technological.
- **Threat categories:** Environmental, Biological, Hostile, Technological and Anomalous feed field checks from the start; Inhabitants appears with the first people, and Operational (logistics) has no check. Each has a level of None, Low, Moderate or High, led by one profession. Team stars are shown per category against the known level.
- **Kits** fit a whole team for one condition (cold, heat, thin air, radiation, extreme terrain and so on). They are researched in Engineering, developed once, then available to every team, which carries two (three with a Ready Room upgrade). A Harsh condition without its kit adds +1 difficulty; an Extreme one sends the team home at once with nothing lost; a Beyond one only the Drone can visit. From depth 4 of the Waste some places need a kit the player must research first.
- **Reports and stipend.** The government stipend is a fixed $15k a day, set at design time: enough to run a minimal portal (one team, one lab, one bank), and nothing more. Growth is paid for by **reports**: the Report button sends every new or newly raised finding and pays at once (10% Estimated, 50% Measured, 100% Confirmed of each finding's value, with bonuses for firsts and reductions for repeats). Prices are placeholders to tune in playtest.
- **Faction alignment** has five steps (Hostile, Unfriendly, Neutral, Friendly, Allied) that mostly stay put; some requests and story choices move a faction one step, and each faction has temperament traits.
- **The Committee** is a faction with an alignment step like any other; it pays the stipend and calls, but no Confidence meter (removed 2026-12-12).

Results can include artefacts, clues, first contact, injuries and deaths.

## Research, artefacts and transformations

Everything the player finds changes state, and most state changes are choices; this is the transformation engine of the game.

Artefacts are recovered on Salvage trips and studied at home; what becomes of them after that is open (see "Dropped systems"). The tech tree has four branches:

| Branch | Examples |
| --- | --- |
| Gate | Seal telemetry, the Shutter, Ring memory, the domain glyph, the Keystone cradle |
| Power | Fission plant, capacitor lattice, Halvane tap |
| Defence | Body armour, energy weapons, point defence, Shutter reinforcement |
| Life and language | Field medicine, xeno-pathology, translation matrices, Murmur screening |

The same idea, a thing moving through states, runs through the whole game:

| Thing | States |
| --- | --- |
| Clue | Found, read, solved |
| World | Unknown, locked, probed, surveyed, contacted, then allied, hostile or quarantined |
| Person | Recruit, veteran, specialist; injured |
| Base | New levels and rooms; the Ring gains the Shutter, telemetry, a ninth-seal capacitor, the Keystone cradle |
| Faction | Stranger, contact, then ally or enemy; internal splits during its arc |

## Factions, requests and politics

Every faction, the government included, wants something from the player, and helping one usually costs another.

- **Alignment** is one of five saved steps per faction (Hostile, Unfriendly, Neutral, Friendly, Allied); the number underneath is gone. Thresholds unlock trade, gifts and joint operations, or trigger incursions and sabotage.
- **Requests** come from the Directorate, the Committee and every faction. Each has a deadline, a reward, a cost and ripples to other factions. The ripples are shown before the player accepts, but hidden ones exist.
- **Dossiers** are created when the player first meets something the Directorate has a file on, never on request; they are a main source of clues. Each is a written document about a world or a faction: its history, its dangers, what it is good for, sometimes part of an address. A dossier can lie about motives or about what waits on the far side, never about an address; catching a lie gives the player leverage over whoever told it.
- **Contact** is a conversation system (built in M3, deepened into diplomacy in M4). Conversations happen through an open wormhole, over the radio, or during expeditions; each is a set of choices that changes standing and unlocks requests, trade or clues. Early contact is partly untranslated: the linguistics lab and translation research reveal more of what was said, so understanding a people is itself a discovery.

| Example request | From | Reward | Ripple |
| --- | --- | --- | --- |
| Arm a Kindred village against an Ossar patrol | Kindred | Kindred one step up, a clue | Ossar one step down |
| Hand over the first energy weapon for testing | Committee (Sen. Vosk) | Committee standing +1, $40M | Halcyon gets a copy |
| Close the Ring for 30 days during a toll dispute | Ossar | Ossar +15, no incursions for the period | Kindred −10, research delayed |
| Let Continuity interview a returned team alone | Continuity | Black funds | One hidden fact lost |
| Escort a Halvane archivist to a dead world and back | Halvane | A sky chart of a key world | None visible; the Halvane remember broken promises |

## Threats, invasions and failure states

Threats come through the Ring, from inside the base, and from the surface; each failure state has warning signs well before it ends the game.

- **Incursions** come through the Ring. The Shutter stops most of them, until the Ossar learn to breach it in Arc 3.
- **Accidents:** reactor faults, and overloads when dialing nine or ten seals.
- **Contamination** by the Murmur, from Arc 6.

Incursions play out on the base plan in real time. The player assigns squads to levels, seals blast doors, falls back, and protects the Control Room and the Power Plant. Enemies path toward objectives, not toward the nearest soldier.

| Failure | Trigger |
| --- | --- |
| Bankruptcy | Budget below zero at three month-ends in a row |
| Overrun | Enemies hold the Control Room for 30 in-game minutes |
| Destruction | Reactor meltdown, Ring overload, or the self-destruct |
| Takeover | Continuity's coup succeeds in Arc 2 |
| Contagion | A Murmur breach spreads past Quarantine |

Losing a team or an ally hurts but never ends the game. Saving is free by default; an optional Ironman mode keeps one save that updates every in-game day.

## Dropped systems

Dropped by the owner on 2026-12-12 (noise audit item 9). They are not planned; a future card does not build them by default. Some ideas may come back, rethought, if the story needs them (the alien metal, for one).

- **Exposure** (a 0–100 secrecy meter, with a failure at 100 and public opinion after Arc 5).
- **Morale and stress**, per person and per base.
- **Materials**, a second currency in tonnes with delivery delays.
- **Anterite** as a resource in kilograms (the Builders' metal may stay in the lore).
- **Two traits, clearance and hidden loyalty** per person, recruitment pipelines and planted recruits.
- **Outposts** on surveyed worlds, their supply and their raids.
- **Artefact fates** (Weaponise, Declassify, Trade, Seal away) and **Prototype, then Production** for technology.
- **Quarterly Committee reviews** and Confidence costs (Committee Confidence itself was removed the same day).

## Campaign and sandbox

The campaign gives the game its spine; the sandbox elements keep the space between story beats open and replayable.

- **Campaign.** A prologue and seven arcs, detailed in the Lore & Arcs tab. Each arc has goals, a rule change and an exit condition. Arcs begin when milestones are met; the player can linger, but faction clocks keep running.
- **Faction arcs** advance on their own triggers and timers, alongside the main arc. They can collide with it.
- **Procedural worlds** fill the network between authored story worlds. Their addresses come from far Ring logs, which Archaeological expeditions copy (M9), so exploration never runs dry as long as teams go through.
- **Side mysteries** are optional chains of clues with lore and technology rewards.
- **After the ending,** play continues in the same save with the arcs closed.
- **Sandbox mode** is a separate start with arcs switched off, a chosen seed and adjustable rules.

## Difficulty and accessibility

Difficulty changes how forgiving the base is, never how the puzzle works; accessibility makes the whole game playable for more people, and both are designed in from the first build.

**Difficulty** offers three presets plus a slider for every setting. Choosing a slider value turns the preset label to Custom.

| Setting | Analyst (easy) | Director (normal) | Black Budget (hard) |
| --- | --- | --- | --- |
| Stipend ($15k a day) | 130% | 100% | 80% |
| Power and dialing costs | 75% | 100% | 120% |
| Failed-dial energy cost | 5% | 10% | 20% |
| Analyst hints | Frequent | On request | Off |
| Incursion strength | 70% | 100% | 130% |
| Research speed | 125% | 100% | 85% |

The address rule and the address puzzles never change with difficulty.

**Input.** The whole game plays with keyboard and mouse or with a gamepad, and the player can switch at any moment.

- Every action is remappable, with two bindings per action per device.
- Hold or toggle can be chosen for every held action.
- On a gamepad, menus use focus navigation and on-screen prompts follow the last device used.
- The dial console supports click-to-pick and click-to-place as well as dragging.
- Drone piloting has adjustable sensitivity, dead zones and axis inversion.
- Hold-to-confirm durations are adjustable.

**Visual.**

- UI scale from 80% to 150% and a separate text size setting.
- Colour-blind modes; every status also uses a shape or icon.
- A high-contrast UI mode.
- Individual toggles for scanlines, grain, chroma bleed, screen shake and flicker on the drone feed and in cutscenes.
- A reduced-flashing option that softens the event-horizon burst and alarm lights.
- An optional dyslexia-friendly font.

**Audio.**

- Subtitles on by default, with speaker names and an adjustable size and background.
- Captions for important sounds, such as the klaxon and an incoming wormhole.
- A visual cue for every audio alert.
- Separate volume sliders for music, effects, voice and ambience.

**Time and focus.**

- No action requires fast reactions; urgent events auto-pause by default.
- An extra 0.5× speed.
- An objectives journal and glossary tooltips on game terms.
- The tutorial can be replayed from the Codex.
