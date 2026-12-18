extends RefCounted
## G13 slice 2 DEF-01 raids on links: discovery (seen), link raids, carrier loot / destroy (D12).
## STUB by WP6 with the frozen signatures; WP10 writes the bodies.


## Network13.tick, after Freight13 and FullFloor13 (only when the network is on).
static func tick(_w: SimWorld) -> void:
	pass


## True when side fid has found link link_id (sys_state.network13.seen[fid][link_id]).
static func seen(w: SimWorld, fid: int, link_id: int) -> bool:
	return w.sys_state.get("network13", {}).get("seen", {}).get(fid, {}).has(link_id)
