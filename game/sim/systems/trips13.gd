extends RefCounted
## G13 "send this vehicle to bunker B" trips (CONTRACTS C4, C7). WP1 created the stub with the frozen signatures;
## WP2b owns the file from `fact wp1.done` and writes the phases, reservations, reroute and cancel.
## Calls back into G13 through SimWorld.Network13 (no cyclic preload): SimWorld.Network13.Links13.usable(w, link) etc.

const KEY := "network13"


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return "Not built yet."


static func apply(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> void:
	pass


## Every trip, in ascending id order (WP2b).
static func tick(_w: SimWorld) -> void:
	pass


## A link was cut at tile `at`: trips ahead of the cut stop and wait (WP2b).
static func on_cut(_w: SimWorld, _link: Dictionary, _at: int) -> void:
	pass


## A link is gone for good (WP2b).
static func on_link_lost(_w: SimWorld, _link_id: int) -> void:
	pass


## Called by Network13.on_entrance_destroyed after the bunker record, its portals and its reservations are gone (WP2b).
static func on_entrance_destroyed(_w: SimWorld, _entrance: Dictionary, _killer: int) -> void:
	pass
