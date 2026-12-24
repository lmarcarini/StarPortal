class_name DroneSetPieceLayer
extends DroneSetLayer
## The hand-placed set piece of an authored world, named by the WorldDef's set piece id: SILL's
## carved slab, MILESTONE's bronze pegs, GLASSFIELD's glass ring, BELLWORKS' bells, LANTERN's
## platform, SHRINE's mouthless figures, CROWN's garden dome, THRESHOLD's lights in deep water
## CENOTAPH's markers and DISTAFF's burned streets. Procedural worlds have none (an empty id places
## nothing). Runs after the layers that place props and before the Ring's site, which may re-aim
## the camera.
## Bible: docs/content/act1-locations.md section 6 (way 2, authored set pieces)


func layer_id() -> StringName:
	return &"set_piece"


func apply(facts: WorldFacts, rng: RandomNumberGenerator, spec: DroneSetSpec) -> void:
	match facts.set_piece:
		&"sill_slab":
			DroneSetPieceSites.sill_slab(rng, spec)
		&"milestone_pegs":
			DroneSetPieceSites.milestone_pegs(rng, spec)
		&"glass_ring":
			DroneSetPieceSites.glass_ring(rng, spec)
		&"bellworks_bells":
			DroneSetPieceSites.bellworks_bells(rng, spec)
		&"lantern_platform":
			DroneSetPieceSites.lantern_platform(spec)
		&"shrine_figures":
			DroneSetPieceSitesB.shrine_figures(rng, spec)
		&"crown_dome":
			DroneSetPieceSitesB.crown_dome(rng, spec)
		&"threshold_deep":
			DroneSetPieceSitesB.threshold_deep(rng, spec)
		&"cenotaph_markers":
			DroneSetPieceSitesB.cenotaph_markers(rng, spec)
		&"burned_city":
			DroneSetPieceSitesB.burned_city(rng, spec)
