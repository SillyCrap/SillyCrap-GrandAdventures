extends SceneTree

class High extends Node3D:
 func land_face_y(_x:float,_z:float)->float:return 0.
class Level extends Node3D:
 var high:=High.new()
 var campfires:Array=[]
 func _ready():add_child(high)
class Host extends Node3D:
 var state:=1
 var guest:=false
 var net=null
 var exploration_map=null
 var players:Array=[]
 var level:=Level.new()
 func _ready():add_child(level)
var checks:=0
func _initialize():run.call_deferred()
func verify(condition:bool):
 assert(condition)
 checks+=1
func run():
 var game:=Host.new();root.add_child(game)
 var d=load("res://scripts/snow_enemy_encounters.gd").new().setup(game,19);game.add_child(d);d.set_physics_process(false)
 var id:="snow_east_approach"
 d._select_stretch(id)
 verify(d.encounter_status()[id].reason=="no_supported_road_retry")
 verify(d.encounter_status()[id].attempts==1)
 for i in 120:d._select_stretch(id)
 verify(d.encounter_status()[id].attempts==1 and d.selected_stretch(id).is_empty())
 # The native actual collision arrives later, still on explicit authored road bands.
 var deck:=StaticBody3D.new();deck.name="Ground";game.level.high.add_child(deck)
 var col:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(800,.3,1200);col.shape=box;col.position=Vector3(0,-.15,-500);deck.add_child(col)
 for i in 3:await physics_frame
 d.clock=2.01;d._select_stretch(id)
 verify(d.encounter_status()[id].reason=="selected_waiting_for_entry")
 verify(d.encounter_status()[id].attempts==2 and not d.selected_stretch(id).is_empty())
 verify(d.pack_for(id).is_empty()) # no automatic spawn
 var selected:Dictionary=d.selected_stretch(id)
 verify(d._stretch_supported(selected))
 for safe in d.SAFE_EXCLUSIONS:verify(not selected.bounds.grow(d.EXIT_MARGIN).intersects(safe))
 # A permanently unavailable separate region gives three attempts and quiet fail-closed.
 deck.queue_free()
 for i in 3:await physics_frame
 var west:="snow_west_approach"
 d.clock=3.;d._select_stretch(west)
 d.clock=5.01;d._select_stretch(west)
 d.clock=7.02;d._select_stretch(west)
 verify(d.encounter_status()[west].attempts==3)
 verify(d.encounter_status()[west].reason=="no_supported_road")
 d.clock=100.;d._select_stretch(west)
 verify(d.encounter_status()[west].attempts==3 and d.selected_stretch(west).is_empty())
 game.guest=true
 verify(d.encounter_status()[id].reason=="offline_local_play_only")
 print("SNOW PREFLIGHT RECOVERY ",checks,"/",checks," native exact support queries; no actor spawned")
 quit()
