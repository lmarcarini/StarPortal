# The location record and how it is filled

Approved design, 2026-11-29 and 30, from the owner's brainstorm, approved on 2026-12-01. It sets out what a location's
record holds, how each field is found, and what each step tells the player about the risks
of going there. It also settles the money from reports and the faction alignment. It is carded as
milestones M11 to M15 (issues #625 to #660).

## 1. Owner decisions so far (2026-11-28 to 30)

- **Opening:** the base starts with the Gate Room, the Control Room, a Quarters and a power
  plant switched off. The Control Room has no beds. Nobody is hired; there is a list of
  candidates. The capacitor bank is built during the opening, not given.
- **The first trip is scripted:** it cannot fail. Its field checks always succeed (the
  success chance is forced to 100%), and it brings back the first addresses.
- **The congratulations call and the field training (2026-12-21):** the liaison's third call
  rings the moment that team is home, with no cooldown. It points out the REPORT key, says what
  each leader's trip is for, and pins four **optional** requests to the request board, $400k
  each (a placeholder), with no deadline, in any order and at any location:

  | Request | Leader | Done when |
  | --- | --- | --- |
  | Know the ground | Soldier | a Survey is home, completed |
  | Samples for the labs | Scientist | a Scientific trip is home, completed |
  | Read the stones | Analyst | an Archaeological trip is home, completed |
  | Bring something home | Engineer | an object was found, and one was brought home |

  Only trips home after the call count, so the scripted one does not. The Medic's Contact has
  none for now (owner).
- **First dial:** a new location gets an empty record with only its address, named
  "Unnamed location". The player can rename it. An alien name, once learned, is shown
  next to the player's name.
- **The first look asks for a name (2027-01-01):** the first time the player sees a location,
  they must name it before going on. That is the first team's report or the first Drone
  flight's summary, whichever comes first. Time is held meanwhile, and a **SUGGEST** key fills
  in a name that fits the biome. A trip nobody came home from does not ask. Worlds left unnamed
  in older saves ask at their next report or flight.
- **Three things to do through an open Ring:** Hail, send the Drone, send a team (or hail the
  team when one is already there).
- **One Drone replaces the pole camera, the canister and the MOTH.** It is a scout: it goes
  through, the player watches its live feed, and its photo goes into the record, so the
  player can judge the biome, threats and hazards and choose who to send. Flights are free and
  take no game time. Upgrades are ways of seeing (thermal vision first), not hidden readings.
  **The Drone can be lost: a small risk at Moderate, a real one at High.** (Owner,
  2026-12-13; the earlier measuring modules are dropped.)
- **No hidden penalty for going blind.** The player may send a team anywhere without a
  Drone flight. Going blind is a risk the player weighs, nothing more: the team faces the
  location's real threats, which the player simply didn't know. The blind penalty
  (M4c-22, including the late first check-in) is removed, and **O11 Survival training is
  retired.**
- **Purposes:** the soldier-led trip becomes **Survey** instead of Military.
  **Scientific stays as its own purpose.** **Contact keeps its name, is led by the Medic
  and is available from the start**, even while there is nobody to meet: an isolated
  community is first approached with healthcare. **Archaeological** (Analyst) is the
  heart of the Stargate feel. There is no terrain mapping beyond the Drone's range.
- **Every profession fills its part of the record** on any trip, whether or not it leads.
  Besides handling threats, each member brings back the information of their field
  (section 4, Step 4). The Analyst handles no threat early on but finds the retrievables,
  which alone can make them worth a place on the team.
- **The Engineer leads Technological** (machinery is theirs).
- **Funding:** the government's funding stays but barely covers the base's expenses;
  reports are what lets the base grow. Report prices are placeholders (section 6), to be
  tuned later.
- **Committee Confidence** feels crunchy but lifeless: removed on 2026-12-12 (noise audit).
- **Faction alignment** (section 7): five steps that mostly do not move for now. Some
  requests move one faction or more. Each faction has its own temperament; more ideas
  later.

## 2. Principles

1. **Every field has a job.** Each field is one of three kinds:
   - **D, decision:** it changes the risk of a trip or which team to send.
   - **V, value:** it pays when reported to the government.
   - **F, flavour:** generated text that makes the place feel real, with no rule behind it.
2. **Four states of knowledge.** These reuse today's confidence levels (none, poor, fair,
   good).

   | State | Today's level | Shown as | Comes from |
   | --- | --- | --- | --- |
   | Unknown | none | "—" | |
   | Estimated | poor | A range or a guess, marked "from photo" | The Drone's photo |
   | Measured | fair | The exact value | A Drone module, or a team member of that field |
   | Confirmed | good | The exact value with its reasons | A team whose purpose covers it, or a threat met in an event |
3. **The photo carries the information.** The record does not label what the camera
   could not know. The picture must show the biome, terrain, weather, plants, animal
   signs, water, structures and where the Ring stands, so the player reads the risks from
   the picture itself. The record adds only the estimates a photo can honestly give.
4. **Sections appear when earned.** The Civilisation section does not exist in a record
   until the first inhabitants are found anywhere. Until then the record says nothing
   about people (not even "none"). The Contact purpose is the one exception: owner
   decision.
5. **Who you send decides what you learn.** A team is chosen for two things at once: the
   threats it can handle and the parts of the record it will fill. This makes the team a
   real choice even on a safe world.
6. **No hidden rules.** Risk comes only from the location's real threats against the
   team's real skills. Knowing less never makes a trip harder; it only makes the player's
   choice less informed.

## 3. Threat categories

Five categories feed the field checks from the start. A sixth, Inhabitants, appears with
the first people. Operational is about logistics and has no check. Each category is led
by one profession, so the team stars, the threat panel and the dice all speak the same
language.

| Category | Covers | Led by | Typical events |
| --- | --- | --- | --- |
| **Environmental** | Cold, heat, terrain, weather, air, gravity | Engineer | Thin ice, loose scree, dust storm, whiteout |
| **Biological** | Microbes, toxins, spores, contagion, toxic plants | Medic | Spore bloom, tainted water, fever |
| **Hostile** | Predators, territorial animals, armed guards | Soldier | Stalkers, stampede, armed watchers |
| **Technological** | Ancient mechanisms, sealed doors, traps, automated systems | Engineer | Buried chamber, sealed door, live mechanism |
| **Anomalous** | Things that don't fit: odd fields, lights, readings | Scientist | False bearings, signal ghost, time slip |
| **Inhabitants** *(appears with the first people)* | Misunderstandings, demands, taboos, tense standoffs | Analyst | Wrong gesture, a toll at the bridge, a sacred site |
| *Operational* | Ring site, distance, day length, gravity, water | (none) | Changes trip length, rescue, charge |

- Each category has a level: **None, Low, Moderate or High.** It is derived from the
  location's hidden facts (section 5).
- An event's difficulty is the event's base plus its category's level. The best person
  of the leading profession rolls; backups add +5% (M10).
- **Team stars are shown per category,** next to the known threat level, on the mission
  sheet. A red lamp shows wherever the known threat is higher than the team's stars.
- **Under the stars, the sheet shows what the team will bring back:** the record sections
  its professions fill (section 4, Step 4), so the player sees both sides of the choice.
- The Engineer leads two categories, and so is the most broadly useful member early on.
  The Analyst leads none until people exist, and is taken for what they find. The Medic
  leads Contact trips but the Analyst leads the Inhabitants checks: the medic opens the
  door, the analyst keeps a tense moment from turning bad.

## 4. Steps of discovery and what each tells the player

### Step 0: Dial and lock
- **Record created:** address, discovery date, "Unnamed location", status *Preliminary*.
- **Operational:** distance (the charge the dial took) is Measured.
- **Tells the player:** only that the place exists and what it costs to reach.

### Step 1: Hail
- Cheap and instant. In the first arc nobody answers, and the record logs "No response".
- **Tells the player:** nothing directly. Later it is how an inhabited world first shows
  itself.

### Step 2: Drone, basic camera (the first research)
The Drone goes through, makes one slow sweep of the site on a live feed, and comes back.
A photo is taken by itself at the best-framed moment of the sweep and goes into the record
as its large visual. The flight is instant in game time and costs nothing (owner,
2026-12-13): it runs while the portal view holds the clock.

Fields Estimated from the photo: location type, climate, terrain, weather (at that
moment), water, plants, animal signs, structures, Ring site, sky.

Every category gets an Estimated range ("Low–Moderate, from photo") built from what is
visible. A category with nothing visible stays Unknown; Anomalous usually stays Unknown.

**Photo cues** (the world picture must draw every one):

| In the photo | Raises | Lowers |
| --- | --- | --- |
| Snow, ice, frost | Environmental (cold, thin ice) | |
| Dunes, cracked earth, heat haze | Environmental (heat, dust) | |
| Cliffs, boulders, broken ground | Environmental (scree, falls) | |
| Flat open ground | | Environmental |
| Dark storm sky, lightning, driven rain or snow | Environmental (weather) | |
| Green, ochre or murky haze | Environmental (air), Biological | |
| Dense forest, jungle, fungus | Biological (spores, toxins), Hostile (cover) | |
| Bare rock, no plants | | Biological, Hostile |
| Animals, tracks, bones, nests | Hostile | |
| Standing water, rivers | Biological (tainted water) | Operational (water supply) |
| Ruins, cut stone, carvings | Technological; historical value; retrievables likely | |
| Odd lights, aurora, shimmer, wrong shadows | Anomalous | |
| Ring on a ledge, half-buried, in water | Operational | |
| Guards at the Ring | Hostile (High, certain) | |
| Giant planet in the sky | (Location type: moon) | |

**Signs of danger** (drawn in the picture, never named and not counted in the estimates; tested in
[threat-reading.md](../playtest/threat-reading.md)):

| In the photo | Means |
| --- | --- |
| Coloured specks over the picture | Radiation; the more specks, the stronger |
| Black, veined rot on the ground with something growing out of it: stalks in a forest, curling fingers on a steppe, thorns in a desert, needles on ice, arching roots in a marsh | Biohazard; the more patches, the worse |
| Drifting pale motes | Spores |
| Yellow gas over pools | Swamp gas |
| Lamps still burning in old stonework | Works that still have power |

**The manual (owner, 2026-12-24):** the Drone's research puts a one-page manual in Documents: where
the bay is, how to fly, and how to read the picture's signs of danger. It names kinds of sign,
never a location. The team leader's advice to get a Drone is in
[interface-rethink.md](interface-rethink.md) section 4. The Drone's result card has a key, "How to
read this", that opens the manual beside the photo. The page stays short enough to need no scrolling.

**Tells the player:** the shape of the danger, and so which professions to bring. The
precise numbers are still unknown.

### Step 3: The Drone's flight and feed (owner, 2026-12-13)

**Purpose:** a scout. The player sends it to see what the place looks like before
deciding who to take. It measures nothing; exact levels come from a team's professions.

**The flight, as seen:**
1. In the portal view the Drone lifts from its bay on the right of the console, flies into
   the event horizon and splashes through.
2. A white flash, then the feed, full screen (over the top bar too). It opens looking out
   from the far-side Ring. The wormhole is open for the whole flight, so whenever the Ring is in
   view, in the feed, its photo and the summary, its water fills it and its lamps are lit.
3. The Drone rises and makes one slow, pre-set sweep across the site (about 12 seconds),
   then comes back through. The only keys are Skip and Return (Esc or B); there is no
   free flight. The photo is taken by itself at the sweep's best-framed moment.
4. Back at the portal view. The record holds the photo and the estimates.

**One camera, one look:** the feed is the world's 3D set (DroneSetSpec, the same set the
team photos use) drawn live at screen resolution with smooth filtering, and the record
photo is a frame of that same feed. The 2D camcorder sketch is gone.

**Impressive and readable, with limits:**
- The set is staged in three planes: the Ring ledge in front, the cues in the middle
  (animals, ruins, water, plants), a skyline behind. The sweep is aimed across the cues so
  each one reads large enough.
- One sun with shadows, a sky gradient and depth fog; filmic tone mapping.
- Motion: a slow drift and a slight rotor wobble; weather, plants and animals move a little.
- A light overlay: thin scanlines, a vignette, REC time, the world's name and a compass
  strip. No grey wash.
- Limits: no free flight, no physics, one sweep template fitted to the set, one photo per
  flight, the existing set pieces only, and a fixed object budget per set.

**A team in the picture** (owner, 2026-12-24): when a team is out on the location, the feed
shows them near the Ring: the same people, in the same clothes, as walked up the ramp. The
leader looks up at the Drone and waves, then works too; one person walks between two places.
The thermal camera shows them as hot as
any living body. The photo of that flight keeps them; a photo drawn anew for the record shows
the empty site.

Each person does something that fits their profession or the mission (owner, 2027-01-01), with
the thing it is done with in their hands or on the ground, and no two the same while there is a
choice:

| Profession | Does |
| --- | --- |
| Soldier | Guards with a rifle, looking about; a second one watches the horizon through binoculars |
| Scientist | Digs up a sample, looks through an instrument on a tripod, reads a tablet |
| Engineer | Types on a laptop on its case, uses the tripod, works in an open tool case |
| Analyst | Takes photos, writes on a clipboard, brushes the dust off a find |
| Medic | Reads a tablet, works in an open medical case, takes a sample |

| Mission | Anybody but a soldier may also |
| --- | --- |
| Survey | Scan the horizon, take photos, look at a landmark and point |
| Scientific | Take a sample, read a tablet |
| Salvage | Work in a tool case or on a laptop |
| Archaeological | Brush a find, take photos |
| Contact | Look at a landmark, take notes |

A leader stays on their feet: on the radio, at a tablet, or their profession's standing work. When
somebody is hurt and a medic is well, the medic kneels beside the worst hurt, who sits; the other
injured, and everybody of a team in trouble, stand and wait. With people shown as drawn instead of
in 3D, they stand.

**Loss:** each flight rolls once, at launch, against the location's real Environmental and
Hostile levels. On a loss the feed cuts to static partway through the sweep, and the photo
taken before the cut is kept.

| Highest of those levels | Loss |
| --- | --- |
| None or Low | none |
| Moderate | about 3% |
| High | about 12% |

- **Loss:** the Drone does not come back. It is rebuilt in the Workshop (time and money).
- **The loss itself tells the player something:** the record gets "Drone lost: cause
  unknown" and the likely category is Estimated one step higher.

**Upgrades are ways of seeing.** Each one adds something to look at on the feed:

| Upgrade | Research | On the feed | In the record |
| --- | --- | --- | --- |
| Thermal camera | E16 (was Long-range flight) | A toggle, off at each flight's start: a thermal palette (navy cold through blue, cyan, green, yellow, orange and red to white hot): scenery cool and varying with its colour and the sun, warm bodies red to white; animals in cover show, and where people live a settlement (warm houses, people) at the edge of the view | Animals and life Fair; Hostile Estimated from animals or guards, Inhabitants from people. The record keeps the plain photo |

Later ideas, not built: night vision (a world at night reads instead of black) and a
long-range lens (the sweep reaches the horizon). The Atmospheric sensor (S03), Sampler arm
(E15), Long-range flight and Field spectrometer (S14) are dropped with their installations;
specimens, close looks and exact levels come from teams.

**Tells the player:** what the place looks like, and so which professions to bring. The
precise numbers are still unknown.

### Step 4: An expedition

No Drone flight is needed first. A team sent without one faces exactly the same threats
as one sent after it; only the player's knowledge differs.

**The first trip of the game** (the one the liaison asks for) is the exception: it is
scripted to succeed. Every field check on it succeeds, whatever the team, and it always
copies the far Ring's log, whatever its purpose. From the second trip on, the rules below
apply in full.

**Every team, whatever its purpose:**
- Confirms each threat category it met in an event, with the reason. You learn a danger
  by facing it, even when the check fails.
- Confirms Operational (it lived there for days).
- Adds a page to the Expedition History and photos from the ground.

**Every member fills their field's part of the record** (owner decision), at least to
Measured, whether or not they lead:

| Profession | Fills, on any trip |
| --- | --- |
| Soldier | Hostile threat; landmarks spotted; Ring site and approaches (Operational) |
| Engineer | Environmental and Technological threats; terrain; whether objects can be moved; whether minerals can be worked |
| Scientist | Climate, atmosphere, temperature extremes; plants and animals; mineral deposits; Anomalous threat; star system |
| Medic | Biological threat; water safety; biological resources (usable plants and organisms) |
| Analyst | **Retrievables:** objects marked recoverable, inscriptions and documents copied, ruins and historical discoveries, hints of addresses |

**The purpose adds depth and one special action.** The leader's field goes to Confirmed,
and the purpose does its own job:

| Purpose (leader) | Takes to Confirmed | Special action |
| --- | --- | --- |
| **Survey** (soldier) | Every threat category, with reasons, even those with no member of its field; landmarks named; Overview | Status *Surveyed* |
| **Scientific** (scientist) | Resources: minerals, water, biological resources; Anomalous; star system | Samples brought home |
| **Salvage** (engineer) | Technological; which minerals can be worked | One recoverable object brought home (artefact) |
| **Archaeological** (analyst) | Historical discoveries, all retrievables | The far Ring's log copied (addresses); inscriptions as documents |
| **Contact** (medic) | Inhabitants confirmed absent or present; Biological | "No inhabitants" is itself a reportable finding; later the first meeting |

So a Survey team of a sergeant and an analyst confirms the threats *and* comes back with
the location's retrievables measured, ready for a later Salvage trip.

**Tells the player:** the real picture, and what to send next. After a Survey a location
is known well enough to plan for; the other purposes and the team's mix decide how much
of the rest is filled.

### Step 5: Analysis at home (light)
Samples and specimens analysed in the labs (the Bio Lab, the Research Lab) turn
"possible deposits" or "unknown organism" into Confirmed resources and scientific value.

## 5. The record, consolidated

Kind: D = decision, V = value, F = flavour. "Found by" gives the earliest step that
gives each state: E = Estimated, M = Measured, C = Confirmed. Professions in brackets fill
the field on any trip (Step 4).

**How the record shows these fields (noise audit, 2026-12-12).** The tables below group the
fields by subject; the record itself groups them by who brings them back. Its sections are
Overview, Threat assessment, then one section per profession (Soldier, Engineer, Scientist,
Medic, Analyst findings), Civilisation once people are found, and Expedition history. Each
profession's section holds the fields of its line of work (RecordText.ROLE_FACTS: what it fills
on a trip, plus what the Drone or a purpose fills in that line; the Ring site sits with the
Soldier, the star system and all of Environment but water with the Scientist, water with the
Medic, the lore findings and "no inhabitants" with the Analyst) and is folded to one line, "3 of
14 known", until opened. A field's state of knowledge is a small dial (empty, a third, two
thirds, full) instead of words; the words and the source are its hover. The Threat assessment
lists only the categories something is known of, then "Unknown threats: N". The mission sheet's
stars do the same, and show whole stars only: a backup's +5% is in the hover, not a half star.

### Overview
| Field | Kind | Found by |
| --- | --- | --- |
| Address | F | Dial (C) |
| Name | F | Player names it; alien name added when learned |
| Location type (planet, moon, outpost, ruins) | F | Photo E; Survey C |
| Star system (shown with the Scientist's findings) | V | Sky photo E ("unidentified star"); (scientist) M; Scientific or lab C |
| Discovery date | F | Dial |
| Classification | F | Derived: Green / Amber / Red from the highest known threat |
| Record status | F | Preliminary → Imaged → Measured → Visited → Surveyed |
| Last updated | F | Any change |
| Visual | D | Drone photos, then team photos |

### Environment
| Field | Kind | Found by | Feeds |
| --- | --- | --- | --- |
| Climate (frozen, arid, temperate, tropical, toxic) | D | Photo E; sensor M; (scientist) M; any team C | Environmental |
| Terrain (flat, broken, mountainous, marsh) | D | Photo E; long-range flight M; (engineer) M; any team C | Environmental |
| Weather (calm, storms, extremes) | D | Photo E (that moment only); any team C | Environmental |
| Atmosphere (breathable, thin, toxic, none) | D | Haze in photo E; sensor M; (scientist) M; any team C | Environmental |
| Temperature (average and extremes) | D | Sensor M (at the Ring); (scientist) or Survey C (extremes) | Environmental |
| Gravity | D | Sensor M; any team C | Environmental, Operational |
| Radiation | D | Sensor M; (scientist) C | Environmental |
| Water | D/V | Photo E; long-range flight M; (medic) M (safety); any team C | Operational, Biological |
| Day/night cycle | F | Any team C | |

### Threat assessment
The categories and Operational (section 3), each with its level, its state of
knowledge and, once Confirmed, the reasons ("thin ice on the lake", "spores in the
undergrowth").

### Discoveries
| Field | Kind | Found by |
| --- | --- | --- |
| Life: plants | V | Photo E; sampler M; (scientist, medic) M; Scientific C |
| Life: animals | D/V | Photo E (if seen); long-range flight M; (scientist, soldier) M; Scientific C |
| Landmarks | D/V | Photo E; long-range flight M (close looks); (soldier) M; Survey C (named) |
| Retrievables (recoverable objects) | V | Close look E; (analyst) M; Archaeological C; Salvage brings one home |
| Inscriptions and documents | V | Close look E; (analyst) copies them; Archaeological C |
| Historical discoveries (ruins, carvings) | V | Photo E; (analyst) M; Archaeological C |
| Alien technology | V | Recovered retrievables, studied at home |
| Inhabitants | D | Hail; Contact C. **The Civilisation section appears only once people are found anywhere**: population, structure, technology, languages, culture, factions, alignment with Earth. |

### Resources and strategic value
| Field | Kind | Found by |
| --- | --- | --- |
| Mineral deposits | V | Sampler hint E; (scientist) M; (engineer) workable; Scientific C |
| Rare materials | V | Spectrometer hint E; Scientific or lab C (a later story hook) |
| Water reserves | V | See Environment |
| Biological resources | V | Sampler M; (medic) M; Scientific and the Bio Lab C |
| Energy potential | V | Spectrometer E; Scientific C |
| Scientific, technological, commercial and strategic value | V | **Derived**, never discovered: summaries of the findings above, shown as the report's worth |

### Expedition history
One entry per trip: date, team number, purpose, leader and members, days, each day's event
with the check (the profession it tested and who rolled) and its outcome, what each member added to the record, injuries, and the
photos. Drone flights (and losses) and hails get one-line entries.

## 6. Money: funding and reports

### Funding
A government stipend of a **fixed $15k a day** (owner decision, 2026-12-09), paid at the
daily settlement. It is set here, at design time, and the game never recalculates it from
the base's costs. Everything is daily: there are no monthly or quarterly reviews.

It runs a minimal portal with a small margin. That minimum, per 30 days:

| Item | $k |
| --- | --- |
| Gate Room | 0 |
| Control Room | 40 |
| Power plant (on) | 150 |
| One capacitor bank | 10 |
| One Quarters (4 beds) | 10 |
| One Research Lab (the Drone is the first research) | 60 |
| One team of four, skill 2 (15 + 5 × 2 = 25 each) | 100 |
| **Total** | **370**, about $12.3k a day |

$15k a day is $450k per 30 days, about $80k above that minimum. Anything beyond it is paid
by reports: a player who builds too much goes past the stipend and lives on reports.
Difficulty scales the stipend (`game-design.md`, difficulty table). Story and other
conditions may later add to it or take from it as separate daily lines.

**Reports must compensate.** The old allocation paid $100k a day at Confidence 50, so the
stipend takes away about $2.55M per 30 days. Report income has to make up that gap for a
player who explores steadily. Balance target: the soak bot, with one team and the Drone,
earns about $2–3M per 30 days from reports over the first 60 days. If it lands well outside
that, scale the price table below, not the stipend.

### Reports
A **Report** button in the record sends every finding that is new, or newly raised in
state, since the last report. Payment arrives at once.

**Placeholder prices** (owner: "something that seems reasonable"; tune in the playtest).
Each finding has a full value. It pays **10% Estimated, 50% Measured, 100% Confirmed**,
and a later report pays only the difference.

| Finding | Full value ($k) |
| --- | --- |
| Each threat category Confirmed (with reasons) | 40 |
| Climate, atmosphere, temperature, gravity, radiation (each) | 30 |
| Terrain, weather, day/night (each) | 20 |
| Star system | 80 |
| Water source | 100 |
| Plant life | 120 |
| Animal life | 180 |
| Landmark | 60 |
| Living people (Contact, or an answered hail) | 500 |
| "No inhabitants" (Contact) | 50 |
| Inscription or document | 120 |
| Historical discovery (ruins, carvings) | 250 |
| Retrievable located | 150 |
| Retrievable recovered (an artefact home) | 400 |
| Address found | 100 |
| Mineral deposit | 200 (+100 when workable) |
| Biological resource | 200 |
| Energy potential | 350 |
| Rare material | 800 |

- **First of its kind:** ×2 for the first location with a given climate, the first ruins,
  the first animals, the first rare material, and so on.
- **Repeats:** each further location with the same kind of finding pays 20% less, down to
  40% of the full value.
- **Scale check:** a well-covered ordinary world (Survey plus one more trip) is worth
  about $1–1.5M across its reports, and a first-of-its-kind world about twice that.
  Against tier-1 research at $100–300k, a Quarters at $150k and a dig at $1.5M, one good
  world pays for a few steps of growth. Drone flights and team trips cost charge and
  time, so the player still weighs which worlds are worth the effort.

## 7. Faction alignment

- **Five steps:** Hostile, Unfriendly, Neutral, Friendly, Allied. The game already has
  these as `FactionRules.Attitude`, derived from a number. The steps become the saved
  value, and the number goes.
- **Mostly static for now** (owner decision). A faction starts at its authored step and
  stays there unless something clear moves it.
- **What moves it:** some **requests**, through their outcome (a request can move one
  faction or several, in either direction), and story choices in conversations. Each move
  is one step, and the wire says so ("The Kindred are now Friendly").
- **Temperament:** each faction has one or more traits that shape how it reacts. These
  are a starting set, with more to come later:

  | Trait | Effect |
  | --- | --- |
  | Antagonist | Never rises above Unfriendly, whatever happens |
  | Territorial | Dislikes teams on its worlds: an uninvited Survey or Salvage there can cost a step |
  | Receptive | A Contact trip to its world can gain a step (once) |
  | Steadfast | Ignores requests' effects; only story choices move it |

- Today's thresholds re-point to steps: research's "Friendly", "Trusted" (becomes
  Friendly) and "Allied", and the incursion trigger at −50 (becomes Hostile).

## 8. A worked example: an ice world

1. **Dial.** "Unnamed location", 4 MW to reach. Nothing else known.
2. **Drone photo.** White flat plain, low grey sky, no plants, no tracks, the Ring on open
   ground, and a broken stone wall half under the snow. The record shows Climate *frozen
   (from photo)*, Terrain *flat*, and Environmental *Low–Moderate*; Biological and
   Hostile *None–Low*; Technological *Low (ruins)*; the rest Unknown. The player reads:
   cold, so bring an engineer, but flat ground, so not too bad. Little life, so a medic
   is optional. The wall may hide something, so an analyst is worth a place.
3. **With the atmospheric sensor.** −38 °C, thin air: Environmental Measured
   **Moderate**. The player now knows that a rank-3 engineer gives about even odds, and
   that a second engineer helps.
4. **Survey team** (Sgt. Okafor leading, two engineers, an analyst). Day 2 brings thin
   ice on a buried lake: the engineers pass. Environmental is Confirmed Moderate with the
   reason "frozen lake under the snow"; every other category is Confirmed too. The
   sergeant names the lake as a landmark. The engineers note that the slab by the wall
   can be moved. The analyst copies a carving and marks a metal shard by the wall as
   recoverable. Status *Surveyed*.
5. **Report.** The frozen climate (first ice world, ×2), the lake (water source), the
   landmark, the confirmed threats, the carving and the shard located: about $800k.
   Next, a Salvage trip brings the shard home, and a Scientific team finds the lake water
   rich in a strange mineral: two more reports.

Had the player skipped the Drone and sent the same team blind, the trip would have gone
exactly the same way; the player just wouldn't have known to bring the engineers.

## 9. What changes in the code (outline)

- `WorldFacts` gains hidden facts: climate, terrain, weather, water, gravity, day length,
  plants, animals, location type, Ring site, anomaly, minerals, rare material, energy.
  `WorldFactRules` derives them; authored worlds set them.
- `WorldReport.Fact` grows to the fields above. `Confidence` keeps its four levels, shown
  as Unknown / Estimated / Measured / Confirmed.
- `WorldScene` and the world picture must draw every photo cue in section 4.
- `ThreatRules` (new) derives the category levels and Operational from the facts. The
  single `WorldDef.Threat` becomes the highest category.
- `FieldEventDef` carries a category instead of a profession. `TeamStars` rows become the
  categories (Engineer covers two), plus the Medic's passive row. The mission sheet adds a
  "brings back" line from the team's professions.
  *Since 2026-12-12 (noise audit): its hover gives one summary line per profession ("Medic:
  water, biohazards and medicines"), and the team report and the record's trip pages say what
  each profession added as a count ("Scientist +7"), not every field.*
- `ExpeditionReturns` / `PurposeReturns`: each member's profession raises its fields
  (`ProfessionReturns`, new), then the purpose raises its own and does its special action.
  Military becomes Survey; Contact stays with the Medic.
- **Scripted first trip:** `ExpeditionState` gains a `scripted` flag, set on the opening's
  trip. `FieldCheck` returns success for it, and its returns always copy the far log.
- The pole camera, the canister and the MOTH merge into one Drone (`MothRules` losses carry
  over, with the table above). E03 becomes Survey Drone. Since 2026-12-13 the Drone has no
  measuring modules: E16 becomes the thermal camera and E17 the relay (cut 2026-12-24).
- The blind-expedition rule is removed (M4c-22's threat step and late first check-in).
  **O11 Survival training is retired** from the research list.
- `WorldsState.WorldStatus` maps to the record statuses.
- Funding becomes the fixed stipend (`BalanceConfig.daily_stipend_k`); reports become the main income (`ReportRules`, new, with
  the price table in `BalanceConfig`). The automatic Confidence causes for the horizon
  record and the survey go.
- `FactionRules`: the attitude step is saved directly; `FactionDef` gains its traits;
  `RequestDef` outcomes can move one or more factions a step. Thresholds re-pointed.

## 10. Open questions

None for this design. Next with the owner: the opening sequence written out step by step
(the liaison's lines, the checklist, the excavation photo), then the cards.
