extends Node3D
## Jade Valley (docs/WORLD_ROUTE.md, stop 3): puts it all into the game, and answers for it.
## What's where: jade_land.gd (the ground, the river and the waterfall), jade_town.gd (the walls, the streets and the houses), jade_yard.gd (the
## playground, the stalls and everything that stands about), jade_folk.gd (who lives there and what they get up to).
##
## The land's set into the old one: terrain.gd leaves a hole where jade_land.covers() says.

const LAND := preload("res://scripts/world/jade_land.gd")
const TOWN := preload("res://scripts/world/jade_town.gd")

var land: Node3D
var _home_pending:Array=[]
var made := {}                       # what jade_town.gd and jade_yard.gd built, by name


func build(_level,stream_options:Dictionary={},defer_detail:=false) -> Node3D:
	_land_phase()
	_town_phase(stream_options,defer_detail)
	_lantern_phase()
	return self

func _land_phase()->void:
	name = "JadeValley"
	land = LAND.land().build(); land.name = "JadeLand"; add_child(land); HoneyBog.no_shade(land)

func _town_phase(stream_options:Dictionary,defer_detail:bool)->void:
	made = TOWN.build(self, LAND.ground_y,stream_options,defer_detail,_home_pending)

func _lantern_phase()->void:
	add_child(SkyLanterns.new().build(Vector3(-119.0, LAND.TOWN, -76.0)).with_near_spill(1))


## The houses you can go into.
func houses() -> Array: return TOWN.HOUSES.filter(func(h):return made.has(h[0])).map(func(h): return made[h[0]])

func home_detail_pending()->bool:return not _home_pending.is_empty()

func home_detail_step()->void:
	if _home_pending.is_empty():return
	_home_pending.pop_front().call()
	if not _home_pending.is_empty():return
	load("res://scripts/world/jade_yard.gd").market_strings(made)
	# Return to the original assembly order without replacing any existing
	# walls, opening props, roads or actors.
	var order:Array=["Walls"]
	for h in TOWN.HOUSES:order.append(h[0])
	var at:int=made.Walls.get_index()
	for h in TOWN.HOUSES:
		at+=1;move_child(made[h[0]],at)
	for key in made:
		if not key in order:order.append(key)
	var all:=made.duplicate(false);made.clear()
	for key in order:made[key]=all[key]

