extends RefCounted
## The soak bot's Address Book picks: far-log entries the bank can reach, and dialed entries a
## copied far log lists (M9-04). Keeps a cache of the listed addresses, rebuilt when a log is
## added. The bot's own helper; carries on across reloads with the bot.
## Bible: technical-architecture.md#testing-and-tooling (Soak test)

## Addresses the copied far logs list, and how many logs they were built from.
var _logged: Dictionary[String, bool] = {}
var _logged_from: int = -1
## The addresses read from the book's keys so far (a year's book holds well over a thousand).
var _parsed: Dictionary[String, GateAddress] = {}


## The Address Book's far-log entries, in book order, whose seal 1 is one of
## [param first_glyphs] and whose seal 8 is CAIRN's origin: what a player could dial from the
## book with this bank. Entries the bot dialed itself are left out (the book keeps every dial,
## so they would crowd out what the far logs gave) unless a copied far log lists them: a team
## often brings home a log naming worlds the bot already reached blind (M9-04).
func reachable(state: GameState, first_glyphs: Array[int]) -> Array[AddressEntry]:
	var origin: int = state.galaxy.home().origin_glyph
	if _logged_from != state.worlds.logs_copied.size():
		_logged.clear()
		for world_id: StringName in state.worlds.logs_copied:
			for key: String in ConsoleLog.listed_keys(state, world_id):
				_logged[key] = true
		_logged_from = state.worlds.logs_copied.size()
	var found: Array[AddressEntry] = []
	for entry: AddressEntry in state.address_book.entries:
		if entry.source != AddressEntry.Source.CONSOLE and not _logged.has(entry.address_key):
			continue
		var address: GateAddress = _address_of(entry.address_key)
		if address.origin == origin and first_glyphs.has(address.coordinates[0]):
			found.append(entry)
	return found


func _address_of(key: String) -> GateAddress:
	if _parsed.has(key):
		return _parsed[key]
	var seals: Array[int] = []
	for part: String in key.split("-"):
		seals.append(int(part))
	var origin: int = seals.pop_back()
	_parsed[key] = GateAddress.create(seals, origin)
	return _parsed[key]
