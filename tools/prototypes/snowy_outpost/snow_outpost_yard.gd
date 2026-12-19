extends Node3D
## Optional outpost interaction: rolling snowball, short tracks, and one shared rebuild counter.
const Snow = preload("./snow_ball_state.gd")
signal rebuilt(total: int)
var state := Snow.new()
var heroes: Array[CharacterBody3D] = []
var floor_height: Callable
var orb: MeshInstance3D
var trail_marks: Array[MeshInstance3D] = []
var mark_index := 0
var mark_dist := 0.0
var powder := StandardMaterial3D.new()
func _ready() -> void:
	powder.albedo_color=Color("#dce9f0")
	powder.roughness=0.94
	orb=MeshInstance3D.new()
	var ball:=SphereMesh.new()
	ball.radius=1.0
	ball.height=2.0
	ball.radial_segments=16
	ball.rings=8
	orb.mesh=ball
	orb.material_override=powder
	add_child(orb)
	var indent:=powder.duplicate() as StandardMaterial3D
	indent.albedo_color=Color("#b5cbd8")
	var rut:=CylinderMesh.new()
	rut.top_radius=0.15
	rut.bottom_radius=0.15
	rut.height=0.012
	rut.radial_segments=7
	for i in 24:
		var mark:=MeshInstance3D.new()
		mark.mesh=rut
		mark.material_override=indent
		mark.hide()
		add_child(mark)
		trail_marks.append(mark)
func _physics_process(delta:float) -> void:
	var shove:=Vector2.ZERO
	var before:=state.spot
	for hero in heroes:
		if not is_instance_valid(hero): continue
		var p:=to_local(hero.global_position)
		var away:=before-Vector2(p.x,p.z)
		if absf(p.y-_height(before))>0.63 or away.length()>state.radius+0.48 or away.length()<0.01: continue
		var v:=global_basis.inverse()*hero.velocity
		var planar:=Vector2(v.x,v.z)
		var approach:=planar.dot(away.normalized())
		if approach>0.20: shove+=away.normalized()*minf(1.0,approach/2.0)
	var powder_patch:=absf(before.y-0.7)<0.90
	var done:=state.tick(delta,shove,powder_patch)
	if done:
		for mark in trail_marks: mark.hide()
		mark_dist=0.0
		rebuilt.emit(state.rebuilds)
	else:
		mark_dist+=before.distance_to(state.spot)
		if mark_dist>=0.28 and powder_patch:
			var mark:=trail_marks[mark_index%trail_marks.size()]
			mark_index+=1
			mark.position=Vector3(before.x,_height(before)+0.013,before.y)
			mark.scale=Vector3(state.radius*3.0,1.0,0.6)
			mark.show()
			mark_dist=0.0
	orb.position=Vector3(state.spot.x,_height(state.spot)+state.radius,state.spot.y)
	orb.scale=Vector3.ONE*state.radius
	orb.rotation.z=-state.spin
func _height(xz:Vector2) -> float:
	if not floor_height.is_valid(): return 0.0
	var at:=to_global(Vector3(xz.x,0,xz.y))
	at.y=float(floor_height.call(at.x,at.z))
	return to_local(at).y
