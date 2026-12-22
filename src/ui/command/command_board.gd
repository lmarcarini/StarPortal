class_name CommandBoard
extends VBoxContainer
## The left sheet of the Finances folder (docs/content/m27-daily-rhythm.md section 4), in ruled
## rows: the header (funds and today's net), the money lines, the trend and its sparkline,
## and the warnings. Money lines are focusable rows; the D-pad moves along them.
## Bible: docs/content/m27-daily-rhythm.md section 4

## Emitted when a money line row takes focus, with its index in [method lines].
signal line_chosen(index: int)
## Emitted on (A), Enter or a click on a money line.
signal line_activated(index: int)
## Width of the section titles beside the warnings.
const TITLE_WIDTH: int = 120

var _title: Label = _label(RefText.make(RefText.LABEL, 26, DeskPaint.INK, 3).get_font(), 26)
var _funds: Label = _label(RefText.MONO, 16)
var _money_header := CommandRow.new(false)
var _money: VBoxContainer = _list()
var _trend := CommandRow.new(false)
var _sparkline := FundsSparkline.new()
var _warnings_title: Label = _label(RefText.LABEL, 18)
var _warnings: VBoxContainer = _list()
var _lines: Array[CommandLine] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 0)
	var header := HBoxContainer.new()
	header.custom_minimum_size.y = CommandRow.HEIGHT
	header.add_theme_constant_override(&"separation", 24)
	_funds.size_flags_horizontal = SIZE_EXPAND_FILL
	_funds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for heading: CommandRow in [_money_header, _trend]:
		heading.set_ink(DeskPaint.INK_DIM)
	for fixed: Label in [_title, _warnings_title]:
		fixed.clip_text = false
		fixed.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	for part: Label in [_title, _funds]:
		header.add_child(part)
	var warnings := HBoxContainer.new()
	_warnings_title.custom_minimum_size = Vector2(TITLE_WIDTH, CommandRow.HEIGHT)
	_warnings_title.size_flags_vertical = SIZE_SHRINK_BEGIN
	_warnings.size_flags_horizontal = SIZE_EXPAND_FILL
	warnings.add_child(_warnings_title)
	warnings.add_child(_warnings)
	for part: Control in [header, _money_header, _money, _trend, _sparkline, warnings]:
		add_child(part)


## Rereads every figure from [param state]; keeps the focused row while it stays.
func show_state(state: GameState) -> void:
	_lines = CommandLedger.lines(state)
	_title.text = _tr(&"COMMAND_HEADING")
	_funds.text = CommandText.funds_line(state)
	_money_header.show_texts(
		_tr(&"COMMAND_MONEY"), _tr(&"COMMAND_PER_DAY"), _tr(&"COMMAND_PER_PERIOD")
	)
	_show_lines(state)
	_trend.show_texts(CommandText.trend_line(state), "", "")
	_sparkline.show_balances(state.committee.funds_history)
	_show_warnings(state)
	_link_focus()


## The money lines shown, top to bottom.
func lines() -> Array[CommandLine]:
	return _lines


## The money line rows, top to bottom.
func line_rows() -> Array[CommandRow]:
	return _rows_of(_money)


## Marks line [param index] as the one whose breakdown is open (-1 for none).
func mark(index: int) -> void:
	for row: CommandRow in line_rows():
		row.selected = row.index == index


## The warning rows' texts ("none" when there is no warning).
func warning_texts() -> Array[String]:
	var out: Array[String] = []
	for row: CommandRow in _rows_of(_warnings):
		out.append(row.texts()[0])
	return out


## The texts of the header, trend and every row title, top to bottom, for tests.
func texts() -> Array[String]:
	return [_title.text, _funds.text, _trend.texts()[0], _warnings_title.text]


## The sparkline, for tests.
func get_sparkline() -> FundsSparkline:
	return _sparkline


## Every label of the column, for layout tests.
func all_labels() -> Array[Label]:
	var out: Array[Label] = [_title, _funds, _warnings_title]
	for row: CommandRow in [_money_header, _trend]:
		out.append_array(row.labels())
	for list: VBoxContainer in [_money, _warnings]:
		for row: CommandRow in _rows_of(list):
			out.append_array(row.labels())
	return out


func _show_lines(state: GameState) -> void:
	_resize(_money, _lines.size(), true)
	var rows: Array[CommandRow] = line_rows()
	for index: int in _lines.size():
		var line: CommandLine = _lines[index]
		rows[index].index = index
		rows[index].show_texts(
			CommandText.line_name(state, line),
			CommandText.per_day(line),
			CommandText.signed_number(line.per_period_k)
		)
		rows[index].tooltip_text = "\n".join(CommandText.breakdown(state, line))
		var is_net: bool = line.kind == CommandLine.Kind.NET
		var is_loss: bool = is_net and line.per_period_k < 0
		rows[index].set_ink(DeskPaint.INK_RED if is_loss else DeskPaint.INK, is_net)


func _show_warnings(state: GameState) -> void:
	_warnings_title.text = _tr(&"COMMAND_WARNINGS")
	var found: PackedStringArray = warning_lines(state)
	var ink: Color = DeskPaint.INK_DIM if found.is_empty() else DeskPaint.INK_RED
	if found.is_empty():
		found.append(_tr(&"COMMAND_WARNINGS_NONE"))
	_resize(_warnings, found.size(), false)
	var rows: Array[CommandRow] = _rows_of(_warnings)
	for index: int in found.size():
		rows[index].show_texts(found[index], "", "")
		rows[index].set_ink(ink)
		rows[index].tooltip_text = found[index]
		rows[index].mouse_filter = MOUSE_FILTER_PASS


## The warnings in force for [param state]: days in the red (from 7 in a row).
static func warning_lines(state: GameState) -> PackedStringArray:
	var out: PackedStringArray = []
	var days: int = state.committee.days_in_red
	if days >= FundingRules.RED_DAYS_WARNING:
		out.append(CommitteeText.warning_line(FundingRules.WARN_RED_DAYS, days))
	return out


## Keeps [param count] rows in [param list], adding (focusable when [param focusable]) or
## freeing rows at the end only, so a focused row stays.
func _resize(list: VBoxContainer, count: int, focusable: bool) -> void:
	while list.get_child_count() > count:
		var last: Node = list.get_child(list.get_child_count() - 1)
		list.remove_child(last)
		last.queue_free()
	while list.get_child_count() < count:
		var row := CommandRow.new(focusable)
		if focusable and list == _money:
			row.chosen.connect(func(r: CommandRow) -> void: line_chosen.emit(r.index))
			row.activated.connect(func(r: CommandRow) -> void: line_activated.emit(r.index))
		list.add_child(row)


## Chains the focusable rows top to bottom for the D-pad.
func _link_focus() -> void:
	var chain: Array[CommandRow] = line_rows()
	for index: int in chain.size():
		var row: CommandRow = chain[index]
		if index > 0:
			row.focus_neighbor_top = row.get_path_to(chain[index - 1])
		if index < chain.size() - 1:
			row.focus_neighbor_bottom = row.get_path_to(chain[index + 1])
		else:
			row.focus_neighbor_bottom = NodePath(".")


static func _rows_of(list: VBoxContainer) -> Array[CommandRow]:
	var rows: Array[CommandRow] = []
	for child: Node in list.get_children():
		if child is CommandRow and not child.is_queued_for_deletion():
			rows.append(child as CommandRow)
	return rows


static func _list() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 0)
	return list


static func _label(face: Font, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override(&"font", face)
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
