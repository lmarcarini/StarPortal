class_name ChargeDial
extends ConsoleBay
## The round dial on the portal console: its needle is the stored charge over what the capacitors
## hold, which the open wormhole drinks. Nothing to press; its label gives the numbers.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The charge stored and what the capacitors hold, in MWh.
var stored: float = 0.0
var capacity: float = 0.0


func _init() -> void:
	super()
	state = IconKey.KeyState.UNAVAILABLE
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_HELP


## How full the capacitors are (0 to 1).
func share() -> float:
	return 0.0 if capacity <= 0.0 else clampf(stored / capacity, 0.0, 1.0)


func bay_name() -> String:
	return "RING_CHARGE"


func line() -> String:
	return "%d/%d MWh" % [roundi(stored), roundi(capacity)]
