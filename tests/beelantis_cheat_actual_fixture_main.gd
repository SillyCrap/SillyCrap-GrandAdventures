extends "res://scripts/main.gd"
## Isolate full-world build, keep the real Main cheat/menu/seat methods,
## original real gate at its authored transform, exact city builder and pets.
const ROYAL_PATH:=preload("res://scripts/bee_latis_path.gd")
class FixtureLevel extends MountainLevel:
 func drawn_ground_y(_x:float,_z:float)->float:return -INF
var gate:Node3D
func _ready()->void:
 set_process(false);set_physics_process(false);name="Main";state=State.PLAYING
 level=FixtureLevel.new();add_child(level)
 banner=Label.new();add_child(banner)
 var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var shape:=BoxShape3D.new()
 shape.size=Vector3(18,1,18);col.shape=shape;floor.position=Vector3(0,249.5,0)
 floor.add_child(col);level.add_child(floor)
 gate=load("res://scripts/bee_latis_gate.gd").new();gate.name="GrandBeeLatisGate";gate.position=ROYAL_PATH.ORIGIN;gate.rotation.y=ROYAL_PATH.YAW;level.add_child(gate)
 story=Story.new().setup(self);add_child(story);story.set_process(false);story.set_physics_process(false)
 stiffles=Pet.new();stiffles.setup(Characters.named("Stiffles"),"p1_")
 stiffles.position=Vector3(0,250.15,0);add_child(stiffles)
 larry=Pet.new();larry.setup(Characters.named("Larry"),"p2_")
 larry.position=Vector3(4,250.15,0);add_child(larry)
 _make_fixture_seat(stiffles,1);_make_fixture_seat(larry,2)
 _sidekicks()
 pause=PauseMenu.new().setup(self);add_child(pause);menus[1]=pause
func _make_fixture_seat(p:Pet,slot:int):
 var pl:=Player.new()
 pl.slot=slot;pl.pet=p;pl.def=p.def;p.controlled=true;p.prefix="p%d_"%slot;p.forced={"move":Vector3.ZERO}
 pl.cam=PetCamera.new().setup(p,p.prefix);add_child(pl.cam);pl.cam.set_physics_process(false);pl.cam.set_process(false)
 pl.tag=Label.new();add_child(pl.tag);pl.map_notice=Label.new();add_child(pl.map_notice)
 players.append(pl)
 return pl
