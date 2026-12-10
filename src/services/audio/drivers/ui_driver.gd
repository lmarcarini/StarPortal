class_name UiAudioDriver
extends AudioDriver
## Driver of the ui sounds (docs/content/m17-sound.md section 4). Hooks every [BaseButton] as it
## enters the tree (it works with no game bound, so menu buttons click too):
## - hover (ui_hover) on mouse enter and on keyboard/gamepad focus, enabled buttons only,
##   rate-limited, and not doubled when the mouse already hovers the focused button;
## - press sound by class: LampSwitch toggles, Lever, GlyphKey (alien panel) stone key, others
##   click. Metadata [code]ui_sound[/code] on a button overrides it: &"select", &"back",
##   &"click", &"none";
## - a disabled button pressed with the mouse: ui_refused; EventBus.command_rejected too;
## - a view change: ui_view; a document or a new wire card: ui_paper.

## Metadata key a button sets to pick its sound.
const META: StringName = &"ui_sound"
## Shortest gap between two hover ticks, in milliseconds.
const HOVER_GAP_MS: int = 40
## Seconds after a bind during which wire cards are only remembered, not announced.
const WIRE_GRACE_S: float = 1.0

## Overridable by tests.
var hover_gap_ms: int = HOVER_GAP_MS

var _last_hover_ms: int = -1000000
var _last_view: StringName = &""
var _since_bind: float = 0.0
var _seen_cards: Dictionary[String, bool] = {}


func _ready() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	tree.node_added.connect(_on_node_added)
	_hook_existing(tree.root)


func _on_bind() -> void:
	_since_bind = 0.0
	_seen_cards.clear()
	listen(EventBus.command_rejected, _on_command_rejected)
	listen(EventBus.document_received, _on_document_received)


func _update(delta: float) -> void:
	_since_bind += delta


func on_view(view_id: StringName) -> void:
	var previous: StringName = _last_view
	_last_view = view_id
	if previous != &"" and previous != view_id:
		service.play(&"ui_view")


## The sound a press of [param button] makes: its [code]ui_sound[/code] metadata, else by class.
## &"" means none.
static func sound_for(button: BaseButton) -> StringName:
	if button.has_meta(META):
		var chosen: StringName = StringName(str(button.get_meta(META)))
		match chosen:
			&"none":
				return &""
			&"select":
				return &"ui_select"
			&"back":
				return &"ui_back"
			&"click":
				return &"ui_click"
	if button is LampSwitch:
		return &"ui_toggle_on" if button.button_pressed else &"ui_toggle_off"
	if button is Lever:
		return &"ui_lever"
	if button is GlyphKey:
		return &"ui_stone_key"
	return &"ui_click"


func _hook_existing(node: Node) -> void:
	_on_node_added(node)
	for child: Node in node.get_children():
		_hook_existing(child)


func _on_node_added(node: Node) -> void:
	if node is WireCard:
		_on_wire_card.call_deferred(node as WireCard)
	if node is BaseButton:
		hook(node as BaseButton)


## Connects [param button]'s hover, focus, press and gui_input signals (once).
func hook(button: BaseButton) -> void:
	var pressed: Callable = _on_pressed.bind(button)
	if button.pressed.is_connected(pressed):
		return
	button.pressed.connect(pressed)
	button.mouse_entered.connect(_on_hover.bind(button, false))
	button.focus_entered.connect(_on_hover.bind(button, true))
	button.gui_input.connect(_on_gui_input.bind(button))


func _on_hover(button: BaseButton, from_focus: bool) -> void:
	if service == null or button.disabled or not button.is_visible_in_tree():
		return
	if from_focus and button.is_hovered():
		return  # a click focuses a hovered button: the hover tick already played
	var now: int = Time.get_ticks_msec()
	if now - _last_hover_ms < hover_gap_ms:
		return
	_last_hover_ms = now
	service.play(&"ui_hover")


func _on_pressed(button: BaseButton) -> void:
	if service == null:
		return
	var id: StringName = sound_for(button)
	if id != &"":
		service.play(id)


func _on_gui_input(event: InputEvent, button: BaseButton) -> void:
	if service == null or not button.disabled:
		return
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		if not (button.has_meta(META) and button.get_meta(META) == &"none"):
			service.play(&"ui_refused")


func _on_command_rejected(_type: StringName, _code: StringName) -> void:
	service.play(&"ui_refused")


func _on_document_received(_document_id: StringName) -> void:
	service.play(&"ui_paper")


func _on_wire_card(card: WireCard) -> void:
	if not is_instance_valid(card) or card.get_data() == null:
		return
	var key: String = card.get_data().key()
	var known: bool = _seen_cards.has(key)
	_seen_cards[key] = true
	if not known and is_bound() and _since_bind > WIRE_GRACE_S:
		service.play(&"ui_paper")
