extends Node
func _ready():call_deferred("run")
func run():
 var g=load("res://tests/rosterall_actual_fixture_main.gd").new()
 get_tree().root.add_child(g);get_tree().current_scene=g
 var p=g.player(1).pet
 for i in 35:await get_tree().physics_frame
 if not p.is_on_floor():print("honey fixture no floor");get_tree().quit(2);return
 var arrival=load("res://scripts/props/honey_arrival.gd").bring(p)
 var at:=Vector3.INF
 for i in 130:
  await get_tree().physics_frame
  if is_instance_valid(arrival) and arrival._did>0 and not at.is_finite():at=arrival.global_position
 var ok:bool=at.is_finite() and absf(at.y-250.)<.1 and not p.dozing and p.visible and not is_instance_valid(arrival)
 print("THREADED HONEY ARRIVAL ",ok," floor=",at," visible=",p.visible," dozing=",p.dozing)
 get_tree().quit(0 if ok else 1)
