class_name LoadingTips
extends RefCounted
## The tips on the loading screen: how the base, the Ring and the trips work, one a load. They
## never name a people, a place, a document's answer or a turn of the story, since a new player
## reads them before the first call.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## How many tips there are: LOADING_TIP_1 to this one in localization/core.csv.
const COUNT: int = 14
const _KEY: String = "LOADING_TIP_%d"


## Every tip's text key.
static func keys() -> Array[StringName]:
	var out: Array[StringName] = []
	for number: int in range(1, COUNT + 1):
		out.append(StringName(_KEY % number))
	return out


## A tip picked with [param rng], never [param last] (the one shown before; &"" for none).
static func pick(rng: RandomNumberGenerator, last: StringName) -> StringName:
	var left: Array[StringName] = keys()
	left.erase(last)
	return left[rng.randi_range(0, left.size() - 1)]
