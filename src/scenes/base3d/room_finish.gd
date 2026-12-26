class_name RoomFinish
extends RefCounted
## How each kind of room looks from above: its floor (a pattern in two colours) and the colour of
## its light, so rooms are told apart without a name on them. Muted, worn colours: the furniture
## stays the brightest thing in the room.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

## The floor patterns, in the order room_floor.gdshader knows them.
enum Pattern { SLABS, TILES, CHECKER, PLANKS, TREAD, STUDS, HEX, SOFT }

## Room def id -> finish; a room not listed gets [constant PLAIN]'s look.
const LOOKS: Dictionary[StringName, Array] = {
	&"room_gate": [Pattern.SLABS, Color8(122, 118, 108), Color8(84, 82, 78), Color8(126, 176, 214)],
	&"room_control": [Pattern.SOFT, Color8(58, 78, 98), Color8(44, 60, 78), Color8(84, 158, 232)],
	&"room_power_plant":
	[Pattern.TREAD, Color8(92, 84, 74), Color8(140, 126, 104), Color8(255, 138, 40)],
	&"room_capacitor_bank":
	[Pattern.STUDS, Color8(44, 62, 68), Color8(64, 90, 98), Color8(48, 214, 232)],
	&"room_research_lab":
	[Pattern.TILES, Color8(164, 172, 168), Color8(116, 128, 128), Color8(150, 220, 226)],
	&"room_quarters":
	[Pattern.PLANKS, Color8(138, 94, 56), Color8(88, 56, 34), Color8(255, 186, 104)],
	&"room_infirmary":
	[Pattern.CHECKER, Color8(176, 188, 176), Color8(98, 144, 122), Color8(140, 236, 182)],
	&"room_workshop":
	[Pattern.SLABS, Color8(142, 118, 66), Color8(82, 68, 42), Color8(255, 208, 64)],
	&"room_personnel_office":
	[Pattern.SOFT, Color8(122, 58, 52), Color8(88, 40, 38), Color8(255, 164, 128)],
	&"room_security_post":
	[Pattern.STUDS, Color8(66, 66, 74), Color8(96, 60, 58), Color8(255, 74, 58)],
	&"room_ready_room":
	[Pattern.PLANKS, Color8(96, 104, 66), Color8(64, 72, 46), Color8(206, 220, 112)],
	&"room_artefact_vault":
	[Pattern.HEX, Color8(78, 70, 62), Color8(136, 108, 58), Color8(255, 196, 92)],
	&"room_containment":
	[Pattern.CHECKER, Color8(150, 134, 52), Color8(52, 50, 46), Color8(226, 238, 78)],
	&"room_xenotech_lab":
	[Pattern.HEX, Color8(88, 72, 118), Color8(54, 44, 78), Color8(178, 118, 255)],
	&"room_bio_lab":
	[Pattern.TILES, Color8(112, 146, 88), Color8(70, 96, 58), Color8(156, 236, 92)],
}
## The look of any other room.
const PLAIN: Array = [
	Pattern.SLABS, Color8(130, 122, 108), Color8(96, 90, 80), Color8(255, 220, 170)
]

var pattern: Pattern = Pattern.SLABS
## The floor's two colours.
var first: Color = Color.GRAY
var second: Color = Color.DIM_GRAY
## The colour of the room's light.
var light: Color = Color.WHITE


## The finish of rooms of [param def_id].
static func of(def_id: StringName) -> RoomFinish:
	var look: Array = LOOKS.get(def_id, PLAIN)
	var finish: RoomFinish = RoomFinish.new()
	finish.pattern = look[0]
	finish.first = look[1]
	finish.second = look[2]
	finish.light = look[3]
	return finish
