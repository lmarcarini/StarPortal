class_name DroneSummaryCard
extends PanelContainer
## The card under the photo when a Drone flight ends (DroneScreen's SUMMARY): the outcome, the
## photo's estimates (DroneReadings), the slip that asks for the location's name while it has none
## (NameSlip), and the keys: the manual's and BACK, which stays off until the name is there.
## Bible: docs/content/location-record.md sections 1 and 4 (Step 3)

## The card's width, and its gap from the bottom.
const WIDTH: float = 560.0
const MARGIN: float = 64.0
const HEADLINE_SIZE: int = 22
const LINE_SIZE: int = 18
const BUTTON_FONT: int = 22
## The buttons' least size.
const BUTTON_MIN: Vector2 = Vector2(200, 56)

var _headline := Label.new()
var _lines := VBoxContainer.new()
var _slip := NameSlip.new()
var _back_button := Button.new()


## Builds the card with [param manual_key] beside BACK.
func _init(manual_key: Button) -> void:
	custom_minimum_size = Vector2(WIDTH, 0.0)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	position.y -= MARGIN
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.05, 0.06, 0.07, 0.85)
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(24.0)
	add_theme_stylebox_override(&"panel", panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	_headline.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline.add_theme_font_size_override(&"font_size", HEADLINE_SIZE)
	column.add_child(_headline)
	_lines.add_theme_constant_override(&"separation", 2)
	column.add_child(_lines)
	column.add_child(_slip)
	_slip.leave_changed.connect(func(can: bool) -> void: _back_button.disabled = not can)
	_slip.named.connect(_back_button.grab_focus)
	_back_button.text = &"DRONE_BACK"
	style_button(_back_button)
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_END
	keys.add_theme_constant_override(&"separation", 12)
	style_button(manual_key)
	keys.add_child(manual_key)
	keys.add_child(_back_button)
	column.add_child(keys)


## Gives [param key] the size of the Drone screen's keys.
static func style_button(key: Button) -> void:
	key.custom_minimum_size = BUTTON_MIN
	key.add_theme_font_size_override(&"font_size", BUTTON_FONT)


## Says how the flight over [param world_id] ended ([param outcome], a DroneRules.Outcome) and
## what it measured.
func show_flight(state: GameState, world_id: StringName, outcome: int) -> void:
	_headline.text = DroneReadings.headline(outcome)
	for child: Node in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	var lines: PackedStringArray = DroneReadings.lines(state, world_id)
	var papers: String = DroneReadings.papers(state, world_id)
	if not papers.is_empty():
		lines.append(papers)
	for line: String in lines:
		var label := Label.new()
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override(&"font_size", LINE_SIZE)
		label.text = line
		_lines.add_child(label)


## Returns the headline.
func get_headline() -> String:
	return _headline.text


## Returns the estimate lines, in order.
func get_lines() -> PackedStringArray:
	var texts: PackedStringArray = []
	for child: Node in _lines.get_children():
		if child is Label and not child.is_queued_for_deletion():
			texts.append((child as Label).text)
	return texts


## Returns the slip that asks for the location's name.
func get_name_slip() -> NameSlip:
	return _slip


## Returns the Back button.
func get_back_button() -> Button:
	return _back_button
