class_name DigButton
extends HoldButton
## The palette's Dig button (docs/content/m2-base.md section 4): "Dig Level 2 · $1,500k ·
## 3 d", held to dig. While a level is being dug it offers to cancel the dig with its 50%
## refund instead, its tooltip showing the dig's progress ("Digging Level 4: 45%, 2 d left");
## past the last level allowed it is disabled. A refused dig shows why in its tooltip and in
## [method get_reason]; one research still locks reads "Unlock: Excavation survey". It
## changes no state: it emits [signal command_held].
## Bible: docs/content/m2-base.md section 4

## Emitted when a hold confirms; [param command] digs or cancels the dig.
signal command_held(command: Command)

var _command: Command = null
var _reason: String = ""


func _init() -> void:
	auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	confirmed.connect(_on_confirmed)


## Rewrites the button for [param state]: dig the next level, cancel the dig, or nothing left.
func refresh(state: GameState) -> void:
	if state.balance == null:
		_command = null
		text = tr(&"BASE_BUILD_DIG_DONE")
		disabled = true
		return
	var digging: int = state.base.digging_level()
	if digging != 0:
		var cost_k: int = DigLevelCommand.cost_k(state, digging)
		_command = CancelBuildCommand.create(CancelBuildCommand.DIG_TARGET)
		text = (
			tr(&"BASE_BUILD_DIG_CANCEL")
			. format(
				{
					"n": digging,
					"refund":
					MoneyLabel.format_k(cost_k * CancelBuildCommand.DIG_REFUND_PERCENT / 100),
				}
			)
		)
	else:
		var next: int = state.base.level_count + 1
		_command = DigLevelCommand.new()
		text = (
			tr(&"BASE_BUILD_DIG")
			. format(
				{
					"n": next,
					"cost": MoneyLabel.format_k(DigLevelCommand.cost_k(state, next)),
					"time": BuildText.duration(_dig_ticks(state, next)),
				}
			)
		)
	var result: CommandResult = _command.validate(state)
	_reason = "" if result.is_ok else _reason_of(result, state)
	if result.error_code == &"level_limit":
		text = tr(&"BASE_BUILD_DIG_DONE")
	disabled = not result.is_ok
	tooltip_text = _reason
	if digging != 0 and _reason.is_empty():
		tooltip_text = ProgressText.dig(digging, SiteProgress.of_dig(state))


## Submits the button's command now (DIG under the level keys); false when it is refused.
func press_now() -> bool:
	if disabled or _command == null:
		return false
	command_held.emit(_command)
	return true


## The question DIG asks before it acts (DigConfirm): [title, line, yes key, no key], translated.
func question(state: GameState) -> PackedStringArray:
	var digging: int = state.base.digging_level()
	var level: int = digging if digging != 0 else state.base.level_count + 1
	var cost_k: int = DigLevelCommand.cost_k(state, level)
	var kind: String = "BASE_DIG_ASK" if digging == 0 else "BASE_DIG_STOP"
	var values: Dictionary = {
		"n": level,
		"cost": MoneyLabel.format_k(cost_k),
		"time": BuildText.duration(_dig_ticks(state, level)),
		"refund": MoneyLabel.format_k(cost_k * CancelBuildCommand.DIG_REFUND_PERCENT / 100),
	}
	var words: PackedStringArray = []
	for part: String in ["", "_LINE", "_YES", "_NO"]:
		words.append(tr(kind + part).format(values))
	return words


## Why the button is disabled, or "".
func get_reason() -> String:
	return _reason


## The level the Base tab offers to dig next in [param state] (its ghost level tab), or 0
## while a dig runs or when no research will ever allow another.
static func next_level(state: GameState) -> int:
	if state.balance == null or state.base.digging_level() != 0:
		return 0
	var result: CommandResult = DigLevelCommand.new().validate(state)
	if result.error_code == &"level_limit":
		return 0
	return state.base.level_count + 1


## True when research allows digging the next level of [param state], or a dig is running:
## the Base tab shows its DIG key only then.
static func is_unlocked(state: GameState) -> bool:
	if state.balance == null:
		return false
	return state.base.digging_level() != 0 or BaseRules.can_dig(state).is_ok


func _reason_of(result: CommandResult, state: GameState) -> String:
	if result.error_code == &"needs_research":
		return BasePanelText.unlock(StringName(result.detail))
	var cost_k: int = DigLevelCommand.cost_k(state, state.base.level_count + 1)
	return BuildText.reason(result, state, cost_k)


static func _dig_ticks(state: GameState, level: int) -> int:
	var index: int = level - state.balance.starting_levels - 1
	if index < 0 or index >= state.balance.dig_level_ticks.size():
		return 0
	return state.balance.dig_level_ticks[index]


func _on_confirmed() -> void:
	if _command != null:
		command_held.emit(_command)
