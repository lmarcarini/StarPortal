class_name SpeakerDef
extends DefBase
## Someone who speaks in conversations: their name and title, the faction they speak for
## (empty for the player's side) and the PortraitDef that draws them. Lines name a speaker by
## id, so a real portrait later is a content change (docs/content/dialogue-screen.md section 3).
## Read only at runtime.
## Bible: docs/content/dialogue-screen.md sections 3 and 7

## The voices that exist (audio/voice/<voice>/1..10.ogg, made by tools/audio/voices.py).
const VOICES: Array[StringName] = [
	&"human_male",
	&"human_female",
	&"kindred_elder",
	&"kindred_female",
	&"ossar_warden",
	&"ossar_guard",
	&"anteri",
	&"ushen_knock",
]

## Translation key of the name.
@export var name_key: StringName = &""
## Translation key of the title ("Speaker for the Kindred, Mooring"); may be empty.
@export var title_key: StringName = &""
## Id of the FactionDef spoken for; &"" for the player's side.
@export var faction: StringName = &""
## Id of the PortraitDef.
@export var portrait: StringName = &""
## The voice that speaks this speaker's lines (one of [constant VOICES], a folder of phrases
## under audio/voice/); &"" is silent (the player). The team leader's is picked from the
## roster. Design: docs/content/m17-sound.md section 5.
@export var voice: StringName = &""
## Pitch scale of the voice (1.0 is the voice as made); varies one speaker from another.
@export var voice_pitch: float = 1.0


## The portrait and the faction (when set).
func get_references() -> Array[StringName]:
	var found: Array[StringName] = [portrait]
	if not faction.is_empty():
		found.append(faction)
	return found


## A name, a portrait that is a PortraitDef and a faction that is a FactionDef.
func get_content_errors(defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if name_key.is_empty():
		errors.append("needs a name key")
	var drawn: DefBase = defs.get(portrait)
	if drawn != null and not drawn is PortraitDef:
		errors.append("portrait '%s' is not a portrait" % portrait)
	if not voice.is_empty() and not VOICES.has(voice):
		errors.append("unknown voice '%s'" % voice)
	if voice_pitch < 0.5 or voice_pitch > 2.0:
		errors.append("voice_pitch must be between 0.5 and 2.0")
	var owner: DefBase = defs.get(faction)
	if owner != null and not owner is FactionDef:
		errors.append("faction '%s' is not a faction" % faction)
	return errors
