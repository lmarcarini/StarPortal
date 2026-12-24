# Can a player read the threats from the Drone's picture?

Experiment of 2026-12-24. The question: with two short paragraphs of guidance and the Drone's last
picture (the one with biome, temperature and atmosphere), can someone who does not know the game
tell which threats a location holds?

## The guidance

> Five things can hurt a team out there. Environmental is the place itself: cold, heat, bad air, storms, radiation, steep or loose ground. Biological is what you can catch or breathe in: spores, fouled water, sickly haze. Hostile is anything that can attack: animals or armed guards. Technological is old machinery and traps. Anomalous is anything that does not obey the rules we know.
>
> Environmental danger is worst where the readings are extreme, the ground is steep, or radiation speckles the picture; suits make an airless place milder than it looks. Biological danger grows with damp, crowded life, coloured haze and anything that looks diseased; bare, dry or frozen ground is usually clean. Tracks, bones and nests mean animals, and big ones mean big animals. Stonework means old works: a few stones are a nuisance, a whole complex needs care, and lamps still burning in the stone mean something there is awake. Lights that hang in the air are anomalous. Most places are mildly dangerous in one or two ways; few are severe.

## How it was done

- 48 locations in two sets of 24, each with 8 made by hand and 16 generated.
- The first set was used to find and mend unclear clues. The second was kept aside and read once.
- The readers were AI agents. Each got the guidance and six pictures under neutral names, rated
  the five threats from 0 (none) to 3 (high) and named the one or two that matter most. No agent
  was used twice. In the first set every picture had two readers, in the second one.
- The answers were compared with ThreatRules, the levels the game itself uses.

## Results

| | First set, before | First set, after | Second set, before | Second set, after |
| --- | --- | --- | --- | --- |
| Readings | 48 | 48 | 24 | 24 |
| Named a worst threat | 42 (88%) | 44 (92%) | 21 (88%) | 23 (96%) |
| Moderate or high threats rated so | 50 of 60 | 58 of 60 | 20 of 26 | 24 of 26 |
| Level exactly right | 55% | 60% | 51% | 62% |
| Level right within one step | 95% | 98% | 92% | 98% |

"Before" is the picture on main with a first draft of the guidance, below. "After" is the new
picture with the guidance above.

## What changed in the picture

- New signs: specks for radiation, rot and stalks for biohazard, motes for spores, gas over pools for
  swamp gas, burning lamps for old works with power.
- Mended: heat no longer bends the Ring (it was read as an anomaly), no snow falls without air,
  pools can be seen, the Drone no longer faces a mountainside, and one animal stands in plain sight
  where there are animals.

## Limits

- The guidance changed together with the pictures, so the gain belongs to both.
- The second set is small: two readings more is a good sign, not proof.
- The readers were not fully blind. The tool that ran them passed on a few project notes: that this
  was a game, and the aim of the experiment. They reported seeing no rules or answers.
- They are AI readers. A person may look less closely, or notice other things.
- The spores were made duller after the first set was read, because some readers took them for
  anomalous lights. The first set was not read again after that.

## The biohazard sign, drawn again

The first biohazard sign was a clump of swollen domes; the owner found it lame. It is now black,
red-veined rot on the ground with bent, swollen-tipped stalks. Two new agents read 12 pictures with
the guidance above: all 8 locations with a biohazard were called diseased and rated moderate, and
the one location with no biological threat was rated none. Both agents had been passed the
owner's remark about "sick-look growth", so they knew to expect something of the kind. The scores
in the table are from the first sign.

Each biome then got its own form of it (DroneBlightLook): bent stalks in forests, curling red
fingers on the steppe, forked thorns in deserts, violet needles on ice, and pale arching roots in
marshes. Two more agents read 12 pictures: all 11 infections were noticed. The first desert form had arching
runners that looked like spiders, so it was drawn again; a third agent saw growths, not animals,
in all 4 desert pictures. These three agents also knew the owner's remarks.

## Still hard to read

- Glassfield: its glowing ground looks anomalous, but its real danger is radiation and storms.
- Dense, damp forest looks more infectious than it is.
- A Ring high in the trees does not look like a risk of falling.

## Run it again

Open `tools/drone_guess/capture.tscn` with `GUESS_WORLDS` (location ids, comma separated), `GUESS_OUT`
(a folder for the pictures) and `GUESS_TRUTH` (a file for the true levels).

## First draft of the guidance

> Five things can hurt a team out there. Environmental is the place itself: cold, heat, bad air, storms, steep or loose ground. Biological is what you can catch or breathe in: spores, fouled water, sickly haze. Hostile is anything that can attack: animals or armed guards. Technological is old machinery and traps. Anomalous is anything that does not obey the rules we know.
>
> Environmental danger is worst where the readings are extreme or the ground is rough. Biological danger grows with dense, damp life and coloured haze; bare, dry or frozen ground is usually clean. Tracks, bones and nests mean animals, and big ones mean big animals. Stonework means old works, and the more of it still stands, the likelier that something in it still functions. Lights with no source are anomalous. Most places are mildly dangerous in one or two ways; few are severe.
