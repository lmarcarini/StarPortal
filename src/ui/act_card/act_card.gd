class_name ActCard
extends Control
## The card that marks the end of an act (owner, 2026-12-21): full screen over the game, with
## a picture, the act's title, a line on what it changed and one key. It shows on act_completed
## and holds the clock (SimClock hold [constant HOLD]) until CONTINUE or Esc closes it.
## Bible: docs/content/act1-locations.md section 1

## The SimClock hold reason while the card shows.
const HOLD: StringName = &"act_card"
## Width of the text column.
const WIDTH: float = 620.0

## The pictures of Act 1's end, by how first contact was made (tools/portraits/ushen_art.py),
## pixel art. The other acts have none.
const PICTURES: Dictionary[Act1Rules.Contact, Texture2D] = {
	Act1Rules.Contact.FACE_TO_FACE: preload("res://art/portraits/first_contact.png"),
	Act1Rules.Contact.VOICE: preload("res://art/portraits/first_contact_voice.png"),
	Act1Rules.Contact.OTHERS: preload("res://art/portraits/first_contact_others.png"),
}
## Whole-number scale the picture is shown at.
const PICTURE_SCALE: int = 3

var picture := TextureRect.new()
var title := Label.new()
var body := Label.new()
var key := Button.new()

var _holding_clock: bool = false


func _init() -> void:
	name = &"ActCard"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var ground := ColorRect.new()
	ground.color = DialogueScreen.GROUND
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 28)
	centre.add_child(column)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	title.add_theme_font_size_override(&"font_size", 48)
	title.add_theme_color_override(&"font_color", UiPalette.TEXT)
	body.add_theme_font_size_override(&"font_size", 20)
	for label: Label in [title, body]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = WIDTH
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(label)
	key.text = "CONV_CONTINUE"
	key.theme_type_variation = &"KeyButton"
	key.custom_minimum_size = Vector2(320, 44)
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	key.pressed.connect(close)
	column.add_child(key)


func _ready() -> void:
	add_to_group(Wire.COVER_GROUP)


func _enter_tree() -> void:
	EventBus.act_completed.connect(open)


func _exit_tree() -> void:
	EventBus.act_completed.disconnect(open)
	_release()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause_menu"):
		close()
		get_viewport().set_input_as_handled()


## Shows the card of [param act] and holds the clock.
func open(act: int) -> void:
	picture.texture = null
	if act == 1 and SimClock.simulation != null:
		picture.texture = PICTURES[Act1Rules.contact(SimClock.simulation.state)]
	picture.visible = picture.texture != null
	if picture.visible:
		picture.custom_minimum_size = picture.texture.get_size() * PICTURE_SCALE
	title.text = "ACT_CARD_%d_TITLE" % act
	body.text = "ACT_CARD_%d_BODY" % act
	show()
	if not _holding_clock:
		_holding_clock = true
		SimClock.hold(HOLD)
	key.grab_focus.call_deferred()


## Closes the card and lets the clock go on.
func close() -> void:
	hide()
	_release()


func _release() -> void:
	if _holding_clock:
		_holding_clock = false
		SimClock.release(HOLD)
