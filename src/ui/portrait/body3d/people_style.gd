class_name PeopleStyle
extends RefCounted
## How the game shows people: as 3D figures and their photographs, or as drawn (the setting
## display/people_3d, "3D PEOPLE" on the Graphics page). Whoever shows a person follows it, so a
## change is seen at once everywhere. Other peoples ([AlienLook]) follow it as the staff do.
## Bible: docs/content/portraits.md ("3D people")

const SETTING: StringName = &"people_3d"
const SIGNAL: StringName = &"setting_changed"
## Everything that has a method use_body(on: bool) and follows the setting.
const FOLLOWERS: StringName = &"people_style"

## Everything that draws a face itself and has to draw it again.
const FACES: StringName = &"people_style_faces"


## True while people are shown in 3D.
static func is_3d() -> bool:
	var settings: Node = _settings()
	return settings != null and settings.call(&"get_bool", &"display", SETTING) == true


## True when [param record]'s portrait is a photograph of the 3D person. Without a renderer (the
## tests) nothing can be photographed.
static func has_photograph(record: Dictionary) -> bool:
	return is_3d() and has_figure(record) and DisplayServer.get_name() != "headless"


## True for a [param record] that there is a 3D person of.
static func has_figure(record: Dictionary) -> bool:
	return is_other(record) or AppearanceRules.VARIANTS.has(record.get("field"))


## True for a [param record] of another people that there is a 3D figure of.
static func is_other(record: Dictionary) -> bool:
	return AlienFigure.has(record) or KindredFigure.has(record)


## Calls [param node]'s use_body whenever the setting changes.
static func follow(node: Node) -> void:
	node.add_to_group(FOLLOWERS)
	var settings: Node = _settings()
	if settings == null or settings.is_connected(SIGNAL, PeopleStyle._on_setting_changed):
		return
	settings.connect(SIGNAL, PeopleStyle._on_setting_changed)


## Lets [param item], which draws faces itself, draw again whenever the setting changes.
static func redraw(item: CanvasItem) -> void:
	if not item.is_in_group(FACES):
		item.add_to_group(FACES)
		follow(item)


## A new member of staff as a figure of the level of detail [param detail] ([PersonLook]), or as a
## sprite; the setting changes them later.
static func new_person(detail: String = PersonLook.HALL) -> StaffSprite3D:
	var sprite := StaffSprite3D.new()
	sprite.detail = detail
	sprite.use_body(is_3d())
	follow(sprite)
	return sprite


## The running scene tree.
static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## The Settings autoload, looked up by path: the content validator loads the hall's scripts without
## any autoload. Null there.
static func _settings() -> Node:
	return tree().root.get_node_or_null(^"Settings")


static func _on_setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section == &"display" and key == SETTING:
		tree().call_group(FOLLOWERS, &"use_body", value)
		tree().call_group(FACES, &"queue_redraw")
