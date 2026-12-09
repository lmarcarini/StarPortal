class_name EnergyLayer
extends Control
## The energy layer's state over the Base tab's plan (docs/content/m2-base.md section 6): the
## POWER mode's tag text for each room with a power role (`ON 4`, `OFF`, `LOCK 2` for an
## always-on room, `+30` for a plant, `CHG 26` for a bank), the MW a refused switch-on
## needs, and whether a room shows as unpowered. The 3D view draws the tags and the tints
## (M16-19); the Base view turns clicks and (A) into commands.
## Bible: docs/content/m2-base.md sections 3 and 6

var _plan: BasePlan = null
var _state: GameState = null
var _refused_room: StringName = &""
var _refused_mw: float = 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false


## Draws over [param plan] from [param state].
func setup(plan: BasePlan, state: GameState) -> void:
	_plan = plan
	_state = state


## Marks room [param room_id] as refused for needing [param need_mw]; &"" clears the mark.
func mark_refused(room_id: StringName, need_mw: float) -> void:
	_refused_room = room_id
	_refused_mw = need_mw


## Returns the tag drawn on room [param room_id], or "" when it has none.
func tag_of(room_id: StringName) -> String:
	var room: RoomState = _state.base.find_room(room_id)
	var def: RoomDef = null if room == null else _state.room_defs.get(room.def_id)
	if room_id == _refused_room and room_id != &"":
		return tr(&"BASE_POWER_TAG_NEED").format({"mw": PowerText.mw(_refused_mw)})
	return PowerText.tag(_state, room, def)


## True when room [param room_id]'s tag shows it without power: switched off, or its
## switch-on just refused.
func is_unpowered(room_id: StringName) -> bool:
	if room_id == _refused_room and room_id != &"":
		return true
	var room: RoomState = _state.base.find_room(room_id)
	var def: RoomDef = null if room == null else _state.room_defs.get(room.def_id)
	if def == null or PowerRules.is_bank(def) or not PowerRules.has_switch(def):
		return false
	return PowerRules.is_standing(room) and not PowerRules.is_running(room, def)
