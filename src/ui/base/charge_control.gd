class_name ChargeControl
extends VBoxContainer
## The selected Capacitor Bank's line in the Base tab's panel (docs/content/m2-base.md
## section 6): the capacitors' stored charge. The bank itself is switched on or off like any
## room (RoomSwitch, the POWER tray); there is no charge-rate control (owner, 2026-12-12).
## Bible: docs/content/m2-base.md sections 3 and 6

var _stored: Label = _label()


func _ready() -> void:
	add_child(_stored)
	visible = false


## Shows bank [param room] of [param def] in [param state]; hides the line for any other room.
func show_room(state: GameState, room: RoomState, def: RoomDef) -> void:
	visible = PowerRules.is_bank(def) and PowerRules.is_standing(room)
	if not visible:
		return
	_stored.text = PowerText.capacitors(state)


## Returns the stored-charge line shown.
func get_text() -> String:
	return _stored.text


static func _label() -> Label:
	var label := Label.new()
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 14)
	return label
