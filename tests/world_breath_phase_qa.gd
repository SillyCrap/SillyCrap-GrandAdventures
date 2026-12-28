extends SceneTree
const B=preload("res://scripts/dungeons/dungeon_world_breath.gd")
class EnvTarget extends Node:
	var amount:=0.0
	var outward:=0.0
	func set_dungeon_breath(pressure:float,exhaling:float)->void:
		amount=pressure;outward=exhaling
var count:=0
var fail:=0
func check(ok:bool,name:String)->void:
	count+=1
	if ok:print("PASS ",name)
	else:fail+=1;push_error(name)
func _initialize()->void:call_deferred("run")
func run()->void:
	check(B.sample_phase(0.)==Vector3(0.,1.,0.),"starts at rest inhale")
	check(is_equal_approx(B.sample_phase(2.).x,0.5),"smooth halfway inhale")
	check(B.sample_phase(4.)==Vector3(1.,0.,1.),"hold starts at full inhale")
	check(B.sample_phase(5.99)==Vector3(1.,0.,1.),"full two second hold")
	check(B.sample_phase(6.)==Vector3(1.,-1.,2.),"begin exhale without jump")
	check(is_equal_approx(B.sample_phase(9.).x,.5),"six second exhale")
	check(absf(B.sample_phase(11.999).x)<.0001,"full exhale ends smoothly")
	check(B.sample_phase(12.)==B.sample_phase(0.),"cycle seamless")
	check(B.sample_phase(INF)==Vector3.ZERO,"nonfinite phase no propagation")
	var effect=B.new();root.add_child(effect)
	var overlay=effect.get_child(0)
	check(not overlay.visible and overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE,"hidden default and noninteractive")
	effect.set_enabled(true);check(not overlay.visible,"no actor mask no effect")
	check(not effect.set_actor_protection([]),"empty mask fails closed")
	check(not effect.set_actor_protection([Rect2(-.2,0.,.3,.3)]),"offscreen invalid mask refused")
	check(effect.set_actor_protection([Rect2(.35,.2,.2,.55)]),"conservative mask accepted")
	check(overlay.visible,"effect visible only with valid mask")
	check(effect.set_ground_heat_region(Rect2(.05,.55,.9,.4)),"valid local ground region")
	check(not effect.set_ground_heat_region(Rect2(.0,.5,1.0,.8)),"offscreen heat rect refused")
	var env_target=EnvTarget.new();root.add_child(env_target)
	check(effect.bind_environment(env_target),"common actual environment visual seam")
	var unrelated=Node.new();check(not effect.bind_environment(unrelated),"no arbitrary callback on unrelated node");unrelated.free()
	effect.set_visual_phase(5.);check(overlay.material.get_shader_parameter("breathing")==1.,"shader held phase actual")
	check(env_target.amount==1. and env_target.outward==0.,"hold enforces environment pressure and no exhale")
	effect.set_visual_phase(2.);check(overlay.material.get_shader_parameter("flow_direction")==1. and env_target.outward==0.,"inhale direction is inward on view and haze")
	effect.set_visual_phase(9.);check(overlay.material.get_shader_parameter("flow_direction")==-1. and env_target.outward==1.,"exhale direction is outward on view and haze")
	var other=B.new();root.add_child(other);other.set_enabled(true);other.set_actor_protection([Rect2(.1,.2,.2,.3)])
	check(other.get_child(0).material!=overlay.material,"separate view instances do not share actor mask material")
	check(other.get_child(0).material.get_shader_parameter("actor_rects")[0]!=overlay.material.get_shader_parameter("actor_rects")[0],"split viewport different masks retained")
	other.queue_free()
	var s=Shader.new();s.code="shader_type spatial; uniform float breath;";var m=ShaderMaterial.new();m.shader=s
	check(effect.bind_mist_material(m),"real material instance seam accepts existing uniform")
	check(not effect.bind_mist_material(m,&"missing"),"does not invent missing uniform")
	effect.set_visual_phase(9.);check(is_equal_approx(m.get_shader_parameter("breath"),.5),"mist follows breath")
	for i in 4:await process_frame
	check(not overlay.visible,"stale actor projection stops effect")
	effect.set_enabled(false);check(not overlay.visible and not effect.is_processing(),"disabled no per-frame update")
	print("WORLD BREATH NATIVE ",count-fail,"/",count);quit(0 if fail==0 else 1)
