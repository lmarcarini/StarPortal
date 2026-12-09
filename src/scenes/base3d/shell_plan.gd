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

## Piece name -> Array[Transform3D]; every drawn piece has an entry, possibly empty.
var pieces: Dictionary[StringName, Array] = {}
## One Dictionary per site: {"room_id", "def_id", "cells": Rect2i, "ticks_left", "ticks_total",
## "fraction": 0 (just started) .. 1 (done)}.
var sites: Array[Dictionary] = []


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
