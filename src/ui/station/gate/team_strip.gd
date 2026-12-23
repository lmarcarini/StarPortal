class_name TeamStrip
extends HBoxContainer
## The tabs above the team card when more than one team is out (M10-04,
## docs/content/m10-many-teams.md section 3): one paper tab per team, in team-number order, with
## its purpose colour and number ("T-2"), red while the team is missing and outlined while the
## card shows it. Pressing a tab shows that team on the card (read-only: talking still needs the
## Ring open to the team's world). Changes nothing in the state.
## Bible: docs/content/m10-many-teams.md section 3

## Emitted with the team number of the tab pressed.
signal team_picked(number: int)

## Size of one tab.
const TAB: Vector2 = Vector2(72, 28)

var _numbers: Array[int] = []
var _shown: int = 0
var _missing: Array[int] = []


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows a tab per team of [param teams] (hidden with fewer than two), outlining the team
## numbered [param shown].
func show_teams(teams: Array[ExpeditionState], shown: int) -> void:
	var numbers: Array[int] = []
	var missing: Array[int] = []
	for team: ExpeditionState in teams:
		numbers.append(team.number)
		if team.mode == ExpeditionState.Mode.MISSING:
			missing.append(team.number)
	visible = numbers.size() > 1
	if numbers != _numbers:
		_numbers = numbers
		_rebuild(teams)
	if shown != _shown or missing != _missing:
		_shown = shown
		_missing = missing
		for tab: Node in get_children():
			(tab as Control).queue_redraw()


## The team numbers with a tab, in order.
func get_numbers() -> Array[int]:
	return _numbers


## Presses the tab of team [param number].
func press(number: int) -> void:
	if number in _numbers:
		team_picked.emit(number)


func _rebuild(teams: Array[ExpeditionState]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	for team: ExpeditionState in teams:
		var tab := Button.new()
		tab.name = "Team_%d" % team.number
		tab.custom_minimum_size = TAB
		tab.focus_mode = Control.FOCUS_ALL
		RefKeyLook.clear_boxes(tab)
		tab.draw.connect(_draw_tab.bind(tab, team.number, team.purpose))
		tab.pressed.connect(press.bind(team.number))
		add_child(tab)


func _draw_tab(tab: Button, number: int, purpose: int) -> void:
	var rect := Rect2(Vector2.ZERO, tab.size)
	RefPaint.paper(tab, rect, PurposeLook.colour(purpose))
	if number == _shown or tab.has_focus(true):
		RefPaint.outline(tab, rect.grow(2.0), RefPaint.AMBER, 2.0)
	var ink: Color = RefPaint.RED if number in _missing else RefPaint.INK
	var label: RefText = RefText.make(RefText.LABEL, 16, ink, 1.0)
	label.draw(tab, rect.get_center() + Vector2(4, 0), TeamCardText.call_sign(number), "mm")
