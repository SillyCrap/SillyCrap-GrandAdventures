extends "res://scripts/main.gd"
## Native original roster, menu and Pet actors only; no full-world load.
class FixtureLevel extends MountainLevel:
 func drawn_ground_y(_x:float,_z:float)->float:return -INF
class ClockKeeper extends RefCounted:
 var clock=preload("res://scripts/slug_encounter.gd").new()
class ClockCavern extends RefCounted:
 var keeper=ClockKeeper.new()
class GoldenRoute extends Node3D:
 var cavern=ClockCavern.new()
var golden:GoldenRoute
func _ready()->void:
 set_process(false);set_physics_process(false);name="Main";state=State.PLAYING
 level=FixtureLevel.new();add_child(level)
 golden=GoldenRoute.new();golden.name="GoldenHoneyRoute";level.add_child(golden)
 banner=Label.new();add_child(banner)
 var floor:=StaticBody3D.new();var col:=CollisionShape3D.new();var shape:=BoxShape3D.new()
 shape.size=Vector3(18,1,18);col.shape=shape;floor.position=Vector3(0,249.5,0)
 floor.add_child(col);level.add_child(floor)
 stiffles=Pet.new();stiffles.setup(Characters.named("Stiffles"),"p1_")
 stiffles.position=Vector3(0,250.15,0);add_child(stiffles)
 larry=Pet.new();larry.setup(Characters.named("Larry"),"p2_")
 larry.position=Vector3(4,250.15,0);add_child(larry)
 _make_fixture_seat(stiffles,1);_make_fixture_seat(larry,2)
 _sidekicks()
 net=NetCoop.new().setup(self) # no listener or socket; host/join must reject before network opens
 pause=PauseMenu.new().setup(self);add_child(pause);menus[1]=pause
func _make_fixture_seat(p:Pet,slot:int):
 var pl:=Player.new()
 pl.slot=slot;pl.pet=p;pl.def=p.def;p.controlled=true;p.prefix="p%d_"%slot;p.forced={"move":Vector3.ZERO}
 pl.cam=PetCamera.new().setup(p,p.prefix);add_child(pl.cam);pl.cam.set_physics_process(false);pl.cam.set_process(false)
 pl.tag=Label.new();add_child(pl.tag);pl.map_notice=Label.new();add_child(pl.map_notice)
 players.append(pl)
 return pl
