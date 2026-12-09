class_name HallDimLayer
extends Control
## The Gate hall's lights follow the Power Plant (M14-01): with no plant running the hall is
## dark, and it brightens when the plant starts. A black wash over the whole station, above the
## plate and the Ring's layers, eased towards its target so a switch does not pop.
## Bible: docs/content/location-record.md section 1

## Wash strength with no plant running.
const DARK: float = 0.6
## Share of the gap closed per second.
const EASE_PER_SECOND: float = 2.5

var _simulation: Simulation = null
var _level: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Reads [param simulation]; the wash snaps to its state.
func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_level = target()
	queue_redraw()


## The wash strength the hall's power state asks for, 0 to DARK.
func target() -> float:
	if _simulation == null:
		return 0.0
	return dim_for(PowerRules.supply_mw(_simulation.state))


## The wash strength for [param supply_mw] of running plants: DARK at none, else 0.
static func dim_for(supply_mw: float) -> float:
	return DARK if supply_mw <= 0.0 else 0.0


## The wash strength now.
func level() -> float:
	return _level


func _process(delta: float) -> void:
	var goal: float = target()
	if is_equal_approx(_level, goal):
		return
	_level = move_toward(_level, goal, DARK * EASE_PER_SECOND * delta)
	queue_redraw()


func _draw() -> void:
	if _level > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, _level))
