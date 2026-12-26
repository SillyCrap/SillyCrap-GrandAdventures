extends Node3D
class_name Ridge
## Cloud Dock's plateau, up the east ridge over the farm terraces, and the dolphin that calls there. The ground is scripts/world/dock_land.gd, what stands on it
## dock_place.gd, who's about dock_folk.gd (docs/cloud-dock.md). The way up from the farm is the farm's own (scripts/world/farm_land.gd, CLIFF_PATH): it comes in on the south side.

const PEAK := [44.0, -70.0, 66.0, -48.5, 32.0]     # x0, z0, x1, z1, how high (the yard)

var place: Node3D
var tower: Node3D                                   # the lookout
var dock: Node3D                                    # the main wharf
var crane: Node3D                                   # the one with the wheel you run in
var ferry: DolphinFerry


static func lay_ridge(level) -> void:
	level.ground(Vector3(PEAK[0], PEAK[4], PEAK[1]), Vector3(PEAK[2], PEAK[4], PEAK[3]))


var _resident:=false
var _building:=false
var _poll:=0.
var _level:Node
var _proxy:Node3D
const DOCK_PLACE=preload("res://scripts/world/dock_place.gd")
const DOCK_LAND=preload("res://scripts/world/dock_land.gd")
const BATCH=preload("res://scripts/visual/timber_batch.gd")
static func point_near(at:Vector3)->bool:
	return at.is_finite() and absf(at.y-32.)<=52. and DOCK_LAND.BOX.grow(85.).has_point(Vector2(at.x,at.z))
func is_resident()->bool:return _resident
func cold_checkpoint_sites()->Array:return [] if _resident else ["cloud_dock","medusa_shrine"]
func build(level, legacy_ferry:=true,interest:Dictionary={}) -> Ridge:
	name = "Ridge"
	_level=level
	if not interest.is_empty() and not Array(interest.get("points",[])).any(func(at):return point_near(at)):
		_proxy=_vista();add_child(_proxy)
		return self
	_construct_place()
	if legacy_ferry:
		var berth := Vector3(58.0, PEAK[4] + 0.15, PEAK[1] - 9.0)
		ferry = DolphinFerry.new().build(null, berth, Vector3(2.0, MountainLevel.SUMMIT.y + 17.0, -172.0), Vector3(58.0, PEAK[4], PEAK[1] + 1.5), Vector3(4.0, MountainLevel.SUMMIT.y, -171.0))
		add_child(ferry)
	return self
func _construct_place()->void:
	place=DOCK_PLACE.new().build(_level);add_child(place)
	tower=place.made.Lookout;dock=place.made.Main;crane=place.made.get("Crane")
	_resident=true
func _vista()->Node3D:
	var far:=Node3D.new();far.name="CloudMainlandVista"
	var timbers=BATCH.new(32.)
	var material:=StandardMaterial3D.new();material.albedo_color=Color("#c5b6a4")
	for row:Array in DOCK_PLACE.HOUSES:
		var at:=Vector3(row[1].x,row[4]+.02,row[1].y);var plan:Dictionary=row[3];var axis:=Basis(Vector3.UP,deg_to_rad(row[2]))
		var w:float=float(plan.get("bays",2))*float(plan.get("bay",2.4))
		var d:float=float(plan.get("deep",2))*float(plan.get("bay",2.4))
		var floors:int=int(plan.get("storeys",1));var height:float=float(plan.get("high",2.95))
		for i in floors:
			timbers.box(at+Vector3.UP*(height*(float(i)+.5)),Vector3(w,height-.1,d),material,axis)
			timbers.box(at+Vector3.UP*(height*float(i)),Vector3(w+.2,.19,d+.2),Mats.dark_wood(),axis)
			for x in [-.23,.23]:timbers.box(at+axis*Vector3(x*w,height*float(i)+1.5,d*.5+.04),Vector3(w*.2,.9,.05),Mats.lantern_paper(),axis)
		var roof:=Architecture.roof(w,d,1.5,.8,.55,Mats.roof(plan.get("tiles","red")),Vector2i(5,3))
		roof.position=at+Vector3.UP*height*floors;roof.rotation.y=deg_to_rad(row[2]);far.add_child(roof)
		for mesh in roof.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	timbers.install(far,"CloudDockVista",false)
	return far
func _process(dt:float)->void:
	if _resident or _building or not is_instance_valid(_proxy):return
	_poll-=dt
	if _poll>0.:return
	_poll=.25
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing():return
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and point_near(pet.global_position):
			_building=true
			_hydrate.call_deferred(host)
			return
func _hydrate(host:Node)->void:
	if not is_instance_valid(host) or not is_inside_tree():return
	_construct_place()
	if is_instance_valid(_proxy):_proxy.queue_free();_proxy=null
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(host) or not is_inside_tree():return
	await load("res://scripts/upper_route_checkpoints.gd").install(host.level,["cloud_dock","medusa_shrine"])
	if is_instance_valid(host.folk):host.folk.install_dock_folk(self)
	_building=false
