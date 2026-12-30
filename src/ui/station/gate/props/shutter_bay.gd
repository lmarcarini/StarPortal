class_name ShutterBay
extends ConsoleBay
## The Shutter's lever on the portal console, under the address screen: down to close, up to open,
## between a green lamp (open) and a red one (closed) that blinks while it moves. A blank plate
## closes the place until the Shutter is installed. It moves only while the Ring is dark or a
## caller's seals are still locking.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## True when the Shutter is ordered closed.
var closed: bool = false
## True while the Shutter still moves to where it was ordered.
var moving: bool = false


func bay_name() -> String:
	return "PORTAL_BAY_SHUTTER"
