class_name MothText
extends RefCounted
## Pure text of the Drone's flight screen (the MOTH scan screen until M11-05 rebuilds it): the
## world's name, the REC time, the time to landing and the SIGNAL LOST reason. Translates with
## the TranslationServer so it can stay static.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Reason keys of a loss, by the drone_lost reason.
const LOSS_KEYS: Dictionary[StringName, StringName] = {
	&"hazard": &"DRONE_LOST_HAZARD",
	&"wormhole_closed": &"MOTH_LOST_WORMHOLE",
}


## The player's name for [param world_id], else the name the destination cards show (the
## authored world's name, its designation, or "Unknown world").
static func world_name(state: GameState, world_id: StringName) -> String:
	var named: String = state.worlds.name_of(world_id)
	if not named.is_empty():
		return named
	return AddressBookText.name_of_world(world_id, state)


## "REC 00:07": [param minutes] of tape, as hours and minutes.
static func rec(minutes: int) -> String:
	return GateRoomFormat.translate(&"MOTH_REC").format(
		{"time": "%02d:%02d" % [minutes / 60, minutes % 60]}
	)


## "Landing in 3 min".
static func landing_in(minutes: int) -> String:
	return GateRoomFormat.translate(&"DRONE_LANDING_IN").format({"minutes": minutes})


## The reason the Drone was lost.
static func loss_reason(reason: StringName) -> String:
	var key: StringName = LOSS_KEYS.get(reason, &"DRONE_LOST_HAZARD")
	return GateRoomFormat.translate(key)
