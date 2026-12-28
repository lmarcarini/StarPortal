class_name DeskText
extends RefCounted
## What the things on the Office desk say when pointed at: a name and one line on what is in them,
## read from the state. Pure.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The name of each thing (OfficeDesk3D.THINGS; a photograph has its world's).
const TITLES: Dictionary[StringName, StringName] = {
	&"Ledger": &"COMMAND_HEADING",
	&"Globe": &"DESK_DRAWER_WORLDS",
	&"Board": &"DESK_BOARD_TITLE",
	&"Orders": &"DESK_ORDERS_TITLE",
	&"Phone": &"DESK_DRAWER_FACTIONS",
	&"Ring": &"DESK_DRAWER_ARTEFACTS",
	&"Documents": &"DESK_DRAWER_DOCUMENTS",
	&"Files": &"DESK_FILES_TITLE",
	&"Personnel": &"DESK_DRAWER_PERSONNEL",
	&"Log": &"DESK_DRAWER_LOG",
}
## The lines that never change.
const HINTS: Dictionary[StringName, StringName] = {
	&"Phone": &"DESK_DRAWER_FACTIONS_HINT",
	&"Ring": &"DESK_DRAWER_ARTEFACTS_HINT",
	&"Log": &"DESK_DRAWER_LOG_HINT",
}


## The line under the name of [param thing]; [param unread] documents wait.
static func line(state: GameState, thing: StringName, unread: int) -> String:
	if HINTS.has(thing):
		return _tr(HINTS[thing])
	match thing:
		&"Ledger":
			return (
				"%s · %s"
				% [
					MoneyLabel.format_k(state.budget.funds_k),
					TopBarText.net_text(TopBarText.net_per_day(state))
				]
			)
		&"Globe":
			return _count(&"DESK_LINE_LOCATIONS", LocationIndexRules.known(state).size())
		&"Board":
			return _tr(&"DESK_LINE_REQUESTS").format(
				{
					"n": RequestBoardRules.cards(state, RequestBoardRules.IN_PROGRESS).size(),
					"m": RequestBoardRules.cards(state, RequestBoardRules.ACCEPTED).size()
				}
			)
		&"Orders":
			return _tr(&"DESK_ORDERS_FROM")
		&"Documents":
			return _count(&"DESK_LINE_UNREAD", unread) if unread > 0 else _tr(&"DESK_LINE_READ")
		&"Files":
			var waiting: int = state.recruitment.candidates.size()
			return (
				_count(&"DESK_LINE_WAITING", waiting) if waiting > 0 else _tr(&"DESK_LINE_NOBODY")
			)
		&"Personnel":
			return _tr(&"DESK_LINE_STAFF").format({"beds": TopBarText.beds_text(state)})
	return ""


## The line under the name of [param world_id]'s photograph: its code, its record and the money
## its findings would bring.
static func world_line(state: GameState, world_id: StringName) -> String:
	var words: PackedStringArray = [
		AddressCode.of_world(world_id, state), RecordText.status(state, world_id)
	]
	var money: int = FieldReportRules.unreported_k(state, world_id)
	if money > 0:
		words.append(_tr(&"DESK_LINE_REPORT").format({"money": "+" + MoneyLabel.format_k(money)}))
	return " · ".join(words)


static func _count(key: StringName, n: int) -> String:
	return _tr(key).format({"n": n})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
