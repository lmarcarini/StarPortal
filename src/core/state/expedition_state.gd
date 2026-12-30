class_name ExpeditionState
extends RefCounted
## Saved state of one team through the Ring (one entry of ExpeditionsState, M10): its mode (none,
## away, missing), its team number, the trip (purpose, world, Salvage target, leader and up to four
## members), the departure and the field days resolved. M9 (docs/content/m9-expeditions-first.md): a
## team of 1 to 4 people of any roles is sent straight through an open gate, with no plan
## beforehand; the leader's role sets the purpose (PurposeRules). The seeded generator is the
## &"expedition" stream of RandomState. Each field day leaves one entry in [member day_results]; a
## missed day turns AWAY into MISSING: the rescue window opens at [member missed_tick] and Come
## through waits from [member signal_tick].
## The event of the running day happens during it (FieldTrouble): its result waits in
## [member today] for the day's end, and a setback that has not landed in [member trouble].
## Saved shape: {"mode": "idle" | "away" | "missing", "purpose": PURPOSE_NAMES, "world_id",
## "target_id", "leader_id", "member_ids": [person id] (0 to 4), "departed_tick" (-1 unless
## out), "day_results": ["ok" | "wasted" | "missed"], "recalled" (bool, only while away),
## "missed_tick" and "signal_tick" (-1, or ticks while missing), "number" (team number, 0
## when unnumbered), "loadout": [kit id] (0 to MAX_LOADOUT, empty while idle), ...}.
## Bible: docs/content/m9-expeditions-first.md sections 2, 3 and 9; m10-many-teams.md section 5;
## act1-locations.md section 3 (the loadout)

## IDLE: no team out. AWAY: the team is through the Ring. MISSING: the team is in trouble; the
## rescue window is open.
enum Mode { IDLE, AWAY, MISSING }
## What the team goes to do, set by the leader's role (PurposeRules). SURVEY was Military
## until M12-02 (saved as "military" before v39).
enum Purpose { NONE, SURVEY, SCIENTIFIC, SALVAGE, ARCHAEOLOGICAL, CONTACT }

## Saved names of the modes, indexed by Mode value.
const MODE_NAMES: Array[String] = ["idle", "away", "missing"]
## Saved names of the purposes, indexed by Purpose value.
const PURPOSE_NAMES: Array[String] = [
	"none", "survey", "scientific", "salvage", "archaeological", "contact"
]
## Field days of each purpose, indexed by Purpose value.
const PURPOSE_DAYS: Array[int] = [0, 1, 2, 1, 2, 1]
## Most people a team can ever have, the leader included (OfficePerks.team_size: four, five with
## Expedition training).
const MAX_TEAM: int = 5
## Field day results: nothing went wrong, the day was wasted (no finding), or the check-in
## that ends it does not come (a field event's worst setback; card M3-11 sets it).
const DAY_OK: String = "ok"
const DAY_WASTED: String = "wasted"
const DAY_MISSED: String = "missed"
const DAY_RESULTS: Array[String] = [DAY_OK, DAY_WASTED, DAY_MISSED]
## Most kits a team can carry: 2, 3 with the Gear rack (act1-locations.md section 3).
const MAX_LOADOUT: int = 3
## Kinds of expedition document.
const DOCUMENT_KINDS: Array[String] = ["survey_report", "object"]

## The current mode.
var mode: Mode = Mode.IDLE
## The team number (T-n), given at departure (ExpeditionsState.take_number); 0 when unnumbered.
var number: int = 0
## The trip's purpose; NONE while IDLE.
var purpose: Purpose = Purpose.NONE
## The world the team went to; &"" while IDLE.
var world_id: StringName = &""
## The target of a Salvage; &"" otherwise (a Salvage with no target searches).
var target_id: StringName = &""
## The leader's person id; &"" while IDLE.
var leader_id: StringName = &""
## The other members' person ids (0 to 3; 4 with Expedition training), in picking order.
var members: Array[StringName] = []
## Tick the team went through; -1 unless AWAY.
var departed_tick: int = -1
## One entry per field day resolved since departure (DAY_RESULTS).
var day_results: Array[String] = []
## True once Recall team turned the next due check-in into the return (AWAY only).
var recalled: bool = false
## Tick of the missed check-in that opened the rescue window; -1 unless MISSING.
var missed_tick: int = -1
## Tick Signal T-1 was given on an open wormhole; -1 when no Signal is waiting.
var signal_tick: int = -1
## Ticks every check-in of the trip comes later: a day per Stay longer order. Optional when
## loading. (The blind run of M4c-22 went with M12-02.)
var delay_ticks: int = 0
## Talk only through an open gate (M4.9-11, format v23): the tick and the field days done when
## the base last heard from the team (departure, a hail or a call); -1 / 0 when never.
var heard_tick: int = -1
var heard_days: int = 0
## The team in trouble is calling (an incoming wormhole waits for the base, or will).
var calling: bool = false
## The team is overdue: not home by its time and no call answered (the alert is posted once).
var overdue: bool = false
## Come home now was ordered on a hail: the team walks through the open wormhole.
var coming_home: bool = false
## The kits the team carries (KitDef ids, developed ones), each at most once; empty while IDLE.
var loadout: Array[StringName] = []
## The scripted first trip to SILL (M14-04, ScriptedTrip): every check succeeds and the far log
## is copied whatever the purpose. Optional when loading.
var scripted: bool = false
## Result of the running day once its event has happened (DAY_RESULTS); "" before. Optional key.
var today: String = ""
## A setback that has not landed yet; null for none. Optional key.
var trouble: HeldTrouble = null
## Members who were injured when the base last heard from the team. Optional key.
var heard_hurt: Array[StringName] = []


## Tick the team calls the Ring next: coming home, or again after a closed Shutter kept it out
## (TeamReturn); -1 when it has no call to make. Optional key.
var call_tick: int = -1
## Times a closed Shutter has kept the team out on this trip. Optional key.
var shut_out: int = 0


## True while the team stands at the far Ring to come home (its call rings, or it will).
func is_at_ring() -> bool:
	return mode == Mode.AWAY and call_tick >= 0


## Field days of the purpose.
func days() -> int:
	return PURPOSE_DAYS[purpose]


## The person ids of the whole team: the leader first, then the members; empty while IDLE.
func member_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if not leader_id.is_empty():
		ids.append(leader_id)
	ids.append_array(members)
	return ids


## True while a team is through the Ring: AWAY or MISSING.
func is_out() -> bool:
	return mode == Mode.AWAY or mode == Mode.MISSING


## The people out of CAIRN: the team while AWAY or MISSING, else none.
func away_ids() -> Array[StringName]:
	if not is_out():
		return []
	return member_ids()


## The ticks of every check-in from departure, the return last: one each 24 hours.
func check_in_ticks() -> Array[int]:
	var ticks: Array[int] = []
	if mode != Mode.AWAY:
		return ticks
	for day: int in range(1, days() + 1):
		ticks.append(departed_tick + delay_ticks + day * TimeMath.TICKS_PER_DAY)
	return ticks


## The tick the current field day ends at (its check-in); -1 unless AWAY.
func next_day_end_tick() -> int:
	if mode != Mode.AWAY:
		return -1
	return departed_tick + delay_ticks + (day_results.size() + 1) * TimeMath.TICKS_PER_DAY


## Starts the trip of [param pick] to [param world] for [param trip_purpose]: AWAY from
## [param tick].
func depart(pick: TeamPick, world: StringName, trip_purpose: Purpose, tick: int) -> void:
	mode = Mode.AWAY
	purpose = trip_purpose
	world_id = world
	target_id = pick.target_id if trip_purpose == Purpose.SALVAGE else &""
	leader_id = pick.leader_id
	members = pick.member_ids.duplicate()
	loadout = pick.loadout.duplicate()
	departed_tick = tick


## Drops the trip: back to IDLE, a free slot.
func clear() -> void:
	mode = Mode.IDLE
	number = 0
	purpose = Purpose.NONE
	world_id = &""
	target_id = &""
	leader_id = &""
	members.clear()
	loadout.clear()
	scripted = false
	departed_tick = -1
	day_results.clear()
	recalled = false
	delay_ticks = 0
	missed_tick = -1
	signal_tick = -1
	heard_tick = -1
	heard_days = 0
	calling = false
	overdue = false
	coming_home = false
	today = ""
	trouble = null
	heard_hurt.clear()
	call_tick = -1
	shut_out = 0


## Returns JSON-safe data.
func to_dict() -> Dictionary:
	var member_data: Array[String] = []
	for person_id: StringName in members:
		member_data.append(String(person_id))
	var data: Dictionary = {
		"mode": MODE_NAMES[mode],
		"number": number,
		"purpose": PURPOSE_NAMES[purpose],
		"world_id": String(world_id),
		"target_id": String(target_id),
		"leader_id": String(leader_id),
		"member_ids": member_data,
		"loadout": SaveFields.write_ids(loadout),
		"departed_tick": departed_tick,
		"day_results": day_results.duplicate(),
		"recalled": recalled,
		"missed_tick": missed_tick,
		"signal_tick": signal_tick,
		"delay_ticks": delay_ticks,
		"heard_tick": heard_tick,
		"heard_days": heard_days,
		"calling": calling,
		"overdue": overdue,
		"coming_home": coming_home,
		"scripted": scripted,
	}
	if not today.is_empty():
		data["today"] = today
	if trouble != null:
		data["trouble"] = trouble.to_dict()
	if not heard_hurt.is_empty():
		data["heard_hurt"] = SaveFields.write_ids(heard_hurt)
	if call_tick >= 0:
		data["call_tick"] = call_tick
	if shut_out > 0:
		data["shut_out"] = shut_out
	return data


## Builds the expedition from saved [param data]. Call validate_dict() first.
static func from_dict(data: Dictionary) -> ExpeditionState:
	var expedition := ExpeditionState.new()
	expedition.mode = maxi(0, MODE_NAMES.find(str(data.get("mode", "idle")))) as Mode
	var team_number: int = type_convert(data.get("number", 0), TYPE_INT)
	expedition.number = maxi(0, team_number)
	var purpose_index: int = PURPOSE_NAMES.find(str(data.get("purpose", "none")))
	expedition.purpose = maxi(0, purpose_index) as Purpose
	expedition.world_id = StringName(str(data.get("world_id", "")))
	expedition.target_id = StringName(str(data.get("target_id", "")))
	expedition.leader_id = StringName(str(data.get("leader_id", "")))
	var member_data: Variant = data.get("member_ids", [])
	if member_data is Array:
		var member_list: Array = member_data
		for person_id: Variant in member_list:
			expedition.members.append(StringName(str(person_id)))
	expedition.loadout = SaveFields.read_ids(data.get("loadout"))
	expedition.departed_tick = type_convert(data.get("departed_tick", -1), TYPE_INT)
	var results: Variant = data.get("day_results", [])
	if results is Array:
		var result_list: Array = results
		for result: Variant in result_list:
			expedition.day_results.append(str(result))
	expedition.recalled = data.get("recalled", false) == true
	var delay: int = type_convert(data.get("delay_ticks", 0), TYPE_INT)
	expedition.delay_ticks = maxi(0, delay)
	expedition.missed_tick = type_convert(data.get("missed_tick", -1), TYPE_INT)
	expedition.heard_tick = type_convert(data.get("heard_tick", -1), TYPE_INT)
	expedition.heard_days = type_convert(data.get("heard_days", 0), TYPE_INT)
	expedition.calling = data.get("calling", false) == true
	expedition.overdue = data.get("overdue", false) == true
	expedition.coming_home = data.get("coming_home", false) == true
	expedition.scripted = data.get("scripted", false) == true
	expedition.signal_tick = type_convert(data.get("signal_tick", -1), TYPE_INT)
	expedition.today = str(data.get("today", ""))
	expedition.trouble = HeldTrouble.from_value(data.get("trouble"))
	expedition.call_tick = SaveFields.read_int(data.get("call_tick"), -1)
	expedition.shut_out = SaveFields.read_int(data.get("shut_out"), 0)
	expedition.heard_hurt = SaveFields.read_ids(data.get("heard_hurt", []))
	return expedition


## Errors for saved [param data], empty when valid (ExpeditionSaveChecks).
static func validate_dict(data: Dictionary) -> Array[String]:
	return ExpeditionSaveChecks.errors(data)
