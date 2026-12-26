extends "res://scripts/main.gd"
func _ready()->void:state=State.PLAYING
func _process(_dt:float)->void:pass
func _exit_tree()->void:pass
func add_test_seat(slot:int,remote:=false,device:=-1)->Pet:
 var p:=Pet.new();p.setup(Characters.of(slot),"p%d_"%slot);p.controlled=true
 p.position=Vector3(100+slot,2,0);add_child(p);p.set_physics_process(false)
 var pl:=Player.new();pl.slot=slot;pl.pet=p;pl.remote=remote;pl.device=device
 pl.view=PLAYER_VIEW_PANEL.new();add_child(pl.view);pl.view.position=Vector2((slot-1)*440,0);pl.view.size=Vector2(440,290)
 players.append(pl)
 if slot==1:stiffles=p
 elif slot==2:larry=p
 return p
