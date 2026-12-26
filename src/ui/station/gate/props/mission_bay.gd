class_name MissionBay
extends ConsoleBay
## The mission bay of the portal console (replaces TEAM): a wide screen (MissionScreen) says whether
## a team can be sent, else why not, over a big amber key that opens the mission sheet.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The screen's big status line, and whether it is good news (a tick) or not (a cross).
var status_line: String = ""
var status_ok: bool = false
## Why it is not ready, under the status; empty when it is.
var reason: String = ""


func bay_name() -> String:
	return "PORTAL_BAY_MISSION"
