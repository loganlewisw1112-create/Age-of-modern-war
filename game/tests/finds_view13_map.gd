extends Node2D
## A stand-in for the match view in test_finds_view13.gd: a world, a player and whether the world may be read now.
var world: SimWorld
var _world: SimWorld:
	get:
		return world
var player_fid := 0
var free_now := true


func world_readable() -> bool:
	return free_now
