class_name ReportFolder
extends Button
## One world's folder among the Office desk's field reports (owner, 2026-12-16): a manila folder
## with a tab in its threat level's colour, the Drone's photo of the world clipped on (2026-12-17),
## its name, address code and status, the six study subjects (M18-05: each in its colour once on
## file, grey until then, with its hover), and a yellow slip with the money its findings
## would bring if reported now. A click opens the world's record.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Study icon size and pitch, in pixels.
const ICON: float = 20.0
const PITCH: float = 25.0

## The world shown.
var world_id: StringName = &""

var _thumb := WorldThumb.new()
var _icons: Array[StudyIcon] = []
var _on_file: Array[bool] = []
var _title: String = ""
var _status: String = ""
var _tab: Color = FieldReportRules.UNCLASSIFIED
var _slip_k: int = 0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	_thumb.custom_minimum_size = Vector2.ZERO
	add_child(_thumb)
	for i: int in StudySubjects.all().size():
		var icon := StudyIcon.new()
		icon.has_caption = false
		icon.icon_px = ICON
		icon.size = Vector2(ICON, ICON)
		add_child(icon)
		_icons.append(icon)
	resized.connect(_layout)


func _ready() -> void:
	_layout()


## Shows [param world] of [param state].
func show_world(state: GameState, world: StringName) -> void:
	world_id = world
	name = "Report_" + String(world)
	_title = RecordText.title(state, world).to_upper()
	_status = (
		"%s  ·  %s"
		% [AddressCode.of_world(world, state), RecordText.status(state, world).to_upper()]
	)
	_tab = FieldReportRules.class_color(state, world)
	_slip_k = FieldReportRules.unreported_k(state, world)
	_on_file = FieldReportRules.on_file(state, world)
	_thumb.show_world(world)
	for subject: StudySubjects.Subject in StudySubjects.all():
		var known: bool = _on_file[subject]
		_icons[subject].show_subject(subject, known, false, StudyText.hover(subject, known))
	text = _title
	queue_redraw()


## Whether each study subject is on file, in StudySubjects order.
func get_on_file() -> Array[bool]:
	return _on_file.duplicate()


## The study icons, in StudySubjects order.
func get_study_icons() -> Array[StudyIcon]:
	return _icons


## The money on the slip, in $k (0: no slip).
func get_slip_k() -> int:
	return _slip_k


func _layout() -> void:
	_thumb.position = Vector2(12, 30)
	_thumb.size = Vector2(size.x - 24, (size.x - 24) * 0.75)
	var y: float = size.y - 74.0
	for i: int in _icons.size():
		_icons[i].position = Vector2(12 + i * PITCH, y)


func _draw() -> void:
	var body: Rect2 = Rect2(0, 14, size.x, size.y - 14)
	var tab: Rect2 = Rect2(size.x - 70, 0, 62, 22)
	draw_rect(tab, _tab)
	DeskPaint.tiled(self, tab, DeskPaint.PLASTIC, Color(1, 1, 1, 0.25))
	DeskPaint.sheet(self, body, DeskPaint.MANILA)
	var photo: Rect2 = Rect2(_thumb.position, _thumb.size).grow(5.0)
	draw_rect(photo, Color8(240, 238, 230))
	draw_rect(Rect2(size.x * 0.5 - 5, 20, 10, 22), Color8(170, 172, 168), false, 2.0)
	var name_y: float = _thumb.position.y + _thumb.size.y + 28.0
	var title: RefText = RefText.make(RefText.LABEL, 24, DeskPaint.INK, 2.0)
	while title.size > 14 and title.width(_title) + _title.length() * 2.0 > size.x - 24.0:
		title.size -= 1
	title.draw(self, Vector2(12, name_y), _title, "lm")
	RefText.make(RefText.LABEL_MEDIUM, 14, DeskPaint.INK_DIM, 2.0).draw(
		self, Vector2(12, name_y + 22), _status, "lm"
	)
	_draw_slip()
	if has_focus(true) or is_hovered():
		RefPaint.outline(self, body.grow(3.0), RefPaint.AMBER_HI, 2.0)


func _draw_slip() -> void:
	if _slip_k <= 0:
		return
	var slip: Rect2 = Rect2(10, size.y - 40, 116, 34)
	draw_set_transform(slip.get_center(), deg_to_rad(4.0))
	var local: Rect2 = Rect2(-slip.size * 0.5, slip.size)
	DeskPaint.sheet(self, local, Color8(242, 222, 110))
	RefText.make(RefText.MONO_BOLD, 17, DeskPaint.INK).draw(
		self, Vector2(0, 1), "+" + MoneyLabel.format_k(_slip_k), "mm"
	)
	draw_set_transform(Vector2.ZERO)
