class_name CallFace
extends Control
## The face of whoever is ringing, small and still, for the call key on the Ring overlay: the
## first speaker of the waiting call's conversation, drawn as the dialogue screen draws them.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

var _speaker: StringName = &""
var _renderer: PortraitRenderer = null


func _init() -> void:
	name = &"CallFace"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Shows who calls in [param state]; clears when nobody does.
func show_caller(state: GameState) -> void:
	var speaker: SpeakerDef = caller_of(state)
	var id: StringName = &"" if speaker == null else speaker.id
	if id == _speaker:
		return
	_speaker = id
	if _renderer != null:
		_renderer.queue_free()
		_renderer = null
	if speaker == null:
		return
	var portrait: PortraitDef = state.portrait_defs.get(speaker.portrait)
	_renderer = PortraitRenderer.create(portrait)
	if _renderer == null:
		return
	add_child(_renderer)
	_renderer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_renderer.set_animated(false)


## Whether a face shows.
func has_face() -> bool:
	return _renderer != null


## The speaker of the phone call that waits in [param state], or null.
static func caller_of(state: GameState) -> SpeakerDef:
	var index: int = ContactRules.next_pending(state, &"phone")
	if index < 0:
		return null
	var contact: PendingContact = state.factions.pending[index]
	var talk: ConversationDef = state.conversation_defs.get(contact.conversation)
	if talk == null or talk.speakers().is_empty():
		return null
	return state.speaker_defs.get(talk.speakers()[0])
