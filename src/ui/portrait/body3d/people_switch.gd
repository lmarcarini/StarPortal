class_name PeopleSwitch
extends Label
## Trial (2026-12-28): F6 swaps the staff between 3D figures ([StaffBody3D]) and the drawn ones,
## so the two can be judged in the same place and light: the people of the Gate hall, those of
## the base's cut-away, and the large photographs ([PortraitStudio]). A line at the top of each of
## those views says what F6 does. The figures are 3D only while a view with a switch is in the
## tree. Not part of the game: it goes when the owner has chosen.
## Bible: docs/content/portraits.md

const ACTION: StringName = &"debug_toggle_people"
## Everything that has a method use_body(on: bool) and follows the switch, and the switches.
const FOLLOWERS: StringName = &"trial_people"
const SWITCHES: StringName = &"trial_people_switches"

## True while the staff are 3D figures.
static var is_3d: bool = false

static var _open: int = 0


## A switch for one view.
static func make() -> PeopleSwitch:
	var made := PeopleSwitch.new()
	made.name = "PeopleSwitch"
	return made


## A new member of staff as a figure of the level of detail [param detail] ([PersonLook]), or as a
## sprite; the switch changes them later.
static func new_person(detail: String = PersonLook.HALL) -> StaffSprite3D:
	var sprite := StaffSprite3D.new()
	sprite.detail = detail
	sprite.use_body(is_3d)
	sprite.add_to_group(FOLLOWERS)
	return sprite


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override(&"font_size", 16)
	add_theme_color_override(&"font_color", Color(0.8, 0.78, 0.7))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 8.0
	z_index = 5
	add_to_group(SWITCHES)


func _enter_tree() -> void:
	_open += 1
	if _open == 1:
		show_figures(true)
	write()


func _exit_tree() -> void:
	_open -= 1
	if _open == 0:
		is_3d = false


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(ACTION) or not is_visible_in_tree():
		return
	show_figures(not is_3d)
	get_viewport().set_input_as_handled()


## Shows the staff everywhere as 3D figures, or as drawn.
func show_figures(on: bool) -> void:
	is_3d = on
	get_tree().call_group(FOLLOWERS, &"use_body", on)
	get_tree().call_group(SWITCHES, &"write")


## Says what F6 does now.
func write() -> void:
	text = "TRIAL_PEOPLE_3D" if is_3d else "TRIAL_PEOPLE_SPRITES"
