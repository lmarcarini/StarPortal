class_name CutoffBay
extends ConsoleBay
## The cut-off of the portal console (replaces CLOSE): a big red button under a clear hinged guard,
## in a hazard frame. The guard lifts when the player reaches for it. While the Drone is out
## ([member guarded]) it stays down until a first click arms it; then it stands open, the lamps
## blink, and the next click shuts the wormhole.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## True while something out there needs a first click to lift the guard.
var guarded: bool = false
## True while the guard is up, waiting for the press.
var armed: bool = false


func bay_name() -> String:
	return "PORTAL_BAY_CUTOFF"


## True while the guard stands open.
func is_guard_up() -> bool:
	return armed or (is_lit() and can_act() and not guarded)
