class_name LocationRow
extends Button
## One location in the Locations drawer (M18-07, docs/content/m18-simple-record.md section 7): a
## paper index row with a threat-coloured edge (grey until surveyed), the Drone's photo, the name
## (grey "Unnamed location" when unnamed), the address code in a box, the biome, the threat level
## ("—" before a Survey) in its ink, the status, a yellow slip with the report money due, a team
## mark when a team is there and the pin (red when pinned; pressing it pins or unpins,
## [signal pin_toggled]). Hover lifts it; a click opens its record.
## Bible: docs/content/m18-simple-record.md section 7

## The pin was pressed: pin when [param on].
signal pin_toggled(world_id: StringName, on: bool)

## Height of a row.
const HEIGHT: float = 58.0
const _THUMB: Rect2 = Rect2(22, 5, 80, 48)
## Where each column starts, as a share of the row's width; a word keeps to its own column.
const _CODE_X: float = 0.37
const _THREAT_X: float = 0.585
const _STATUS_X: float = 0.675
const _SLIP_X: float = 0.79

## The location shown.
var world_id: StringName = &""

var _thumb := WorldThumb.new()
var _pin := Button.new()
var _named: bool = false
var _title: String = ""
var _code: String = ""
var _biome: String = ""
var _threat: String = ""
var _threat_ink: Color = DeskPaint.INK_DIM
var _status: String = ""
var _edge: Color = FieldReportRules.UNCLASSIFIED
var _slip_k: int = 0
var _pinned: bool = false
var _team: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	RefKeyLook.clear_boxes(self)
	_thumb.custom_minimum_size = _THUMB.size
	_thumb.position = _THUMB.position
	_thumb.size = _THUMB.size
	add_child(_thumb)
	_pin.name = "Pin"
	RefKeyLook.clear_boxes(_pin)
	_pin.size = Vector2(30, HEIGHT - 10)
	_pin.focus_mode = Control.FOCUS_NONE
	_pin.pressed.connect(func() -> void: pin_toggled.emit(world_id, not _pinned))
	_pin.draw.connect(_draw_pin)
	add_child(_pin)
	resized.connect(func() -> void: _pin.position = Vector2(size.x - 40, 5))
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)


## Shows [param world] of [param state].
func show_world(state: GameState, world: StringName) -> void:
	world_id = world
	name = "Location_" + String(world)
	_named = not state.worlds.name_of(world).is_empty()
	_title = RecordText.title(state, world)
	_code = AddressCode.of_world(world, state)
	_biome = RecordFolderText.biome(state, world)
	var level: int = RecordFolderText.threat_level(state, world)
	_threat = RecordValues.UNKNOWN_TEXT if level < 0 else RecordFolderText.threat_text(level)
	_threat_ink = DeskPaint.INK_DIM if level < 0 else ThreatStamp.LEVEL_INKS[level]
	_status = RecordText.status(state, world).to_upper()
	_edge = FieldReportRules.class_color(state, world)
	_slip_k = FieldReportRules.unreported_k(state, world)
	_pinned = LocationIndexRules.is_pinned(state, world)
	_team = state.expeditions.is_out_at(world)
	_pin.tooltip_text = tr(&"LOCATIONS_UNPIN" if _pinned else &"LOCATIONS_PIN")
	_thumb.show_world(world)
	tooltip_text = _title
	queue_redraw()
	_pin.queue_redraw()


## True when the row shows a pin.
func is_pinned() -> bool:
	return _pinned


## The pin key.
func get_pin() -> Button:
	return _pin


## The words shown, in order: name, code, biome, threat, status.
func get_words() -> PackedStringArray:
	return [_title, _code, _biome, _threat, _status]


func _draw() -> void:
	var lift: float = -2.0 if is_hovered() or has_focus(true) else 0.0
	var row := Rect2(Vector2(0, lift), Vector2(size.x, HEIGHT - 4))
	DeskPaint.shadow(self, row)
	DeskPaint.sheet(self, row)
	draw_rect(Rect2(row.position, Vector2(8, row.size.y)), _edge)
	_thumb.position = _THUMB.position + Vector2(0, lift)
	var mid: float = row.get_center().y
	var x: float = size.x
	var ink: Color = DeskPaint.INK if _named else DeskPaint.INK_DIM
	RefFit.draw_name(
		self,
		Vector2(118, mid),
		RefText.make(RefText.LABEL, 22, ink, 2.0),
		_upper(),
		x * _CODE_X - 130.0
	)
	var code_box := Rect2(x * _CODE_X, mid - 13, 84, 26)
	draw_rect(code_box, DeskPaint.INK, false, 2.0)
	RefText.make(RefText.MONO_BOLD, 15, DeskPaint.INK).draw(
		self, code_box.get_center(), _code, "mm"
	)
	var biome_x: float = x * _CODE_X + 100.0
	_draw_word(RefText.make(RefText.MONO, 16, DeskPaint.INK), _biome, biome_x, x * _THREAT_X)
	var threat: RefText = RefText.make(RefText.LABEL, 16, _threat_ink, 1.0)
	_draw_word(threat, _threat, x * _THREAT_X, x * _STATUS_X)
	var status: RefText = RefText.make(RefText.LABEL_MEDIUM, 15, DeskPaint.INK_DIM, 1.0)
	_draw_word(status, _status, x * _STATUS_X, x * _SLIP_X)
	if _team:
		RefIcons.draw(self, &"team", Rect2(x - 96, mid - 13, 26, 26), Color8(60, 90, 160))
	_draw_slip(Vector2(x * _SLIP_X, mid))
	if has_focus(true) or is_hovered():
		RefPaint.outline(self, row.grow(2.0), RefPaint.AMBER_HI, 2.0)


## Draws [param text] from [param from] so that it ends clear of the column at [param to].
func _draw_word(style: RefText, text: String, from: float, to: float) -> void:
	var room: float = to - from - 10.0
	var fitted: RefText = RefFit.shrunk(style, text, room, 12)
	var mid: float = (HEIGHT - 4) * 0.5 + (-2.0 if is_hovered() or has_focus(true) else 0.0)
	fitted.draw(self, Vector2(from, mid), RefFit.clipped(fitted, text, room), "lm")


func _upper() -> String:
	return _title.to_upper() if _named else _title


func _draw_slip(at: Vector2) -> void:
	if _slip_k <= 0:
		return
	var slip := Rect2(at - Vector2(0, 14), Vector2(96, 28))
	draw_set_transform(slip.get_center(), deg_to_rad(-2.0))
	DeskPaint.sheet(self, Rect2(-slip.size * 0.5, slip.size), Color8(242, 222, 110))
	RefText.make(RefText.MONO_BOLD, 15, DeskPaint.INK).draw(
		self, Vector2(0, 1), "+" + MoneyLabel.format_k(_slip_k), "mm"
	)
	draw_set_transform(Vector2.ZERO)


func _draw_pin() -> void:
	var centre := Vector2(15, 16)
	var ink: Color = RefPaint.RED if _pinned else Color(DeskPaint.INK_DIM, 0.4)
	if _pinned:
		_pin.draw_circle(centre, 7.0, ink)
	else:
		_pin.draw_arc(centre, 7.0, 0, TAU, 16, ink, 1.5)
	_pin.draw_line(centre + Vector2(0, 7), centre + Vector2(0, 18), ink, 2.0)
