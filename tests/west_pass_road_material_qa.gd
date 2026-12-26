extends SceneTree
## Real West Pass breadcrumb ribbon, same terrain/route samples; texture upgrade
## must not alter vertices, triangle indices or feathered coverage.
const W=preload("res://scripts/worn_path.gd")
class Ground extends RefCounted:
	func ground_y(x:float,z:float)->float:
		return x*0.17+sin(z*0.13)*0.6
var checks:=0
var failed:=0
func expect(ok:bool,what:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",what)
func _initialize():call_deferred("run")
func digest(a:Variant)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(a));return h.finish().hex_encode()
func run()->void:
	var descent=load("res://scripts/valley.gd").pass_trail()
	var line:Array=[];var widths:Array=[]
	for p:Vector3 in descent:
		line.append(Vector3(p.x,p.z,-4.15 if p.x>-20.0 else p.y));widths.append(2.75)
	var parent:=Node3D.new();root.add_child(parent)
	W.guide_trail(parent,Ground.new(),line,widths)
	var node:MeshInstance3D=parent.get_node("FeatheredDryLoam")
	var a:=node.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var colors:PackedColorArray=a[Mesh.ARRAY_COLOR];var tangents:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
	var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	expect(digest(v)=="5f7d347f433c0d5858f48721b40ecb20ecc80bf093621da402210626f5a57a30","exact original ribbon positions")
	expect(digest(inds)=="42ff0d0b407ba6154f2b530d4ada353821a51a02a224546b35f84d0f8e2df38c","exact original triangle indices")
	expect(digest(colors)=="97396dea19aa06b5d0dae709cf169dfda219ff55d1d9196d666ff876b62e79a6","exact original feathered vertex colors")
	expect(v.size()==uv.size() and tangents.size()==v.size()*4,"actual mesh normal-map tangent basis")
	var all_uv:=true
	for i in v.size():all_uv=all_uv and uv[i].is_equal_approx(Vector2(v[i].x,v[i].z)*.83)
	expect(all_uv,"world-scale road UVs follow exact old route")
	expect(colors[0].a==0.0 and colors[colors.size()-1].a==0.0 and Array(colors).any(func(c):return c.a>.85),"original feathered alpha at edges and center")
	var m:ShaderMaterial=node.material_override
	expect(m.get_shader_parameter("road_color")==W.ROAD_COLOR and m.get_shader_parameter("road_normal")==W.ROAD_NORMAL and m.get_shader_parameter("road_roughness")==W.ROAD_ROUGHNESS,"all three existing PBR road assets bound")
	expect("hash_tile" not in m.shader.code and "NORMAL_MAP" in m.shader.code,"old stamped square print removed; normal detail present")
	expect(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"original overlay shadow policy preserved")
	print("WEST PASS ROAD QA ",checks-failed,"/",checks," vertices=",v.size()," triangles=",inds.size()/3,"; real render still needs display")
	parent.queue_free();await process_frame;quit(0 if failed==0 else 1)
