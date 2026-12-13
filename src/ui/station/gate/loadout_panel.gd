class_name LoadoutPanel
extends Control
## The loadout slip beside the mission sheet (M13-02, docs/content/act1-locations.md section 3):
## the conditions the record shows for the destination, each with its band with the kits, and
## under it "Packed: <kit>" for a covered one or a red "Needs <kit>" (or "Only the Drone can go"
## for a Beyond one). The team packs itself (LoadoutRules.pack(), noise audit 2026-12-12): kit
## toggles show only when the needed kits outnumber the slots, one per needed kit, so the player
## chooses what to leave. With no known condition the slip hides. The bands shown are only those
## the record knows; the rules apply whatever is shown. When GO has warned of an Extreme
## condition, a red line says that pressing it again sends the team anyway. Draws on paper and
## asks the sheet for kit changes through [signal kit_toggled]; changes nothing itself.
## Bible: docs/content/act1-locations.md section 3 (the loadout)

## The player tapped the kit [param kit_id].
signal kit_toggled(kit_id: StringName)

## Width of the slip, and the height of a condition's two lines and of a kit key.
const WIDTH: float = 212.0
const LINE_HEIGHT: float = 34.0
const KIT_HEIGHT: float = 28.0
const HEAD_HEIGHT: float = 40.0
const WARN_HEIGHT: float = 52.0
## Inks: red for a missing kit, amber for a Harsh band, plain for the rest.
const RED: Color = Color8(170, 36, 28)
const AMBER: Color = Color8(150, 98, 20)
const INK: Color = Color8(48, 44, 34)
## Translation keys of the conditions, indexed by KitDef.Condition, and of the bands.
const CONDITION_KEYS: Array[StringName] = [
	&"LOADOUT_COLD",
	&"LOADOUT_HEAT",
	&"LOADOUT_AIR",
	&"LOADOUT_RADIATION",
	&"LOADOUT_TERRAIN",
	&"LOADOUT_BIOHAZARD",
]
const BAND_KEYS: Array[StringName] = [
	&"LOADOUT_BAND_NORMAL", &"LOADOUT_BAND_HARSH", &"LOADOUT_BAND_EXTREME", &"LOADOUT_BAND_BEYOND"
]

var _lines: Array[LoadoutRules.Line] = []
var _packed: Array[StringName] = []
var _kits: VBoxContainer = VBoxContainer.new()
var _count: int = 0
var _limit: int = LoadoutRules.BASE_KITS
var _warned: bool = false
var _warn_kit: String = ""
var _warn: Label = Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kits.name = "Kits"
	_kits.add_theme_constant_override(&"separation", 2)
	add_child(_kits)
	_warn.name = "Warning"
	_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn.custom_minimum_size = Vector2(WIDTH - 24.0, 0)
	_warn.add_theme_color_override(&"font_color", RED)
	_warn.add_theme_font_size_override(&"font_size", 14)
	_warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_warn)
	hide()


## Shows the loadout of [param draft] against its destination in [param state]; hides itself
## when no condition is known. [param warned] shows the GO warning.
func show_loadout(state: GameState, draft: ExpeditionPlanDraft, warned: bool) -> void:
	_lines = LoadoutRules.lines(state, draft.world_id, draft.loadout, true)
	_limit = LoadoutRules.max_kits(state)
	_count = draft.loadout.size()
	_packed = draft.loadout.duplicate()
	_warned = warned
	_warn_kit = _first_missing_extreme_kit()
	_build_kits(state, draft)
	visible = not _lines.is_empty()
	_resize()
	queue_redraw()


## The lines shown, one per known condition that is not Normal.
func get_lines() -> Array[LoadoutRules.Line]:
	return _lines


## The kit keys shown: one per needed kit, only when they outnumber the slots.
func get_kit_keys() -> Array[Button]:
	var keys: Array[Button] = []
	for child: Node in _kits.get_children():
		keys.append(child as Button)
	return keys


## True when a shown condition is Extreme for the team with its kits: what GO warns of.
func has_extreme_warning() -> bool:
	for line: LoadoutRules.Line in _lines:
		if line.effective >= KitDef.Band.EXTREME and line.band != KitDef.Band.BEYOND:
			return true
	return false


## The text of the "Needs" line of [param line] ("" when nothing is needed).
func needs_text(line: LoadoutRules.Line) -> String:
	if line.band == KitDef.Band.BEYOND:
		return tr(&"LOADOUT_BEYOND")
	if not line.needs_kit():
		return ""
	return tr(&"LOADOUT_NEEDS").format({"kit": tr(LoadoutRules.name_key(line.kit_id))})


## "Packed: <kit>" for a [param line] the packed kits cover; "" otherwise.
func packed_text(line: LoadoutRules.Line) -> String:
	if line.effective == line.band:
		return ""
	var covering: Array = ConditionRules.KITS[line.condition]
	for kit_id: StringName in _packed:
		if kit_id in covering:
			return tr(&"LOADOUT_PACKED").format({"kit": tr(LoadoutRules.name_key(kit_id))})
	return ""


func _first_missing_extreme_kit() -> String:
	for line: LoadoutRules.Line in _lines:
		if line.effective >= KitDef.Band.EXTREME and line.band != KitDef.Band.BEYOND:
			return needs_text(line)
	return ""


func _build_kits(state: GameState, draft: ExpeditionPlanDraft) -> void:
	for child: Node in _kits.get_children():
		_kits.remove_child(child)
		child.queue_free()
	var needed: Array[StringName] = LoadoutRules.needed(state, draft.world_id)
	if needed.size() <= _limit:
		return
	for kit_id: StringName in needed:
		var key := Button.new()
		key.name = "Kit_" + String(kit_id)
		key.toggle_mode = true
		key.button_pressed = kit_id in draft.loadout
		key.text = tr(LoadoutRules.name_key(kit_id))
		key.custom_minimum_size = Vector2(WIDTH - 24.0, KIT_HEIGHT)
		key.focus_mode = Control.FOCUS_ALL
		key.pressed.connect(kit_toggled.emit.bind(kit_id))
		_kits.add_child(key)


func _resize() -> void:
	var height: float = HEAD_HEIGHT + _lines.size() * LINE_HEIGHT + 8.0
	_kits.position = Vector2(12, height)
	height += _kits.get_child_count() * (KIT_HEIGHT + 2.0) + 10.0
	if _warned and not _warn_kit.is_empty():
		height += WARN_HEIGHT
	_warn.visible = _warned and not _warn_kit.is_empty()
	_warn.text = tr(&"LOADOUT_WARN").format({"needs": _warn_kit})
	_warn.size = Vector2(WIDTH - 24.0, WARN_HEIGHT)
	_warn.position = Vector2(12, height)
	custom_minimum_size = Vector2(WIDTH, height + (WARN_HEIGHT if _warn.visible else 0.0))
	size = custom_minimum_size


func _draw() -> void:
	RefPaint.paper(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0))
	var head: RefText = RefText.make(RefText.LABEL, 18, INK, 3.0)
	head.draw(self, Vector2(12, 10), tr(&"LOADOUT_TITLE"))
	var tally: RefText = RefText.make(RefText.LABEL, 16, AMBER if _count >= _limit else INK)
	tally.draw(self, Vector2(WIDTH - 52, 12), "%d / %d" % [_count, _limit])
	var y: float = HEAD_HEIGHT
	for line: LoadoutRules.Line in _lines:
		_draw_line(line, y)
		y += LINE_HEIGHT


func _draw_line(line: LoadoutRules.Line, y: float) -> void:
	var ink: Color = INK if line.effective == KitDef.Band.NORMAL else AMBER
	if line.effective >= KitDef.Band.EXTREME:
		ink = RED
	var name_text: RefText = RefText.make(RefText.LABEL, 16, ink)
	name_text.draw(self, Vector2(12, y), tr(CONDITION_KEYS[line.condition]))
	var band_text: RefText = RefText.make(RefText.LABEL_MEDIUM, 16, ink)
	band_text.draw(self, Vector2(104, y), tr(BAND_KEYS[line.effective]))
	var needs: String = needs_text(line)
	if not needs.is_empty():
		var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 14, RED)
		small.draw(self, Vector2(12, y + 17), needs)
		return
	var packed: String = packed_text(line)
	if not packed.is_empty():
		var note: RefText = RefText.make(RefText.LABEL_MEDIUM, 14, INK)
		note.draw(self, Vector2(12, y + 17), packed)
