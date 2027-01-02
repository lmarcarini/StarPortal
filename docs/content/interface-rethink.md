# Interface rethink

A proposal, not yet a plan. It answers the owner's brief of 2026-11-15: the Gate tab is
boring, busy when the gate is open and cumbersome; the glyph panel is a hunt; actions are
split across tabs (send a team, accept a request); there is too much text everywhere; the
one-line log is a joke; and the whole thing should look like a game, not a slopified
interface. The owner asked for a complete rethink of every screen, the flow of every action
and the look, not bound by what exists.

Nothing here is carded yet; cards follow per phase (section 8). Mock-ups of the new Gate
station are in the interface canvas.

**Owner decisions (2026-11-15):** the redesign and the streamlining are approved; four
stations; dialling a complete known address is the main way to use the gate, and composing
an address glyph by glyph stays as a second way, on its own full-screen alien panel
(section 4); a team can only talk to the base through an open gate, so the old check-in
reports go (section 4); the style is **industrial**, after the owner's second mock-up
(section 7). The owner has no art yet and asked whether pre-rendered 3D is possible;
section 7 answers that.

## 1. What is wrong today

Taken from running the current build and capturing every tab (2026-11-15).

**It reads as an admin tool.** Every screen is dark grey panels, small text and tables.
The Command tab is a ledger; Personnel is a table; Research is boxes of text; the Base
plan is outlines on a grid. More than half of most screens is empty.

**The gate is not the star of its own screen.** The Ring is a flat disc in the middle of a
black rectangle. Nothing is seen going through it: no team, no drone, no arrival.

**Text does the work that pictures and controls should.** Examples on screen now:
"Click a glyph to set the next empty seal, or drag it onto a seal. Click a set seal or a
placed glyph to clear it.", "Pick a room, or (B) on the plan to reach this palette.",
"Place a glyph in each of the seven seals first." The build palette is thirteen text
buttons. Glyphs are 36 small tiles told apart mostly by their name.

**Actions are split across tabs.** Steps as the current design has them (approximate):

| The player wants to | Today | Places visited |
| --- | --- | --- |
| Send a team to a known world | Expeditions: fill the plan sheet, Ready team. Gate Room: open Address Book, load the entry, hold to dial, wait, click the portal, Send team | 2 tabs, about 9 actions |
| See a team come home | Nothing to do: the team already dials home by itself, at no charge. But it is only a line of text; nothing is seen at the gate | none |
| Accept a request made in a conversation | Finish the conversation, Command, Requests, select it, Accept | 2 screens, 4 actions; easy to miss |
| React to "lab idle" | Open the alert, Research, find a project, Start | 2 screens |
| Redial a world | Open Address Book, find the row, load, hold to dial | 4 actions |

**The frame wastes its space.** Save, Load and a debug button sit in the top bar. The log
is one line at the bottom that usually says nothing.

## 2. Principles

1. **Diegetic first, icon second, text last.** A control is a thing in the room when it can
   be (a lever, a key, a lamp, a monitor). Otherwise an icon. Words support: a label of one
   or two words, and a card on hover or hold for anyone who wants the detail. No sentence
   of instruction is ever on screen.
2. **Show it happening.** If something happens in the base, it is seen: teams walk up the
   ramp, crates arrive, the Shutter closes, staff walk to a new room.
3. **Act where you learn.** Whatever tells the player something also lets them act on it:
   a request is accepted in the conversation, an idle lab offers projects in the message
   that reports it.
4. **One verb, one place.** No action needs two screens.
5. **The game remembers.** Last team, last loadout, last destination are the default, so
   repeating something is one action.
6. **Fewer places.** Four stations instead of seven tabs.

## 3. The frame: what is always visible

The frame is thin and physical, bolted around the scene.

| Where | What | Notes |
| --- | --- | --- |
| Top left | Clock and speed | A wall clock with a date flap; three keys: pause, play, fast. (The slow lamp was retired 2026-12-12) |
| Top right | Three gauges: funds, power and charge, Confidence | Needles and bars, one number each. Detail on hover. Click goes to the station that owns it |
| Left edge | **The wire:** the last few events as icon cards | Replaces the log line and the alert list. Each card carries its action buttons (section 6). Cards age out to a stack; the stack opens the full log |
| Bottom left | Four station keys: Gate, Base, Lab, Office | Large icons, lit when current; news comes on the wire, not as a lamp here (owner, 2026-12-24) |
| Bottom right | Gate monitor | A small live picture of the gate, on every station but Gate. Shows dialling, an open wormhole, an incoming one. Click goes to Gate |

Removed from the frame: Save and Load (pause menu), the debug button, the tab titles with
counts, the log strip.

## 4. Four stations

Each station is a place in the base with a fixed camera, drawn as a scene. The scene is
the screen; controls sit on it or on a console along the bottom edge.

| Station | Is | Replaces | Holds |
| --- | --- | --- | --- |
| **Gate** | The control room window onto the Ring | Gate Room, Expeditions, Archive › Worlds | Dialling, destinations, probes, teams out and back, incoming wormholes, the Shutter, holding |
| **Base** | The plan table | Base, Personnel › roster | Dig, build, power, people on the plan, security |
| **Lab** | The research floor | Research, Archive › Artefacts | The tree, the queue, artefact studies |
| **Office** | The director's desk | Command, Personnel › candidates, Archive › Documents and Log | The telephone (factions, the Committee), the in-tray (requests, candidates, new documents), the ledger, the filing cabinet |

### Gate

The scene fills the screen: the Ring at the end of its ramp, seen from the control room,
with the floor, the blast door and the people in it. Everything the player sends or
receives is seen crossing that floor.

**Console along the bottom,** three parts:

- *Destination monitor (left).* The world about to be dialled: its picture from the last
  camera, name, and three or four status icons (probed, surveyed, threat, a team there).
- *Dial (centre).* One large **DIAL** key and the seven seal lamps.
- *Power (right).* The charge needle with the mark this dial needs, the drain while open,
  and the Shutter lever once it is installed.

**Destinations replace the Address Book and the Worlds list.** A rack of cards on the right
wall of the scene, one per known address, each a picture and a name. Click a card and it
is on the destination monitor; press DIAL. Redialling a world is two actions. A card
flipped over is the world's report.

**Composing an address is a second way, on its own screen (owner decision).** Most dials
are a card and the DIAL key. For an address that has to be worked out, **+ NEW ADDRESS**
opens the **alien panel**: a full-screen radial control, not part of the base, with the 36
glyphs as large stone keys in rings around a centre key.

- Glyphs are big, always in the same place, and grouped in sectors, so the hand learns
  where each one is.
- Pressing a key lights it and fills the next of the seven seal lamps across the top;
  pressing a lit key or a lamp clears it, and an eraser key clears them all. The centre key dials.
- A **clue clip** at the side holds one document from the filing cabinet, so the clue and
  the keys are seen together. Pencilled guesses stay, drawn on the lamps.
- Typing a glyph's name still finds it (the key pulses).
- An address dialled once becomes a destination card; the panel is not needed for it
  again.

**With a wormhole open: four things to send, on one rail.** Camera, canister, MOTH and
team appear as four large icons on a rail at the foot of the ramp, greyed when not
available, each showing its own state. A handset appears when someone can be hailed. The
DIAL key becomes **CLOSE**. That is the whole panel: six controls, no list.

**The dial is seen on the device (2026-12).** Whether the address comes from a destination
card or from the alien panel, the panel opens on it and plays the lock sequence while time
stands still: the face dims, the lenses empty, and one seal at a time the address's glyph
flares on the face and lights its lens with a clunk while the sphere swirls (about half a
second each). After the seventh the Ring resolves. On a lock CAIRN's mark settles, light
floods the room and the panel gives way to the portal view. Esc, Enter or (A) skips the sequence.

**A dial that fails is seen on the Ring (owner, 2026-12-31).** Every address dials on the panel in
the same way, also one the Ring has not the charge or the capacity for (nothing is submitted then:
no time passes and nothing is spent). After the seventh seal the panel gives way to the portal
view, where the Ring shows why nothing opened and the plate says it in words: a wrong address, not
enough charge, not enough capacity, or blocked on the other side (`HorizonFailure`,
interface-reference.md section 7). The view then closes by itself, and an address composed on the
panel is back there with the reason on the centre key. Esc, Enter or (A) ends it early.

**The portal view (2026-12, owner design).** While a wormhole is open the camera closes in
on the Ring and the screen shows only what can be done through it: send or hail the team,
the Drone, hail the world (as on the rail, larger), **CLOSE** (the wormhole shuts) and
**LEAVE OPEN** (back to the station, the wormhole still open). A plate at the top names the
world beside a pause lamp (the open time left is not shown, owner 2026-12-21). Time is stopped the whole time
the view is up and returns to the player's mode and speed on leaving. A dial that locks leads
straight into the view. After leaving, the open Ring glows and ripples and a click on it (the
horizon or the Ring's stone) opens the view again. The view closes by itself if the wormhole
closes. The station itself shows no send keys while the wormhole stays open (owner,
2026-12-20): they live only in the portal view, so the open Ring is the one way back to them.

- **Sending the team locks the expedition in.** On GO the team departs in that tick and
  cannot be cut off by the wormhole closing. Whoever is not in the Gate hall appears just
  outside it, at the blast door, and hurries to the ramp; then the whole team walks up into
  the horizon together. The send-off takes no more than about eight seconds, and the view's
  keys wait until it is over. Where each of them steps through, a ripple spreads over the
  horizon, like the Drone's splash, from the moment they touch it (owner, 2026-12-21 and
  2026-12-31; not with reduced motion).
- **A team is only sent with time held (owner, 2026-12-21).** The sheet that sends through the
  open wormhole opens only in this view and goes when it closes. The person picker stands on
  the sheet's left here, where there is room. A team sent any other way (a mission order) brings
  the Gate and this view up as it goes through, from whatever screen the player is on; the keys
  wait, and once the last of the team is through the view closes and the order shuts the gate.

**The portal console (2026-12, owner design, step 1 of 5; a 3D panel since 2026-12-26).** In the
3D hall the portal view's keys give way to a control panel across the bottom of the screen, as
if the player stood at it. It is a Blender model (`tools/gate/build_portal_console.py`,
`PortalConsole3D`) hung from the hall's camera: worn steel with bronze edges, two wings that turn
in, picture tubes on an upright board and controls on a desk below. The middle is open, so the
ramp shows. It rises as the view opens and sinks as it closes. The open wormhole lights it blue,
or red when the far side is guarded. **The panel carries no printed words** (owner, 2026-12-26).
Under the pointer or with focus a control glows and a label floats above it: its name and what a
click does, or why it is off. From left to right:

- **Comms:** a scope (a live trace while there is a carrier), two channel switches with lamps (the
  world, or our team), a speaker and a microphone with a red talk key. It hails the world, or a
  team of ours that is through. It is fitted once the Research Lab has made the **Ring radio**
  (S18, a cheap start project); before that blank plates close its place, and nobody can be hailed.
- **Mission:** a screen (READY, NOT READY with the reason, or TEAM THROUGH) over a big amber key,
  lit while a team can go. It opens the mission sheet.
- **Horizon cut-off:** a big red button in a hazard frame, in the middle, under a clear guard that
  lifts when the player reaches for it. It shuts the wormhole. While the Drone is out the guard
  stays down: the first press lifts it and a second, within three seconds, presses the button.
- **Address screen and Shutter (owner, 2026-12-30):** a screen with the address the Ring is on, one
  cell for each seal, over a big amber lever between a green lamp (open) and a red one (closed). The
  lever closes and opens the Shutter; it stays locked while a wormhole stands in the Ring. A blank
  plate closes its place until the Shutter is installed.
- **Drone control:** on the right wing (half its old width since 2026-12-30), a screen (READY with the Drone from above, or IN FLIGHT with its radar
  sweeping), three lamps and a green lever. The lever launches the Drone from its station in the
  hall and stays pushed while it is out; the Drone flies its sweep by itself, so there are no
  flight sticks (owner, 2026-12-24). Blank plates close the place until the Survey Drone is
  researched (E03). The research brings the bay with the Drone in it (owner, 2026-12-27). The
  controls warn in amber: NO DRONE when the Drone is lost and must be rebuilt (REBUILDING once ordered) (owner,
  2026-12-22).
- **Charge:** a round dial at the right. Its needle is the stored charge over what the capacitors
  hold; the label gives the numbers.

**The instability gauge (owner, 2026-12-23).** A glass jar of purple plasma stands on the panel,
left of the Ring, once the Research Lab has made it (S19, a start project). It shows how unstable the
open wormhole is, in four looks and never a number: calm (a few slow violet threads), restless,
violent, and about to break out (a flickering pink-white storm). Its callout says the same in
words. When a passage brings the wormhole down, the plate at the top reads WORMHOLE COLLAPSING, and
two seconds after the Drone's screen is closed or the last of the team is through the wormhole
closes, though time stands still. Without the gauge the rule is the same; the player just cannot see
it coming. Once anything has gone through, the open time left reads "<0:42": it is only the longest
the wormhole can last.

The mission sheet sits on the right above the console, never over a
bay. LEAVE OPEN is a bare back arrow in the top left corner, and the plate no longer spells
out that time stands still. Keys 1 to 3 still press drone, team and hail. The 2D station keeps
the keys, and the gameplay setting "Portal keys instead of the portal console" brings them
back. Later steps add a recorder upgrade, a console view that opens at any time, and the rail's removal.

**A team in trouble calls (owner, 2026-12-28).** With the Ring radio and the portal left open to a
team, its leader calls on the dialogue screen before the day's trouble hurts anyone
(m3-beyond-the-ring.md section 4, Trouble during the day). The opening follows the leader's temper
and the next sentence names the danger. Over the answers stands the day's check as on the trip report
(who rolls it, the chance, "Going wrong"), and each answer says at its right what it costs.
**Take the risk** (owner, 2027-01-02) names its chance and what a failure would do to this team; a
short notice then tells how it went.

**With the portal closed the team dials home (owner, 2026-12-31).** It opens its own Ring and the call
comes like any other wormhole dialled into the base (Incoming calls, below); let in, the same talk
starts, and its strip says that the team opened its Ring to call.

**Without the Ring radio a rescue needs no hail** (owner, 2026-12-22): a missing team comes
through on its own once the base holds a wormhole open to its world. With the radio it waits to
be hailed, as before.

**The drone station (owner, 2026-12-22).** The Drone's launch station stands in the hall to
the right of the ramp once the Gate Room's Drone bay is built, in the station view and the
portal view; before that the spot is bare. It is a pad on a steel pedestal with hazard edges
and light bars, a charging arm, and a technician's desk beside it (`DroneStation3D`; the model
is made in Blender by `tools/gate/build_drone_station.py`). The Drone rests on the pad, lit
blue. It lifts off from there and flies into the horizon; while it is away the pad is empty
and the lights blink amber. While a lost Drone is being rebuilt the station is dark. It stands
where the right-hand bank of consoles was; both banks are gone.

**Nobody walks through the ramp's guard rails.** A walk between the ramp and the blast door goes
past the end of the rails before it turns, both ways, and between the artefacts that stand in the hall
(`RampSendOff.way_in`).

**Teams are staged here, not on another tab.** Each team is a card by the ramp with its
members' faces and a mission icon. Clicking **team** on the rail opens the mission sheet
in place: mission (three or four icons), how long (a dial), the team (defaults to the last
one). **Go**, and they walk up the ramp and through.

**A mission order does it in one go.** From a closed gate: pick a destination card, press
the team icon on it, confirm the sheet. The base dials, the team goes through, the gate
closes. Three actions instead of nine.

**Teams come home, and it is seen.** A team already dials home by itself at the end of
its mission, at no charge to the base, but today that is a line in the log. Now the Ring
opens as a friendly incoming wormhole, the gate monitor lights on every station, and the
team walks down the ramp. The base does not know it is them until they walk out (Incoming calls,
below; since 2026-12-30 their code no longer opens a closed Shutter). A **debrief card**
follows: what they found, who is hurt, what they carried back.

**Incoming calls (owner, 2026-12-30).** Whoever dials the base, the same thing happens: the klaxon
sounds, the game goes to the portal view and time stands still. The eight seals lock one by one,
1.5 seconds each. Until the last one the player may move the Shutter, which takes 3 seconds to
close; one still closing when the last seal locks is thrown open. Before the Shutter is installed
there is nothing to decide, so the seals lock twice as fast.

| Who dials | The Ring opens | The Shutter is closed |
| --- | --- | --- |
| A team coming home | It walks down the ramp, then its report opens, all with time held | It waits on the far side and calls again 6 hours later; its light injuries turn serious and its serious ones critical. The report says how long it was kept out |
| A team in trouble | Its call starts | It calls again 6 hours later, its injured worse in the same way |
| A team that needs a decision | Its leader's call about trouble starts | The call is missed and the team takes its chances |
| A people | Its conversation starts | The contact is dropped |
| A raid | The warning starts and the Shutter is jammed open | The wave is stopped at once (100 MWh), unless it can breach the Shutter |
| A stranger | Nobody comes, something is thrown in, or a thief comes | It never gets in, and nobody learns what it was |

A wormhole the base opens itself to a waiting team's world lets it through without a call. A call
nobody watches (the view is left) is settled by where the Shutter stands.

**Strangers (owner, 2026-12-30).** In Act 1 only our teams and the peoples met call. From Act 2,
when word of the base has spread, a stranger dials now and then: an 8% chance a day, 8 days apart
at least. Mostly nobody comes through, sometimes a specimen is thrown in, and once in a while it is
a thief (one raider, only at a base with a Shutter). In Act 3 the chance doubles, the gap halves and
most are thieves; the Ossar raid twice as often too. Act 3 is not built yet: the flag `act3_started`
turns this on. Strangers dial from worlds in the Address Book, so a known address alone does not
prove that a call is ours.

**Reading the caller.** The address screen shows "?" in each cell until the Lab has **Origin
tracing** (S06): then each seal shows its glyph and the fifth names the world, if known. The much
later **Team signature** (S25) says at the third seal whether the call is one of our teams; for
one of ours the other seals then hurry. The Log says no more than the base could tell.

**The report is one short screen (owner, 2026-12-31).** From the top:

1. **How it went:** always the job, then the team: "Job done, 2 hurt", "Job not done, nobody hurt",
   "Turned back, nobody hurt". Green means both went well.
2. **The leader's words:** a sentence or two, with the training the team was missing.
3. **Why, when the job was not done:** the day that cost it, or the condition that turned the team
   back and the kit it takes to return.
4. **A row for each field day:** what happened, the check and who rolled it, the chance they had and
   the result. The chance is the one the check was rolled with, kept on the trip's page; pages
   saved before it was kept show none.
5. **What came home,** by name. Pressing one goes to it.

**DETAILS** swaps this for the rest: the dates, each day's story, where each find is, what each
profession added, the team, WORLD REPORT and FINDS. The faces show on the short screen only when no
field day tells how the team is.

**Everything a team brings back is listed (owner, 2026-12-24).** The report has a row for each
thing the return added: an address, a paper, an object, something seen that can still be fetched,
a piece of the world's story, specimens. Each row says what it is and where it is now, and
pressing it goes there (an address is chosen on the Destinations rack). A Salvage trip that only
searched says so, and what to do next. FINDS shows only when a find is in the Gate Room; it closes
the report and opens the finds' screen.

**The leader calls about what matters (owner, 2026-12-24).** When a team brings an object, a paper
or a new address, its leader calls over the open Ring before the report and names them. Nothing
else is worth a call, and the scripted first trip has none: the liaison's own call explains it.

**The second team home asks for a Drone (owner, 2026-12-24).** Once, the leader of the second team
to come home (the first after the scripted trip) calls to say that going in blind is dangerous and
that the Workshop could build a Survey Drone. If that team also found something important, the same
call names it first. There is no such call when the Drone is already researched, being researched
or queued. It is advice, not a request: nothing is tracked and nothing is lost by ignoring it.

**A team can only talk through an open gate (owner decision).** The automatic check-ins
that arrived as messages every 24 hours go: they made no sense with the gate closed.
Instead:

- While the base holds a wormhole open to a world with a team on it, the **hail** icon
  reaches the team: a short status (where they are in the mission, injuries) and the
  orders Carry on, Come home now, or Stay longer.
- **How teams talk (owner, 2026-12-24).** No two teams sound the same. The leader answers with a
  greeting and a line about what matters most where they are: someone hurt, people nearby, a
  dangerous place, ruins, living things, or nothing at all. The words follow the leader's hidden
  temper (`recruitment.md`), in the call for help and the answers to orders too.
- A team in trouble opens the gate from its side and calls: an incoming wormhole with a
  distress conversation. That is how the base hears of trouble before the return.
- A team that neither returns nor calls by its time is **overdue**: a card on the wire,
  and the rescue starts from it.

### Base

The plan stays top-down but becomes a lit model: rooms as small dioramas seen from above
with their furniture and people, not outlines. Build is a tray of room models with a price
tag each, dragged onto the plan. Power is a row of breakers. People are tokens that are
dragged, as now. The roster table goes: clicking a person shows their card; a filter strip
finds people by role. Security keeps its sub-view.

### Lab

The tree stays (it is the right tool for hundreds of projects) but each project is an
icon tile with a progress ring, not a box of text; the detail card appears on selection.
The current project and queue sit on a bench at the bottom as physical trays. Artefacts
being studied are shown on the bench.

### Office

One desk, four objects:

- **The telephone:** factions and the Committee, each a card with a portrait and a
  standing needle. Calls are made and answered here (and from the wire).
- **The in-tray:** everything waiting for a decision, as papers: requests, candidates,
  new documents. Each paper has its own stamp buttons (Accept, Decline, Hire).
- **The ledger:** money as one picture: what comes in and goes out per day as two bars
  with the big items named, and Confidence as a needle with its recent causes as icons.
- **The filing cabinet:** every document, transcript and the full log.

## 5. Flows after the change

| The player wants to | After | Actions |
| --- | --- | --- |
| Send a team to a known world | Destination card, team icon, Go | 3 |
| Accept a request made in a conversation | Pick "Accept" as an answer | 1 |
| React to "lab idle" | Pick a project on the wire card | 1 |
| Redial a world | Destination card, DIAL | 2 |
| Hire a candidate | Stamp on the wire card or in the in-tray | 1 |

## 6. Act where you learn

The wire card for each event carries the action:

| Event | Buttons on the card |
| --- | --- |
| Lab idle (only while a project can start), research finished | The three best next projects as icons, each naming its cost; "tree" |
| Drone lost | Rebuild |
| Candidate arrived | Hire, pass |
| Request offered (outside a conversation) | Accept, decline |
| Artefact arrived | House it (picks the fitting room), study |
| Room finished, still off or short of staff | Switch on, assign (offers the best free people) |
| Team overdue | Start rescue |
| Incoming wormhole, call waiting | Answer, ignore |
| Funds low | Go to the place that fixes it |

**In conversations,** an offer is answered in the conversation: the answers include
Accept and Decline (and "I will think about it", which puts the paper in the in-tray).

## 7. The look

**Style: industrial (owner decision).** After the owner's second mock-up: an underground
hall of concrete and riveted steel, catwalks, hazard stripes, sodium and fluorescent
lamps, wet floor reflections. The interface is part of that world: steel plates with
bolts, stencilled labels, worn paint, a hazard-striped main key, an analogue gauge, a
green CRT for the destination, indicator lamps for the seals. The Ring's blue stays the
one cold bright thing.

Layout taken from that mock-up, which follows the proposal: resources along the top, the
wire top left, the destination and world cards on the right, the team card low on the
left, and one bottom bar holding the four station keys, the destination monitor, the
DIAL/CLOSE key with its seal lamps, the gauge and the Shutter lever. The names stay the
game's own: the Ring, Site CAIRN.

**Since 2026-12-25** the steel bars, the gauge, the CRT and the lamp row give way to the Ring
overlay, station by station: [interface-reference.md](interface-reference.md) section 4.

**Where the pictures come from.** The owner asked whether pre-rendered 3D is possible
instead of painted backdrops, with no dedicated graphics card needed.

- *Pre-rendered 3D and a painted backdrop are the same thing to the game:* a finished
  picture of the room that the game shows. It costs nothing to draw, so any computer runs
  it. The difference is only how the picture was made.
- *Real-time 3D* is also fine on a modern integrated card at this scale. It is not the
  limit either.
- *The limit is who makes the art.* A pre-render needs a modelled, lit 3D scene; so does
  real-time 3D. Neither the owner nor the agents have that today.

So the design does not depend on the source. Each station is a **plate plus live layers**:

- The **plate** is one picture of the empty room (gate idle, nobody in it).
- **Live layers** are drawn by the game over it: the seal lamps, the event horizon and its
  light on the floor, people walking, the Shutter, blinking monitors, arriving crates.
- A small data file per station ties them together: where the Ring's centre and edge are
  in the picture, the path up the ramp, where doors and lamps are.

A plate can then be swapped (a generated image now, a real pre-render or a commissioned
painting later) without touching code. Three sources, in order of how soon they are
available:

| Source | Now? | Quality | Notes |
| --- | --- | --- | --- |
| Generated images, like the owner's mock-ups, made without the interface on them | Yes | Already the look the owner wants | One plate per station; consistency between plates needs care |
| Free 3D kits (industrial and sci-fi sets under open licences) assembled and rendered | Weeks | Consistent, generic | Gives true pre-rendered 3D and matching angles |
| A commissioned 3D scene or painting | Later | Best | Drops in with no code change |

Until a plate exists, a placeholder plate drawn in code stands in, so work is not blocked.

**The interface hardware** (plates, bolts, keys, lamps, the gauge, hazard stripes) is made
as small textures generated by script and nine-sliced, so it does not wait for art either.

Text rules: labels of one or two words in the stencil face; numbers only on gauges and
monitors; body text only in documents, conversations and hover cards.

## 8. Phases

Each phase is playable on its own. Cards are written per phase once the direction is set.

1. **Gate** (milestone M4.9): the plate and live layers, the console, destinations, the
   alien panel, the send rail, team staging and mission orders, talking through an open
   gate, teams seen coming home with a debrief.
2. **Frame:** clock, gauges, the wire with actions, station keys, gate monitor; requests
   answered in conversations.
3. **Base:** lit plan, build tray, breakers, people cards.
4. **Lab and Office.**
5. **Text purge:** every remaining sentence on screen is cut, shortened or moved to a
   hover card.

## 9. Owner decisions

Settled on 2026-11-15 and 16: four stations; direct dialling first, the alien panel for
composing; talk only through an open gate (hail the team while a wormhole is open to their
world; a team in trouble dials in and calls; neither return nor call means overdue);
industrial style; plate plus live layers; the owner generates the plates from
`plate-prompts.md`. The first plate, the Gate hall, is `art/plates/gate_hall.png`
(1672 × 941, supplied 2026-11-16). Phase order: Gate first, then the frame and the wire.
