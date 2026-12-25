extends Node3D
## Jade Valley (docs/WORLD_ROUTE.md, stop 3): puts it all into the game, and answers for it.
## What's where: jade_land.gd (the ground, the river and the waterfall), jade_town.gd (the walls, the streets and the houses), jade_yard.gd (the
## playground, the stalls and everything that stands about), jade_folk.gd (who lives there and what they get up to).
##
## The land's set into the old one: terrain.gd leaves a hole where jade_land.covers() says.

const LAND := preload("res://scripts/world/jade_land.gd")
const TOWN := preload("res://scripts/world/jade_town.gd")

var land: Node3D
var made := {}                       # what jade_town.gd and jade_yard.gd built, by name


func build(_level,stream_options:Dictionary={}) -> Node3D:
	name = "JadeValley"
	land = LAND.land().build(); land.name = "JadeLand"; add_child(land); HoneyBog.no_shade(land)
	made = TOWN.build(self, LAND.ground_y,stream_options)
	add_child(SkyLanterns.new().build(Vector3(-119.0, LAND.TOWN, -76.0)).with_near_spill(1))
	return self


## The houses you can go into.
func houses() -> Array: return TOWN.HOUSES.map(func(h): return made[h[0]])
