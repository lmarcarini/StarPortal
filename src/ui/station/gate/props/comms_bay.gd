class_name CommsBay
extends ConsoleBay
## The communications bay of the portal console (replaces HAIL and HAIL TEAM): a scope
## (CommsScreen), two channel toggles, a speaker and a microphone whose red talk key hails. Until
## the Lab has made the Ring radio (S18) blank plates close its place (fitted).
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## True when the TEAM channel is selected (a team of ours is on the Ring's world).
var team_channel: bool = false


func bay_name() -> String:
	return "PORTAL_BAY_COMMS"
