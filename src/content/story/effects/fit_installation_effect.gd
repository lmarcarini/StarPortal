class_name FitInstallationEffect
extends EffectDef
## Fits an installation, already built and for free, to the rooms it belongs in (the Drone bay
## comes with the Survey Drone's research).
## Bible: docs/content/research-and-progression.md section 10 (E03)

## Installation id (an InstallationDef with [member InstallationDef.comes_built]).
@export var installation: StringName = &""


## Returns the installation id.
func get_references() -> Array[StringName]:
	return [installation]
