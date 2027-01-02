extends RefCounted
## Scripted M1.5 player for the flow test: drives a Simulation built by GameSetup.build_new()
## the way the Gate Room does, one command at a time with the clock paused (a command then
## applies at once) and ticks run by hand. It knows the approved answers of the four puzzles
## (docs/content/m15-puzzles.md) and nothing else about the galaxy; it learns far-log
## addresses only from the Address Book (an Archaeological team copies them, M9-04). After
## each lock it flies the Drone for the world's photo (its horizon record).
## Bible: roadmap.md (M1.5 check), technical-architecture.md#testing-and-tooling

const FindCallReader := preload("res://tests/flow/find_call_reader.gd")

## The four puzzles in play order: world id, seals 1 to 7 of the approved answer, and the
## documents its horizon record delivers (the next puzzle's).
const PUZZLES: Array[Dictionary] = [
	{
		"world": &"world_sill",
		"glyphs": [35, 24, 29, 10, 19, 22, 8],
		"delivers": [&"doc_lintel_note", &"doc_lintel_rubbing"],
	},
	{
		"world": &"world_lintel",
		"glyphs": [35, 19, 10, 15, 5, 6, 4],
		"delivers":
		[
			&"doc_milestone_frame_1",
			&"doc_milestone_frame_2",
			&"doc_milestone_letter",
			&"doc_milestone_record",
		],
	},
	{
		"world": &"world_milestone",
		"glyphs": [35, 22, 19, 3, 24, 29, 34],
		"delivers": [&"doc_stillwater_note", &"doc_stillwater_song"],
	},
	{
		"world": &"world_stillwater",
		"glyphs": [35, 10, 24, 19, 29, 8, 15],
		"delivers": [],
	},
]
## The documents of a new game, in id order: none (the excavation photo comes with the
## liaison's second call, M14-03).
const START_DOCUMENTS: Array[StringName] = []
## Most ticks the player waits for anything (an install, a charge, a dial) before giving up.
const MAX_WAIT_TICKS: int = 5000

## The simulation being played.
var simulation: Simulation
## Every command_rejected seen: {type, code}.
var rejections: Array[Dictionary] = []
## Ticks the player ran by hand.
var ticks_run: int = 0


## Plays [param played], which must be paused.
func _init(played: Simulation) -> void:
	simulation = played
	simulation.command_rejected.connect(
		func(type: StringName, code: StringName) -> void:
			rejections.append({"type": type, "code": code})
	)


## The game state.
func state() -> GameState:
	return simulation.state


## Returns CAIRN's address with seals 1 to 7 [param glyphs].
func address(glyphs: Array) -> GateAddress:
	var coordinates: Array[int] = []
	coordinates.assign(glyphs)
	return GateAddress.create(coordinates, state().galaxy.home().origin_glyph)


## Runs one tick.
func step() -> void:
	simulation.advance_tick()
	FindCallReader.hear(simulation)
	ticks_run += 1


## Staffs [param room] by hand, as the player does (nothing is assigned automatically, owner
## decision 2026-12-17): one AssignStaffCommand per Unassigned person of its role, up to its
## free slots. Returns how many were assigned.
func staff_room(room: RoomState) -> int:
	var waiting: Array[PersonState] = StaffRules.unassigned_of_role(
		state(), StaffRules.slot_role(state(), room)
	)
	var count: int = mini(waiting.size(), StaffRules.free_slots(state(), room))
	for index: int in count:
		simulation.submit(AssignStaffCommand.create(waiting[index].id, room.id))
	return count


## Builds a Capacitor Bank on the nearest valid spot to the Gate Room (docs/content/m2-base.md
## section 3) and runs the clock until it is charging; returns the ticks it took, or -1 when the
## build was refused or never finished.
func build_bank() -> int:
	if not simulation.submit(PowerFixture.build_first_bank(state())).is_ok:
		return -1
	var started: int = state().clock.tick
	while state().power.charge_rates.is_empty():
		if state().clock.tick - started > MAX_WAIT_TICKS:
			return -1
		step()
	return state().clock.tick - started


## Runs the clock until the bank holds [param target]'s lock energy; false when it never does.
func wait_for_charge(target: GateAddress) -> bool:
	var waited: int = 0
	while GateQueries.ticks_until_ready(state(), target) != 0:
		if GateQueries.ticks_until_ready(state(), target) < 0 or waited > MAX_WAIT_TICKS:
			return false
		step()
		waited += 1
	return true


## Dials [param target] and runs the clock until the dial resolves; returns the newest Dial Log
## entry, or null when the dial was refused or never resolved.
func dial(target: GateAddress) -> DialLogEntry:
	# A trip took the analysts from the Control Room; the Ring needs one to dial.
	staff_room(ControlRoomRules.room(state()))
	if not simulation.submit(DialCommand.create(target)).is_ok:
		return null
	var waited: int = 0
	while state().gate.mode == GateState.RingMode.DIALING:
		if waited > MAX_WAIT_TICKS:
			return null
		step()
		waited += 1
	return state().gate.dial_log.back()


## Sends an Archaeological team through the open wormhole (the analyst leads, with everyone
## else free up to the team size), closes the wormhole and runs the clock until the team is home
## and its return wormhole has shut; returns the Address Book entries the trip added, newest
## first, or an empty array when the send was refused or the team did not come home.
func send_archaeologists() -> Array[AddressEntry]:
	var added: Array[AddressEntry] = []
	# Room workers cannot go (owner playtest 2026-12-17): unassign the analysts first.
	for person: PersonState in state().staff.people:
		if person.role == StartingStaff.ANALYST and person.is_assigned():
			simulation.submit(UnassignStaffCommand.create(person.id))
	var free: Array[PersonState] = ExpeditionRules.free_people(state())
	var leader: PersonState = null
	var others: Array[StringName] = []
	for person: PersonState in free:
		if leader == null and person.role == StartingStaff.ANALYST:
			leader = person
	if leader == null:
		return added
	for person: PersonState in free:
		if person != leader and others.size() < OfficePerks.team_size(state()) - 1:
			others.append(person.id)
	var before: int = state().address_book.entries.size()
	if not simulation.submit(SendTeamCommand.create(TeamPick.create(leader.id, others))).is_ok:
		return added
	var gather: int = 120  # the team walks to the Gate Room first (M16-07)
	while gather > 0 and not state().expedition.is_out():
		step()
		gather -= 1
	close_wormhole()
	var limit: int = 4 * TimeMath.TICKS_PER_DAY
	while (
		limit > 0 and (state().expedition.is_out() or state().gate.mode != GateState.RingMode.IDLE)
	):
		step()
		limit -= 1
	if state().expedition.is_out():
		return added
	var after: int = state().address_book.entries.size()
	added.assign(state().address_book.entries.slice(0, after - before))
	return added


## Sends the Drone through the open wormhole (rebuilding it first if an earlier flight lost
## it) and runs the clock until it lands or is lost; returns the documents that arrived with its
## photo, in arrival order, or an empty array when refused or nothing came.
func fly_drone() -> Array[StringName]:
	var arrived: Array[StringName] = []
	rebuild_drone()
	var before: int = state().archive.received.size()
	if not simulation.submit(LaunchDroneCommand.new()).is_ok:
		return arrived
	if not state().clock.is_paused:
		step()
	arrived.assign(state().archive.received.slice(before))
	return arrived


## Rebuilds the Drone when none is in the bay, out or being rebuilt, and runs the clock until
## it is back (the wormhole may close meanwhile); false when the rebuild was refused.
func rebuild_drone() -> bool:
	if DroneRules.owned(state()) >= DroneRules.BAY_SIZE and state().probes.rack > 0:
		return true
	if DroneRules.owned(state()) < DroneRules.BAY_SIZE:
		if not simulation.submit(OrderDroneCommand.new()).is_ok:
			return false
	while state().probes.rack <= 0 and not state().probes.reorders.is_empty():
		step()
	return state().probes.rack > 0


## Closes the open wormhole; false when refused.
func close_wormhole() -> bool:
	return simulation.submit(CloseWormholeCommand.new()).is_ok


## The Address Book's far-log entries the bank can ever power and whose world is still unknown,
## oldest first: what a player would try next. Reads only the book and the charge rule.
func reachable_console_entries() -> Array[AddressEntry]:
	var found: Array[AddressEntry] = []
	for entry: AddressEntry in state().address_book.entries:
		if entry.source != AddressEntry.Source.CONSOLE or entry.last_outcome >= 0:
			continue
		var target: GateAddress = parse_key(entry.address_key)
		if GateQueries.lock_energy_mwh(state(), target) <= PowerRules.capacity_mwh(state()):
			found.push_front(entry)
	return found


## Returns the GateAddress whose key() is [param key], e.g. "35-24-29-10-19-22-8-2".
static func parse_key(key: String) -> GateAddress:
	var seals: Array[int] = []
	for part: String in key.split("-"):
		seals.append(int(part))
	var origin: int = seals.pop_back()
	return GateAddress.create(seals, origin)
