class_name DestinationText
extends RefCounted
## Pure rules for the destination rack: a card's address, name and status icons from an
## Address Book entry, the rack's order (pinned, then a world with a team on it, then the most
## recently dialled, then addresses never dialled) and its filters. The player's own guesses that
## reached nothing are apart from the leads.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Destinations)

## What the rack shows: ALL leaves out the failed guesses, which have a list of their own (GUESSES).
enum Filter { ALL, TEAM, UNVISITED, GUESSES }


## The address [param entry] holds.
static func address_of(entry: AddressEntry) -> GateAddress:
	var seals: Array[int] = AddressEntry.glyphs_of(entry.address_key)
	return GateAddress.create(seals.slice(0, seals.size() - 1), seals[seals.size() - 1])


## The card's name: the world's name once reached, else "" (the card shows the glyphs).
static func title_of(entry: AddressEntry, state: GameState) -> String:
	return AddressBookText.world_text(entry, state)


## Status icons for [param entry] (HardwareIcons ids), most telling first.
static func icons_of(entry: AddressEntry, state: GameState) -> Array[StringName]:
	var icons: Array[StringName] = []
	if has_team(entry, state):
		icons.append(&"team")
	if entry.last_outcome == DialOutcome.Kind.HOSTILE_LOCK:
		icons.append(&"threat")
	if entry.world_id.is_empty():
		return icons
	var status: WorldsState.WorldStatus = state.worlds.status_of(entry.world_id)
	if status >= WorldsState.WorldStatus.CONTACTED:
		icons.append(&"people")
	if status >= WorldsState.WorldStatus.SURVEYED:
		icons.append(&"surveyed")
	if status >= WorldsState.WorldStatus.PROBED:
		icons.append(&"probed")
	if status == WorldsState.WorldStatus.LOCKED:
		icons.append(&"gate")
	return icons


## True when a team is out on [param entry]'s world.
static func has_team(entry: AddressEntry, state: GameState) -> bool:
	return not entry.world_id.is_empty() and state.expeditions.is_out_at(entry.world_id)


## True while the wormhole is open to [param destination]'s world.
static func is_open(destination: GateDestination, state: GameState) -> bool:
	if state.gate.mode != GateState.RingMode.LOCKED or destination.world_id.is_empty():
		return false
	return state.gate.connected_world_id == destination.world_id


## When [param entry] was last dialled: "Today", "2 days ago" or "Never dialled".
static func last_line(entry: AddressEntry, state: GameState) -> String:
	if entry.last_dialed_tick < 0:
		return TranslationServer.translate(&"STATION_DEST_NEVER")
	var days: int = (
		TimeMath.day_index(state.clock.tick) - TimeMath.day_index(entry.last_dialed_tick)
	)
	if days <= 0:
		return TranslationServer.translate(&"STATION_DEST_TODAY")
	return TranslationServer.translate(&"STATION_DEST_LAST").format({"n": days})


## The entries to show under [param filter], in rack order.
static func ordered(state: GameState, filter: Filter) -> Array[AddressEntry]:
	var shown: Array[AddressEntry] = []
	for entry: AddressEntry in state.address_book.entries:
		if _passes(entry, state, filter):
			shown.append(entry)
	shown.sort_custom(func(a: AddressEntry, b: AddressEntry) -> bool: return _before(a, b, state))
	return shown


static func _before(a: AddressEntry, b: AddressEntry, state: GameState) -> bool:
	var ra: float = _rank(a, state)
	var rb: float = _rank(b, state)
	if ra != rb:
		return ra > rb
	return a.address_key < b.address_key


static func _passes(entry: AddressEntry, state: GameState, filter: Filter) -> bool:
	match filter:
		Filter.TEAM:
			return has_team(entry, state)
		Filter.UNVISITED:
			return entry.last_dialed_tick < 0 or entry.world_id.is_empty()
		Filter.GUESSES:
			return is_failed_guess(entry)
	return not is_failed_guess(entry)


## True for an address the player made up that has no Ring behind it. One they pinned is theirs to
## keep among the leads, and one that was Blocked has a Ring.
static func is_failed_guess(entry: AddressEntry) -> bool:
	if entry.source != AddressEntry.Source.DIALED or not entry.world_id.is_empty():
		return false
	var outcomes: Array[int] = [DialOutcome.Kind.NO_GATE, DialOutcome.Kind.ORIGIN_REJECTED]
	return not entry.pinned and entry.last_outcome in outcomes


## How many failed guesses [param state] has.
static func failed_count(state: GameState) -> int:
	return state.address_book.entries.filter(is_failed_guess).size()


## Sort key: pinned, then team there, then last dialled tick, then never dialled.
static func _rank(entry: AddressEntry, state: GameState) -> float:
	var rank: float = float(entry.last_dialed_tick + 1)
	if has_team(entry, state):
		rank += 1.0e12
	if entry.pinned:
		rank += 1.0e14
	return rank
