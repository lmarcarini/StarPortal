class_name DeskRules
extends RefCounted
## What the Office desk shows, read from the state (pure): the unread documents that stick out
## of the cabinet, and whether the opening orders hang on the rail.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)


## Documents received and not read yet.
static func unread_documents(state: GameState) -> int:
	var archive: ArchiveState = state.archive
	return (
		archive.received.filter(func(id: StringName) -> bool: return not archive.is_read(id)).size()
	)


## True while the opening orders ("Get the Ring running") hang on the rail.
static func shows_orders(state: GameState) -> bool:
	return OpeningChecklist.is_open(state)
