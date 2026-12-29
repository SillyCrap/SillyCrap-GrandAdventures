extends SceneTree
## Actual authored Knives scene must expose a real local camera environment.
## This is a small contract check, not proof of native campaign admission.
const ROOM:=preload("res://dungeons/mountain_of_knives.tscn")
const LIGHTING:=preload("res://scripts/dungeons/dungeon_camera_lighting.gd")
var checks:=0
var fail:=0
func _initialize()->void:run.call_deferred()
func check(value:bool,label:String)->void:
 checks+=1;fail+=int(not value);print(("PASS " if value else "FAIL ")+label)
func run()->void:
 var room:=ROOM.instantiate() as Node3D
 root.add_child(room)
 check(room.has_method("get_dungeon_camera_environment"),"actual original room publishes native camera-only environment")
 if not room.has_method("get_dungeon_camera_environment"):quit(2);return
 var env:Environment=room.get_dungeon_camera_environment()
 check(is_instance_valid(env),"real authored per-room Environment")
 check(room.find_children("*","WorldEnvironment",true,false).is_empty(),"no global WorldEnvironment in authored room")
 check(room.find_children("*","Light3D",true,false).size()>0,"actual room retains its own practical lights and honey illumination")
 check(env.background_mode==Environment.BG_COLOR and env.ambient_light_source==Environment.AMBIENT_SOURCE_DISABLED and env.ambient_light_energy==0. and env.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED,"authored dark room disables broad ambient and sky light")
 var cam:=Camera3D.new();root.add_child(cam);cam.cull_mask=1<<7
 var other:=Camera3D.new();root.add_child(other)
 var prior:=Environment.new();cam.environment=prior;var other_env:=Environment.new();other.environment=other_env
 var sun:=DirectionalLight3D.new();root.add_child(sun);sun.light_cull_mask&=~(1<<7)
 var leases=LIGHTING.new()
 check(leases.acquire(cam,env,1<<7,[sun]),"actual native per-camera lease accepts authored source")
 check(cam.environment!=env and cam.environment.ambient_light_energy==0. and cam.environment.background_color==Color.BLACK,"camera receives separate dark duplicate, authored resource unchanged")
 check(other.environment==other_env,"other camera retains its own unrelated environment")
 check(leases.release(cam) and cam.environment==prior and other.environment==other_env,"native camera lease restores only its original owner")
 room.queue_free();cam.queue_free();other.queue_free();sun.queue_free();await process_frame
 print("KNIVES CAMERA CONTRACT ",checks-fail,"/",checks)
 quit(0 if fail==0 else 1)
