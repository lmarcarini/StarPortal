class_name PlanTile
extends RefCounted
## What one room tile on the Base plan shows (pure, from the state): its def, name, state
## (&"on", &"off", &"site"), the Ring for the Gate Room, a site's progress and caption, and its
## staff slots with the role letters of the people in them.
## Bible: docs/content/interface-reference.md section 8

var def_id: StringName = &""
var name: String = ""
var state: StringName = &"off"
var gate: bool = false
var progress: float = 0.0
var caption: String = ""
var slots: int = 0
var letters: Array[String] = []
## How many of the letters are people inside the room; the rest are still on the way (dim).
var here: int = 0
## While a person is being placed (STAFF drag): &"ok" when this room takes them, &"no" when
## not, &"" otherwise.
var assign: StringName = &""
## POWER mode: the room's MW tag ("+30 MW", "5 MW") and whether it produces.
var power_view: bool = false
var mw: String = ""
var produces: bool = false
## POWER mode: the MW the room makes or draws (0 for none), shown as batteries.
var mw_value: float = 0.0
## True for a built room with no door: the NO WAY IN lamp (M16-03).
var no_way_in: bool = false


## The tile of [param room] built from [param def] in [param state_now], with [param site]
## (SiteProgress or null).
static func of(room: RoomState, def: RoomDef, state_now: GameState, site: SiteProgress) -> PlanTile:
	var tile: PlanTile = PlanTile.new()
	tile.def_id = room.def_id
	tile.name = TranslationServer.translate(def.name_key).to_upper()
	var plan_state: StringName = BasePlanPainter.state_of(room, def)
	tile.state = {BasePlanPainter.ON: &"on", BasePlanPainter.OFF: &"off"}.get(plan_state, &"site")
	tile.gate = room.def_id == &"room_gate"
	tile.no_way_in = room.is_built() and RoomDoors.has_no_way_in(room)
	if site != null:
		tile.progress = clampf(site.fraction, 0.0, 1.0)
		tile.caption = ProgressText.caption(site).to_upper()
	tile.mw = PowerTrayText.tag(room, def)
	tile.produces = def.power_output_mw > 0.0
	tile.mw_value = def.power_output_mw if tile.produces else maxf(def.power_draw_mw, 0.0)
	tile.slots = def.staff_slots
	if state_now != null:
		var people: Array[PersonState] = RoomCardText.people(state_now, room)
		tile.here = StaffRules.present(state_now, room).size()
		for person: PersonState in people.slice(0, tile.slots):
			tile.letters.append(_letter(person.role))
	return tile


static func _letter(role: StringName) -> String:
	var def: RoleDef = Registry.get_def(role) as RoleDef
	var text: String = String(role) if def == null else TranslationServer.translate(def.name_key)
	return text.left(1).to_upper()
