class_name ShellPlan
extends RefCounted
## The result of ShellRules.build(): for one level of the base, the transforms to draw for each
## piece (by piece name: the BaseKit names plus ROCK and SITE_OUTLINE below), and one record per
## construction site for the labels a later card draws.
## Design: docs/content/base-3d.md sections 2 and 3

## A dark block of undug rock (the ring just outside the level's grid).
const ROCK: StringName = &"rock"
## One strip of a site's hazard outline (a unit strip, scaled by its transform).
const SITE_OUTLINE: StringName = &"site_outline"

## Dark rough concrete under a dug cell that holds no room.
const BARE_FLOOR: StringName = &"bare_floor"
## A closed door leaf (sealed blast door or bulkhead), lit red.
const DOOR_SLAB: StringName = &"door_slab"
## A cable tray along the top of a corridor wall.
const CABLE_TRAY: StringName = &"cable_tray"
## A lift shaft post (one per footprint corner) and its platform (unit box, scaled).
const LIFT_POST: StringName = &"lift_post"
const LIFT_PLATFORM: StringName = &"lift_platform"
## The upper landing of a stairs room (unit box, scaled).
const STAIR_LANDING: StringName = &"stair_landing"

## The pieces ShellMeshes makes (not in the kit).
const OWN_PIECES: Array[StringName] = [
	BARE_FLOOR, DOOR_SLAB, CABLE_TRAY, LIFT_POST, LIFT_PLATFORM, STAIR_LANDING
]

## Piece name -> Array[Transform3D]; every drawn piece has an entry, possibly empty.
var pieces: Dictionary[StringName, Array] = {}
## One Dictionary per site: {"room_id", "def_id", "cells": Rect2i, "ticks_left", "ticks_total",
## "fraction": 0 (just started) .. 1 (done)}.
var sites: Array[Dictionary] = []
## One Dictionary per door drawn: {"bulkhead": bool, "cell", "side" (BaseKit side; 0 for a
## bulkhead's cell centre), "blast": bool, "sealed": bool, "piece": the frame piece}.
var doors: Array[Dictionary] = []


## The transforms of [param piece] (empty when the piece is not used).
func of(piece: StringName) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if not pieces.has(piece):
		return out
	for xf: Transform3D in pieces[piece]:
		out.append(xf)
	return out


## How many of [param piece] are placed.
func count(piece: StringName) -> int:
	return 0 if not pieces.has(piece) else pieces[piece].size()


## Adds a transform of [param piece].
func add(piece: StringName, xf: Transform3D) -> void:
	if not pieces.has(piece):
		pieces[piece] = []
	pieces[piece].append(xf)
