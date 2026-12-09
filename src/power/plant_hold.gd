class_name PlantHold
extends RefCounted
## The fresh base's plant waits for the player (M14-01, docs/content/location-record.md
## section 1): GameState.new_game sets FLAG; SwitchRoomCommand clears it when the player switches
## a room on; while it is set, PowerSystem never restarts a plant on its own. No dependencies, so
## GameState can name it in tool scripts.

## Story flag key in GameState.flags.
const FLAG: StringName = &"plants_held"
