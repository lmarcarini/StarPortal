class_name HallPeopleSwitch
extends Label
## Trial (2026-12-28): F6 swaps the Gate hall's staff between 3D figures ([StaffBody3D]) and the
## sprites, so the two can be judged in the same place and light. A line in the corner says which
## one shows. Only the Gate view turns the figures on; the hall on its own keeps the sprites.
## Not part of the game: it goes when the owner has chosen.
## Bible: docs/content/portraits.md

const ACTION: StringName = &"debug_toggle_people"

## True while the hall's people are 3D figures.
static var is_3d: bool = false

var _station: StationScene = null


## A switch for the people of [param station]'s hall.
static func follow(station: StationScene) -> HallPeopleSwitch:
	var made := HallPeopleSwitch.new()
	made.name = "HallPeopleSwitch"
	made._station = station
	return made


## A new member of staff for the hall, as a figure or a sprite.
static func new_person() -> StaffSprite3D:
	var sprite := StaffSprite3D.new()
	sprite.use_body(is_3d)
	return sprite


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override(&"font_size", 16)
	add_theme_color_override(&"font_color", Color(0.8, 0.78, 0.7))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 8.0


func _enter_tree() -> void:
	show_figures(true)


func _exit_tree() -> void:
	is_3d = false


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(ACTION) or not is_visible_in_tree():
		return
	show_figures(not is_3d)
	get_viewport().set_input_as_handled()


## Shows the hall's staff as 3D figures, or as sprites.
func show_figures(on: bool) -> void:
	is_3d = on
	text = "TRIAL_PEOPLE_3D" if on else "TRIAL_PEOPLE_SPRITES"
	var view: Station3D = _station.get_3d() if _station != null else null
	var root: Node = view.get_root() if view != null else null
	var ramp: Node = root.get_node_or_null(^"TeamOnRamp") if root != null else null
	if ramp == null:
		return
	for child: Node in ramp.get_children():
		var sprite := child as StaffSprite3D
		if sprite != null:
			sprite.use_body(on)
