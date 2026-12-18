extends RefCounted
## G13 slice 2 LOG-01e freight: standing orders (network13_keep), shipments (network13_ship), suggested plans (D3, D7, D15).
## STUB by WP6 with the frozen signatures; WP8b writes the bodies. Surface intake for orders runs in Stock13.intake.

const NOT_BUILT := "Not built yet."


static func validate(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> String:
	return NOT_BUILT


static func apply(_w: SimWorld, _cmd: Dictionary, _entrance: Dictionary) -> void:
	pass


## Network13.tick, after the slice 1 steps (only when the network is on).
static func tick(_w: SimWorld) -> void:
	pass


## Trips13 tells the shipment of a carrier trip what happened (`what`: a phase or "held" / "failed" / "delivered").
static func on_trip_event(_w: SimWorld, _trip: Dictionary, _what: String) -> void:
	pass
