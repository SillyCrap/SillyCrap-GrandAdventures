extends SceneTree
const ACTOR=preload("res://scripts/world/jinx_encounter.gd")
func _initialize():call_deferred("run")
func run():
 var a:=ACTOR.new()
 # Detached animation rig fixture, not creature art.
 var visual:=Node3D.new();visual.name="Visual";a.add_child(visual)
 var ap:=AnimationPlayer.new();a.add_child(ap)
 var lib:=AnimationLibrary.new()
 var walk:=Animation.new();walk.length=1.0;walk.loop_mode=Animation.LOOP_LINEAR
 var track:=walk.add_track(Animation.TYPE_VALUE)
 walk.track_set_path(track,NodePath("Visual:position"))
 walk.track_insert_key(track,0.,Vector3.ZERO)
 walk.track_insert_key(track,1.,Vector3(1,0,0))
 lib.add_animation("run",walk);lib.add_animation("emerge",walk.duplicate())
 ap.add_animation_library("",lib)
 a.clip=ap;a.run_clip="run";a.emerge_clip="emerge"
 a.phase="inactive" # don't mount production encounter
 root.add_child(a)
 a.set_physics_process(false)
 a._select_pose("run")
 var prior:=visual.position.x;var changes:=0;var roots:=0
 # Exact production pose method at 60Hz; body translation independent.
 for i in range(1,61):
  var old:=a.position
  a.position.x+=.01
  if a.position!=old:roots+=1
  a._sample_pose(1./60.,true)
  if absf(visual.position.x-prior)>.0001:changes+=1;prior=visual.position.x
 print("JINX POSE visual changes=",changes," root movement ticks=",roots)
 a.free();quit(0 if changes==8 and roots==60 else 1)
