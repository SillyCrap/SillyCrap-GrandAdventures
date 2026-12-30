extends SceneTree
const WATER=preload("res://scripts/world_water_contact.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;push_error(label)
func count(sfx:Node,key:String)->int:return sfx.played.count(key)
func surface(parent:Node3D,at:Vector3,painted:=false)->MeshInstance3D:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-2,0,-2),Vector3(2,0,-2),Vector3(2,0,2),Vector3(-2,0,-2),Vector3(2,0,2),Vector3(-2,0,2)]:
		st.set_normal(Vector3.UP);st.set_color(Color.WHITE);st.set_uv(Vector2(.5,.5));st.add_vertex(p)
	var m:=MeshInstance3D.new();m.mesh=st.commit();parent.add_child(m);m.position=at
	if painted:
		var paint:=ShaderMaterial.new();paint.shader=Shader.new();paint.shader.code="shader_type spatial; uniform float liquid_rings;";m.material_override=paint
	return m
func _run()->void:
	var world:=Node3D.new();root.add_child(world)
	var water:=WATER.new();world.add_child(water)
	water._visuals=false
	var a:=surface(world,Vector3.ZERO)
	var b:=surface(world,Vector3(8,0,0))
	var painted:=surface(world,Vector3(16,0,0),true)
	water._add(a,"tarn");water._add(b,"tarn");water._add(painted,"tarn")
	var sfx:=root.get_node("Sfx")
	var has_new:=ResourceLoader.exists("res://assets/sfx/ambient/contact_water_step_01.ogg")
	var step_key:="contact_water_step" if has_new else "drip"
	var splash_key:="contact_water_splash" if has_new else "plop"
	await physics_frame
	check(not water.step(Vector3(40,-.05,0),Vector3.FORWARD,RID()) and count(sfx,step_key)==0,"dry location cannot emit a water cue")
	var old:int=sfx.next
	check(water.step(Vector3(0,-.05,0),Vector3.FORWARD,RID()),"real native unpainted shallow foot contact succeeds")
	var p:AudioStreamPlayer3D=sfx.pool[old]
	check(count(sfx,step_key)==1 and p.playing and p.global_position==Vector3.ZERO and p.max_distance==16.0 and p.volume_db==-14.0,"quiet exact wet footstep "+("recorded clip" if has_new else "old drip fallback"))
	check(water.step(Vector3(.1,-.05,0),Vector3.FORWARD,RID()) and count(sfx,step_key)==1,"rapid same-cell physical step coalesces, not fake gameplay rejection")
	check(water.step(Vector3(-1.5,-.05,0),Vector3.FORWARD,RID()) and count(sfx,step_key)==2,"distinct physical wet foot contact audible")
	old=sfx.next
	check(water.crossing(Vector3(1.5,.5,1.5),Vector3(1.5,-.2,1.5),Vector3(0,-6,0),RID()),"actual downward wet boundary crossing")
	p=sfx.pool[old]
	check(count(sfx,splash_key)==1 and p.playing and p.global_position.distance_to(Vector3(1.5,0,1.5))<.001,"recorded splash or original plop exactly at wet impact")
	check(not water.crossing(Vector3(1.5,-.2,1.5),Vector3(1.5,.5,1.5),Vector3(0,5,0),RID()) and count(sfx,splash_key)==1,"upward non-impact does not play splash")
	check(water.crossing(Vector3(1.55,.5,1.55),Vector3(1.55,-.2,1.55),Vector3(0,-6,0),RID()) and count(sfx,splash_key)==1,"same-cell debris/impact burst coalesces")
	var roof:=StaticBody3D.new();world.add_child(roof);roof.position=Vector3(8,.035,0)
	var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.8,.06,.8);c.shape=shape;roof.add_child(c)
	await physics_frame;await physics_frame
	check(not water.step(Vector3(8,-.02,0),Vector3.FORWARD,RID()) and count(sfx,step_key)==2,"real solid cover rejects hidden water underneath")
	water._visuals=true
	check(water.crossing(Vector3(16,.5,0),Vector3(16,-.2,0),Vector3(0,-6,0),RID()),"existing painted native water path still succeeds")
	check(Liquid.splash_count==1 and count(sfx,splash_key)==1,"painted Liquid owns original splash; no duplicate recorded path")
	water._visuals=false
	await create_timer(.22).timeout
	check(water.step(Vector3(0,-.05,0),Vector3.FORWARD,RID()) and count(sfx,step_key)==3,"later separate cadence rearms local wet cell")
	await create_timer(.22).timeout
	var before:int=sfx.next
	for i in 26:water._contact_audio(Vector3(100+i*2.,0,100),.25,false)
	check(water._audio_recent.size()==24 and (sfx.next-before+32)%32==24,"global limit bounds many simultaneous wet cells and existing pool reuse")
	check(water.contact_count==7 and water.step_count==4 and water.impact_count==3,"audio adds no new physical contact or gameplay event")
	for v in sfx.pool:v.stop();v.stream=null
	sfx.contact_streams.clear()
	world.queue_free()
	await process_frame;await create_timer(.2).timeout
	print("SHALLOW_WATER_AUDIO_NATIVE ",checks-failures,"/",checks)
	quit(failures)
