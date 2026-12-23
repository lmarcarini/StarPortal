class_name WireDigest
extends RefCounted
## What the wire shows out of everything that happened (owner, 2026-12-23: too many
## notifications). Cards are only what needs the player, the most pressing first; one cause is
## one card. The rest is news: it shares one slim line ([WireNews]) and leaves by itself.
## Pure: built from the cards of [WireRules], changes nothing.
## Bible: docs/content/interface-reference.md section 4 (the wire)

## Kinds that wait on someone right now: they come after alarms and before warnings.
const PRESSING: Array[StringName] = [&"incoming_call", &"phone_call", &"opening_checklist"]
## Housekeeping: it can always wait, so it comes last whatever its severity, in this order.
const HOUSEKEEPING: Array[StringName] = [&"staff_unassigned", &"candidate_waiting"]
## A card of a kind here makes the kinds beside it redundant: they say the same thing.
const COVERS: Dictionary[StringName, Array] = {
	&"lab_idle": [&"research_done", &"new_research"],
	&"bankruptcy_countdown": [&"funds_red"],
}

## The cards, most pressing first.
var cards: Array[WireCardData] = []
## The news, newest first.
var news: Array[WireCardData] = []
## News a card already tells: it counts as read.
var read: Array[WireCardData] = []


## Sorts [param all] (from [method WireRules.cards]) into cards and news.
static func of(all: Array[WireCardData]) -> WireDigest:
	var digest: WireDigest = WireDigest.new()
	var covered: Array = _covered_kinds(all)
	var sites: Array[WireCardData] = []
	for card: WireCardData in all:
		if covered.has(card.kind):
			if WireRules.is_info_only(card):
				digest.read.append(card)
		elif WireRules.is_info_only(card):
			digest.news.append(card)
		elif card.kind == &"site_finished":
			sites.append(card)
		else:
			digest.cards.append(card)
	if sites.size() > 1:
		sites = [_group(sites)]
	digest.cards.append_array(sites)
	digest.cards.sort_custom(_more_pressing)
	return digest


## How pressing [param card] is, 0 the most.
static func rank(card: WireCardData) -> int:
	if card.severity == AlertEntry.ALARM:
		return 0
	if PRESSING.has(card.kind):
		return 1
	if HOUSEKEEPING.has(card.kind):
		return 4 + HOUSEKEEPING.find(card.kind)
	return 2 if card.severity == AlertEntry.WARN else 3


static func _covered_kinds(all: Array[WireCardData]) -> Array:
	var kinds: Array = []
	for card: WireCardData in all:
		if COVERS.has(card.kind):
			kinds.append_array(COVERS[card.kind])
	return kinds


## One card for the finished rooms [param sites] that need switching on or staff; its key
## opens the Base and dismissing it dismisses them all.
static func _group(sites: Array[WireCardData]) -> WireCardData:
	var card: WireCardData = WireCardData.new()
	card.kind = sites[0].kind
	card.tick = sites[0].tick
	card.severity = sites[0].severity
	card.icon_id = sites[0].icon_id
	card.title_key = sites[0].title_key
	card.group = sites
	card.cause = "|".join(sites.map(func(c: WireCardData) -> String: return c.key()))
	card.detail = "\n".join(sites.map(func(c: WireCardData) -> String: return c.detail))
	card.actions = [WireAction.go(&"go_to", &"go_to", ViewSwitcher.BASE)]
	return card


static func _more_pressing(a: WireCardData, b: WireCardData) -> bool:
	if rank(a) != rank(b):
		return rank(a) < rank(b)
	if a.tick != b.tick:
		return a.tick > b.tick
	return a.key() < b.key()
