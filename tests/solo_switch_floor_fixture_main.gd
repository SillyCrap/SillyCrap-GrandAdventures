extends "res://scripts/main.gd"
## Only isolate initial world construction, title and world-wide polling.
## Actual play_as/_drive, sidekicks, menu pause, visual swap and ownership.
func _ready()->void:
 set_process(false);set_physics_process(false)
 level=MountainLevel.new()
 banner=Label.new();add_child(banner)
 stiffles=Pet.new();stiffles.setup(Characters.named("Stiffles"),"p1_")
 stiffles.position=Vector3(0,250.15,0);add_child(stiffles)
 larry=Pet.new();larry.setup(Characters.named("Larry"),"p2_")
 larry.position=Vector3(3,250.15,0);add_child(larry)
 _make_fixture_seat(stiffles,1)
 _sidekicks()
func _make_fixture_seat(p:Pet,slot:int):
 var pl:=Player.new()
 pl.slot=slot;pl.pet=p;pl.def=p.def;p.controlled=true;p.prefix="p%d_"%slot
 pl.cam=PetCamera.new().setup(p,p.prefix);add_child(pl.cam);pl.cam.set_physics_process(bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false)))
 pl.tag=Label.new();add_child(pl.tag)
 pl.map_notice=Label.new();add_child(pl.map_notice)
 players.append(pl)
 return pl
