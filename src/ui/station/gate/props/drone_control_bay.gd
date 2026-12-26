class_name DroneControlBay
extends ConsoleBay
## The Drone's controls on the portal console (replaces DRONE): a scope (DroneScopeScreen), three
## lamps and a green launch lever. The Drone flies its sweep by itself (owner, 2026-12-24), and
## rests on its station in the hall (DroneStation3D). Ready, the lamps are green; while the Drone
## is out the lever stays pushed and the lamps blink amber. Blank plates close the place until the
## Survey Drone is researched (E03); then the controls warn in amber that the Drone bay must be
## built, and later that the Drone is lost.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## True while the Drone rests on its station.
var docked: bool = true
## True while the Drone is out.
var out: bool = false
## False until the Gate Room's Drone bay is built.
var built: bool = true
## True while a lost Drone is being rebuilt.
var rebuilding: bool = false


func bay_name() -> String:
	return "PORTAL_BAY_DRONE"


## True when the status is a warning: something must be built before the Drone can fly.
func is_warning() -> bool:
	return not built or not (docked or out or rebuilding)


## The scope's status line (a translation key).
func status_key() -> String:
	if not built:
		return "PORTAL_DRONE_NO_BAY"
	if out:
		return "PORTAL_DRONE_OUT"
	if not docked:
		return "PORTAL_DRONE_REBUILDING" if rebuilding else "PORTAL_DRONE_NONE"
	return "PORTAL_DRONE_READY" if can_act() else "PORTAL_DRONE_STANDBY"
