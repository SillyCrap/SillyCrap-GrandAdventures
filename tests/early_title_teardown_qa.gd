extends SceneTree
## Deferred world setup must tolerate immediate title/quit scene removal.
func _initialize()->void:run.call_deferred()
func run()->void:
 var stage:=Node3D.new()
 root.add_child(stage)
 load("res://scripts/upper_route_checkpoints.gd").install(stage)
 load("res://scripts/regional_power_ups.gd").install(stage)
 stage.queue_free()
 for i in 4:await physics_frame
 print("EARLY TITLE TEARDOWN PASS")
 quit()
