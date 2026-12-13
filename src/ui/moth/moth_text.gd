class_name MothText
extends RefCounted
## Pure text of the Drone's flight screen: the SIGNAL LOST reason. Translates with
## the TranslationServer so it can stay static.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)

## Reason keys of a loss, by the drone_lost reason.
const LOSS_KEYS: Dictionary[StringName, StringName] = {
	&"hazard": &"DRONE_LOST_HAZARD",
}


## The reason the Drone was lost.
static func loss_reason(reason: StringName) -> String:
	var key: StringName = LOSS_KEYS.get(reason, &"DRONE_LOST_HAZARD")
	return GateRoomFormat.translate(key)
