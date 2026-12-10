class_name DialRecordText
extends RefCounted
## Text of the Research Lab's dial projects (S15 Dial records, S16 Ring echo analysis): the
## alien panel's line about earlier dials of the address being composed, and the far Ring's
## echo after a Blocked dial. Pure; translates with the TranslationServer.
## Bible: docs/content/research-and-progression.md section 10 (S15, S16)

## Translation keys of the echoes, by DialRecords echo id.
const _ECHO_KEYS: Dictionary[StringName, StringName] = {
	DialRecords.ECHO_BURIED: &"GATE_ECHO_BURIED",
	DialRecords.ECHO_SHIELDED: &"GATE_ECHO_SHIELDED",
}


## The sentence for echo [param echo] ("The far Ring is buried."); "" for none.
static func echo_text(echo: StringName) -> String:
	var key: StringName = _ECHO_KEYS.get(echo, &"")
	return "" if key.is_empty() else GateRoomFormat.translate(key)


## The alien panel's line for [param address] in [param state]: how often it was dialed, the
## last outcome and when, and the echo when that was Blocked; "" before Dial records, for a
## null address or one never dialed.
static func record_line(state: GameState, address: GateAddress) -> String:
	var attempts: Array[DialLogEntry] = DialRecords.earlier(state, address)
	if attempts.is_empty():
		return ""
	var last: DialLogEntry = attempts[attempts.size() - 1]
	var key: StringName = &"GATE_RECORD_ONCE" if attempts.size() == 1 else &"GATE_RECORD_MANY"
	var line: String = (
		GateRoomFormat
		. translate(key)
		. format(
			{
				"count": attempts.size(),
				"outcome": GateRoomFormat.outcome_name(last.outcome),
				"when": GateRoomFormat.date_time(last.tick),
			}
		)
	)
	var echo: String = echo_text(DialRecords.echo_of_entry(state, last))
	return line if echo.is_empty() else "%s %s" % [line, echo]
