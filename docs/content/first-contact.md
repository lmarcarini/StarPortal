# First contact, the Kindred story and Act 2

Owner, 2026-12-24: the Kindred must not be the first aliens the player meets. They become an
optional side story, and another species takes first contact. The owner chose the direction below:
the **Ushen** first, the **Oru** second, the Kindred as a side story. Names are placeholders until
the owner says otherwise. Section 2 is built; sections 3 to 5 are the plan for the next cards.

## 1. The peoples of Act 2

| | The Ushen (first contact) | The Oru (second) |
| --- | --- | --- |
| **Who they are** | Tenders of the dead worlds. They walk from Ring to Ring lighting lamps and laying flowers for people who are not their own | River and sea traders who travel by Ring and sell to anyone |
| **How they look** | Two metres tall and stooped, with skin like bark, four long fingers and four toes. A cloth covers the mouth whenever a Ring is near | Low, broad and smooth-skinned, never far from water. They wear what they trade |
| **What they want** | The dead left in peace, and quiet Rings | A fair price, and new customers |

The Ushen explain the fresh signs of life Act 1 already holds: the lamp, the flowers, the pruned
trees, the harvested strip and the kept waystation. They also bring a real disagreement, because
the player has been taking things from places they tend. The Kindred join through their side story
(section 3), and the Ossar are the pressure on all of them.

## 2. The first contact scene (built)

HEARTH and SHEAF are Ushen homes. The three ways there are unchanged: the long way, the seven
marks and the caller.

1. **The knock** (`conv_ushen_knock`). A hail gets no voice. Three knocks come, a pause, then three
   more. The player repeats them, knocks five times or only listens. Then a voice speaks for the
   first time and says one word, "Ushen". The player says it back, answers "Earth" or says nothing.
   **This is first contact** (owner, 2026-12-31): the Ushen are met, living people go on the record
   and Act 1 ends when the scene is over. Their name is hidden until they say it. Later hails find
   somebody still waiting (`conv_ushen_waiting`).
2. **The meeting** (`conv_ushen_meeting`). Ten minutes after any team walks through, its
   leader calls over the open wormhole. A tall figure holds out a lit lamp. The player tells the
   leader to take it, to give something back or to step away (flag `ushen_lamp`: `taken`,
   `traded`, `refused`).
3. **The question.** The figure says one word, "Ushen", and draws a column of discs in the dust.
   The player admits having it (only when the Spine is at the base), shows empty hands or asks for
   more (flag `ushen_column`: `admitted`, `denied`, `asked`). It covers its mouth, points at the
   Ring and closes its hand. The meaning is left for Act 2.

The Act 1 card follows whichever of the two came first. Its picture fits how it happened: the team
and the figure, the figure alone at the far Ring after a hail, or only the far Ring when another
people was met first.

- **Rules** (`FirstMeeting`): any team that stands on their world meets them, whatever it was sent
  for and also when it is called home early. The meeting plays once, and also after a hail has
  already ended the act. A Contact trip is still the one that moves a people's attitude. If the wormhole has closed
  before the call, it comes the next time the Ring is open to that world, at the latest when the
  team comes home. The meeting puts living people on the record, so it can be reported.
- **What the choices do later:** the flags are saved for Act 2 and change nothing yet.
- **Art:** the figure is a generated Ushen lampbearer ([portraits.md](portraits.md)). The channel's
  scope and the card's picture come from `tools/portraits/ushen_art.py`. `tools/portraits/first_contact_capture.tscn` takes pictures
  of the scene.

## 3. The Kindred side story (steps 1 and 2 built)

The trail can start in Act 1 but only be finished in Act 2, because the Ushen hold the missing
piece. Until it is built, the Kindred's conversations, requests, gift, research and Loom stay in
the data and cannot be reached in play.

| Step | What the player finds | How it moves forward |
| --- | --- | --- |
| **1. People were taken** | The **Spine** and the research "What the Ring remembers" give the last address our Ring dialed, about 5,000 years ago; its Ring is buried. The first level dug under the base uncovers hundreds of bare human footprints in old salt, all going toward our Ring. In the Waste, an old human writing is cut at HARBOUR, VIGIL and MARKET | An analyst or an Archaeological trip copies the writing. Any one copy starts the research **The old writing** (S22), which gives the same address as the Spine. **Ring breaching** (S23) opens the buried Ring |
| **2. The dead city** (red herring) | BARROW: a human city, burned about 200 years ago. The Committee closes the file | Careful players notice too few graves, empty seed stores and no carts |
| **3. Somebody saw them** | Once the Ushen trust us, they recognise the writing | They name three places where the travellers stopped |
| **4. The trail** | Three abandoned camps, each with a post carved with part of an address | The age of the ashes gives the order. Slower research gives the same answer |
| **5. The refugees** | A few hundred people in a poor camp, hunted by the Ossar as runaway workers | A first Contact trip learns that a patrol is coming, and when |
| **6. The threat** | The player deals with the patrol | A request with a visible deadline, which starts only when the player has met them |
| **7. Friends** | The Kindred become a friendly people, with trade, volunteers and their Loom | Today's Kindred requests, gift and research move here |

The game never lies about step 2: the team reports what it sees and the Committee draws the wrong
conclusion.

**How steps 1 and 2 work:**

- **The footprints** arrive as a photograph (`doc_footprints`) when the player finishes the first new
  level of the base, with the NEW PAPERS card on the Wire. They are not needed for anything.
- **The writing** ends with the same line everywhere: a road, a house and seven small drawings. The
  drawings are the seven glyphs the Spine spells, in order, so a careful player sees that both clues
  point to one place. Every
  route to the Ushen passes one of the three places, except the shortcut of the traveller's marks.
- **The city** (BARROW) has six finds. Any team sees that the city was human and when it burned. An analyst or
  an Archaeological trip reads the names on the graves and sees that the looms were taken away; a
  medic counts the graves; a scientist finds the seed stores empty; an engineer or a soldier misses
  the carts. An engineer or an analyst sees that the Ring was closed after the fire, by somebody
  else. Who closed it is for step 3 (proposal: the Ushen, to hide the travellers from the Ossar).
- **The Committee's call** comes two hours after the player reports the city. The liaison closes the
  file. The player can point out any of the three oddities that were in the report. The file closes
  anyway, and the flag `dead_city_doubted` remembers it for a later step.
- Nothing is timed and nothing is lost by ignoring all of it.

**Dealing with the patrol:** move the refugees to a location the player has surveyed (the richest
option; it needs water, food and mild weather), stand with them with soldiers, or bargain with the
Ossar. If the deadline passes, the camp is raided and the survivors flee; they can be found again
later, fewer and less trusting. The player can hide them from the Committee by not reporting them.

## 4. How Act 2 plays (planned)

Act 1 explores empty places. Act 2 explores peoples.

1. **Learn.** Each people has a file in the Factions folder that starts almost empty: language,
   customs, what they want, what they fear and whom they know. A Contact trip goes with one
   question to answer.
2. **Talk.** Each known fact opens new answers in conversations.
3. **Choose.** Peoples ask for things that pull against each other. The Oru want to trade goods
   found in ruins; the Ushen want those ruins left alone.
4. **Go further.** A friendly people gives the address of a living world, an introduction, goods or
   a warning.

Knowledge decides what the player can say; friendship decides what they will give. Ossar pressure
follows what the player does, not the calendar: a warning after the first friendship, and a demand
once the player deals with a second people or helps the Kindred.

## 5. How Act 2 ends (planned)

**Trigger:** the player is Friendly with two of the three peoples. The Kindred can be one of them
but are never required.

1. **The envoy.** An Ossar envoy comes through our Ring and demands that Earth submit to their rule
   over the Rings.
2. **The answer.** Accept, refuse or play for time. Refusing brings the first raid on the base, and
   friends decide how it goes. Accepting avoids it and costs friendships.
3. **The last line.** "And return the one you have kept." The Committee says there is no prisoner.

Act 2 asked "Who is out there?". Act 3 asks "Who is lying to us at home?" and becomes the planned
Gallow File arc.
