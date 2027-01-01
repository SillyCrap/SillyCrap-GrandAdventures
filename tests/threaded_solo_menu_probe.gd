extends Node
## Real existing menu and actual Main roster actors on an isolated native floor.
func _ready():call_deferred("run")
func run():
 var g=load("res://tests/rosterall_actual_fixture_main.gd").new()
 get_tree().root.add_child(g);get_tree().current_scene=g
 var p2=g.player(2);g.players.erase(p2);p2.pet.controlled=false;g._sidekicks()
 for i in 40:await get_tree().physics_frame
 var p=g.player(1)
 if not p.pet.is_on_floor():print("MENU FIXTURE not grounded");get_tree().quit(2);return
 var menu=g.pause
 menu.open(1);menu._show("chars")
 await get_tree().create_timer(.3,true).timeout
 var roster=load("res://scripts/dev_cheats.gd").roster_entries(g,1)
 var i:int=roster.find_custom(func(d):return d.name=="Larry")
 if i<0:get_tree().quit(2);return
 menu._char(i,0)
 var before:Vector3=p.pet.global_position
 var paused_before=get_tree().paused
 menu.pick_button.pressed.emit()
 for n in 30:await get_tree().physics_frame
 var passed:bool=paused_before and not get_tree().paused and not menu.is_open() and p.pet==g.larry and p.pet.is_on_floor() and p.pet.global_position.distance_to(before)<.5
 print("THREADED SOLO MENU actual paused picker ",passed," paused_before=",paused_before," current=",p.pet.char_name," floor=",p.pet.is_on_floor())
 get_tree().quit(0 if passed else 1)
