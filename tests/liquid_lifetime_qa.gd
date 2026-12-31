extends SceneTree
const L=preload("res://scripts/liquid/liquid.gd")
var checked:=0
var bad:=0
func check(ok:bool,label:String)->void:
	checked+=1
	if not ok:bad+=1;printerr("FAIL ",label)
func _initialize()->void:_go.call_deferred()
func _temp_material()->WeakRef:
	var mat:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="shader_type spatial; uniform int wet_count=0;"
	mat.shader=shader
	L.tell(mat)
	return weakref(mat)
func _go()->void:
	var p:=CharacterBody3D.new()
	root.add_child(p)
	var controller=L.one()
	await process_frame
	var max_callbacks:=0
	for i in 400:
		L.wade(p,.10,"water",.10,0.0)
		max_callbacks=maxi(max_callbacks,p.tree_exited.get_connections().size())
		controller._out(p)
	print("Repeated 400 water entries, highest tree-exit callback count=",max_callbacks)
	check(max_callbacks==1,"no accumulating callback per wade")
	check(p.tree_exited.get_connections().size()<=1,"dry actor holds at most one lifecycle callback")
	L.wade(p,.10,"water",.10,0.0)
	check(controller.steps.has(p),"real wade retained")
	check(p.has_meta(&"wading"),"wade gameplay metadata")
	p.free()
	check(controller.steps.is_empty(),"free while wet cleans steps")
	var held:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="shader_type spatial; uniform int wet_count=0;"
	held.shader=shader
	L.tell(held);L.tell(held)
	var refs:Array[WeakRef]=[]
	for i in 200:refs.append(_temp_material())
	var alive:=refs.filter(func(w):return w.get_ref()!=null).size()
	print("Retired temporary shader materials still alive=",alive," following 200 registrations")
	check(alive==0,"liquid registry no lifetime ownership")
	L.ring(Vector3.ZERO,.1)
	controller._process(.01)
	check(held.get_shader_parameter("wet_count")==24,"live material ring updates") # 400 wades leave last 24 rings
	check(L._told.size()==1,"retired registrations pruned; duplicate live one retained")
	print("QA ",checked-bad,"/",checked)
	quit(bad)
