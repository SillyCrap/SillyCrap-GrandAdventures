extends Node3D
## Locate contact on the authored wet mesh without adding physics bodies.
## This does not replace the sluice's volume solver or change movement.
const GROUP := "world_water_contact"
const DEBRIS := "open_water_debris"
const CELL := 3.0
const POOL_LIMIT := 8
const AUDIO_CELLS := 24
const AUDIO_COOLDOWN_MS := 180
var _grid: Dictionary = {}
var _surfaces: Dictionary = {}
var _jets: Array[Dictionary] = []
var _debris: Dictionary = {}
var _audio_recent:Dictionary={}
var _last_ring: Shader
var _visuals := true
var contact_count := 0
var step_count := 0
var impact_count := 0
var last_surface: StringName

func install(level: Node3D) -> void:
	name = "WorldWaterContact"
	_visuals = DisplayServer.get_name() != "headless"
	add_to_group(GROUP)
	if get_parent()!=level: level.add_child(self)
	var high_lake := level.get_node_or_null("HighMountain/HighLakeAdventure")
	if high_lake:
		for label in ["HighMountainLake","HighMountainCascade","HighMountainPlungePool","SnowSwampPuddle0","SnowSwampPuddle1"]:
			_add(high_lake.get_node_or_null(label) as MeshInstance3D,"tarn")
	var carl := level.find_child("CarlMeltwater",true,false)
	if carl: _add(carl.get_node_or_null("FlowingRace") as MeshInstance3D,"sheet")
	for m in get_tree().get_nodes_in_group("land_water"):                   # (rivers and lakes the land tool made: they need no list)
		if m is MeshInstance3D and level.is_ancestor_of(m): _add(m,"land")

func _add(surface: MeshInstance3D, kind: StringName) -> void:
	if not surface or not surface.mesh or _surfaces.has(surface):
		return
	var count := 0
	var frame := surface.global_transform
	for i in surface.mesh.get_surface_count():
		var data: Array = surface.mesh.surface_get_arrays(i)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV] if data[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var ink: PackedColorArray = data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var limit := indices.size() if not indices.is_empty() else verts.size()
		for j in range(0,limit-2,3):
			var ids := Vector3i(indices[j],indices[j+1],indices[j+2]) if not indices.is_empty() else Vector3i(j,j+1,j+2)
			var a: Vector3 = frame * verts[ids.x]
			var b: Vector3 = frame * verts[ids.y]-a
			var c: Vector3 = frame * verts[ids.z]-a
			var cross := b.x*c.z-b.z*c.x
			var n := c.cross(b).normalized() * signf(cross)
			# Exclude falling curtains, join lips, and degenerate fan faces.
			if absf(cross)<.00001 or n.y<.62:
				continue
			var weight := Vector3.ONE
			for k in 3:
				var index := ids[k]
				if kind==&"tarn":
					weight[k]=ink[index].a-.20
				elif kind==&"pool":
					# Same elliptical edge used by the catchpool finish.
					weight[k]=.940-((uv[index]-Vector2(.5,.5))*Vector2(4.35,4.85)).length()/1.76
				elif kind==&"sheet":
					weight[k]=.93-absf(uv[index].x*2.0-1.0)
			var triangle := [surface,kind,a,b,c,1.0/cross,n,weight]
			if kind==&"river":
				triangle.append(Vector3(uv[ids.x].x,uv[ids.y].x,uv[ids.z].x))
				triangle.append(Vector3(ink[ids.x].r,ink[ids.y].r,ink[ids.z].r))
				triangle.append(Vector3(ink[ids.x].g,ink[ids.y].g,ink[ids.z].g))
			var low := _cell(Vector2(a.x+minf(0.,minf(b.x,c.x)),a.z+minf(0.,minf(b.z,c.z))))
			var high := _cell(Vector2(a.x+maxf(0.,maxf(b.x,c.x)),a.z+maxf(0.,maxf(b.z,c.z))))
			for x in range(low.x,high.x+1):
				for y in range(low.y,high.y+1):
					var key := Vector2i(x,y)
					if not _grid.has(key): _grid[key]=[]
					_grid[key].append(triangle)
			count+=1
	if count>0:
		_surfaces[surface]=count
		var paint := _paint(surface)
		if paint: Liquid.tell(paint)

## Its material, if that one shows Liquid's rings.
static func _paint(surface: MeshInstance3D) -> ShaderMaterial:
	var paint := surface.get_active_material(0) as ShaderMaterial
	return paint if paint and paint.shader and "liquid_rings" in paint.shader.code else null

static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func _water(at: Vector3, low: float, high: float) -> Dictionary:
	var grid_key := _cell(Vector2(at.x,at.z))
	if not _grid.has(grid_key): return {}
	var best := low
	var result := {}
	for tri: Array in _grid[grid_key]:
		var a: Vector3=tri[2]
		var b: Vector3=tri[3]
		var c: Vector3=tri[4]
		var d := at-a
		var u: float=(d.x*c.z-d.z*c.x)*float(tri[5])
		var v: float=(b.x*d.z-b.z*d.x)*float(tri[5])
		if minf(u,v)<-.0002 or u+v>1.0002: continue
		var bary := Vector3(1.0-u-v,u,v)
		var rim: Vector3=tri[7]
		var y := a.y+b.y*u+c.y*v
		if rim.dot(bary)<=.004 or y<best or y>high: continue
		if tri[1]==&"river":
			var ratio := (tri[8] as Vector3).dot(bary)
			var edge_width: Vector3=tri[9] if ratio<.5 else tri[10]
			if absf(ratio*2.0-1.0)>edge_width.dot(bary)-.018: continue
		if not is_instance_valid(tri[0]) or not tri[0].is_visible_in_tree(): continue
		best=y
		result={"mesh":tri[0],"kind":tri[1],"point":Vector3(at.x,y,at.z),"normal":tri[6]}
	return result

func _blocked(wet: Dictionary, roof_y: float, rid: RID) -> bool:
	var p: Vector3=wet.point
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,maxf(p.y+.08,roof_y),p.z),
		p-Vector3.UP*.06,1,[rid] if rid.is_valid() else [])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and (hit.position as Vector3).y>p.y-.014

## Real submerged foot probe for environmental presentation, using the
## same authored mesh/shore mask and native roof/terrain checks as step().
## Does not emit, increment counters, or apply any physical effect.
func wet_depth_for(body:CharacterBody3D)->float:
	if not is_instance_valid(body) or not body.is_inside_tree() or not body.is_visible_in_tree():return 0.0
	var at:=body.global_position
	# Preserve the same shallow/native support window as real step().
	var wet:=_water(at,at.y-.045,at.y+.57)
	if wet.is_empty() or _blocked(wet,at.y+.13,body.get_rid()):return 0.0
	var depth:=maxf(0.0,float(wet.point.y)-at.y)
	if depth>.05:
		# The visual water may project over a different lower passage.
		var ray:=PhysicsRayQueryParameters3D.create(wet.point+Vector3.UP*.02,at+Vector3.UP*.025,1,[body.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return 0.0
	return depth

func step(at: Vector3, face: Vector3, rid: RID) -> bool:
	var wet := _water(at,at.y-.045,at.y+.57)
	if wet.is_empty() or _blocked(wet,at.y+.13,rid): return false
	# River's rendered bed is separately clipped by terrain. Require a
	# real submerged footing for it, not the full pre-cut ribbon width.
	if (wet.kind==&"river" or wet.kind==&"land") and wet.point.y<at.y+.025: return false
	_emit(wet,face,.25,false)
	return true

func crossing(from: Vector3, to: Vector3, velocity: Vector3, rid: RID) -> bool:
	if velocity.y>-.95 or from.y<=to.y+.006 or from.distance_squared_to(to)>6.25:
		return false
	var wet := _water(to,to.y-.026,from.y+.006)
	if wet.is_empty(): return false
	var t := clampf((from.y-float(wet.point.y))/maxf(from.y-to.y,.001),0.,1.)
	wet=_water(from.lerp(to,t),to.y-.026,from.y+.006)
	if wet.is_empty() or _blocked(wet,from.y+.01,rid): return false
	var side := Vector3(velocity.x,0.,velocity.z)
	_emit(wet,side.normalized(),clampf(absf(velocity.y)*.08,.25,1.),true)
	return true

func _physics_process(dt: float) -> void:
	for j: Dictionary in _jets:
		if j.age> .75: continue
		j.age+=dt
		var phase := clampf(j.age/j.duration,0.,1.)
		j.ring.set_instance_shader_parameter("phase",phase)
		j.ring.position=j.at+j.normal*.031+j.flow*phase*.10
		j.ring.scale=Vector3.ONE*lerpf(.14,j.size,phase)
		j.ring.visible=phase<1.0
	var next := {}
	for body: Node in get_tree().get_nodes_in_group(DEBRIS):
		var prop := body as RigidBody3D
		if not prop: continue
		var id := prop.get_instance_id()
		var now := prop.global_position
		var state: Array=_debris.get(id,[now,false,prop.linear_velocity])
		if not state[1]:
			var previous_velocity: Vector3=state[2]
			state[1]=crossing(state[0],now,Vector3(prop.linear_velocity.x,
				minf(prop.linear_velocity.y,previous_velocity.y),prop.linear_velocity.z),prop.get_rid())
		next[id]=[now,state[1],prop.linear_velocity]
	_debris=next

func _emit(wet: Dictionary, face: Vector3, energy: float, impact: bool) -> void:
	contact_count+=1
	if impact: impact_count+=1
	else: step_count+=1
	last_surface=wet.mesh.name
	var painted:=_paint(wet.mesh)
	# This contact is already physically validated by step()/crossing().
	# Liquid owns the painted water path (including its original impact
	# plop); only unpainted surface jets need the missing close water cue.
	if painted==null:_contact_audio(wet.point,energy,impact)
	if not _visuals: return
	if painted:
		# Water that can ring by itself, and throw its own drops up.
		if impact: Liquid.splash(wet.point,energy,"water")
		else: Liquid.ring(wet.point,.05); Liquid.one()._burst(wet.point,.16,"water")
		return
	var jet := {}
	for slot: Dictionary in _jets:
		if slot.age>=.60:
			jet=slot
			break
	if jet.is_empty():
		if _jets.size()>=POOL_LIMIT: return
		jet=_make_jet()
		_jets.append(jet)
	var p: Vector3=wet.point
	var n: Vector3=wet.normal
	jet.age=0.0
	jet.duration=lerpf(.34,.61,energy)
	jet.at=p
	jet.normal=n
	jet.size=.55+energy*.95
	# No wide ring on a thin garden race or just at a shoreline.
	var margin := float(jet.size)*.36
	for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		if _water(p+d*margin,p.y-.35,p.y+.35).is_empty():
			jet.size=minf(jet.size,.39)
			break
	jet.flow=face.slide(n) if wet.kind!=&"pool" else Vector3.ZERO
	var front := Vector3.FORWARD.slide(n).normalized()
	jet.ring.basis=Basis(front.cross(n),n,-front).orthonormalized()
	jet.ring.global_position=p+n*.031
	jet.ring.scale=Vector3.ONE*.14
	jet.ring.set_instance_shader_parameter("phase",0.)
	jet.ring.visible=true
	jet.spray.global_position=p+n*.025
	jet.spray.rotation.y=atan2(face.x,face.z)
	jet.spray.initial_velocity_min=.52+energy*.66
	jet.spray.initial_velocity_max=1.08+energy*1.64
	jet.spray.restart()
	jet.spray.emitting=true

## Small spatial cues share Sfx's existing bounded voice pool. A dense
## burst of real debris through the same wet patch is one audible splash,
## rather than a mixer spike; separate genuine foot contacts stay distinct.
func _contact_audio(at:Vector3,energy:float,impact:bool)->void:
	if not at.is_finite():return
	var sfx:=get_node_or_null("/root/Sfx")
	if not is_instance_valid(sfx):return
	var now:=Time.get_ticks_msec()
	for cell in _audio_recent.keys():
		if now-int(_audio_recent[cell])>=AUDIO_COOLDOWN_MS:_audio_recent.erase(cell)
	var key:=Vector3i(floori(at.x/1.2),floori(at.y/1.2),floori(at.z/1.2))
	if _audio_recent.has(key) or _audio_recent.size()>=AUDIO_CELLS:return
	var db:=lerpf(-13.0,-8.0,clampf(energy,0.0,1.0)) if impact else -14.0
	var pitch:=lerpf(1.10,.92,clampf(energy,0.0,1.0)) if impact else 1.05
	var material:="water_splash" if impact else "water_step"
	if not sfx.has_method("play_contact") or not sfx.play_contact(material,at,db,pitch):
		if not sfx.has_method("play_near"):return
		sfx.play_near("plop" if impact else "drip",at,16.0,db,pitch)
	_audio_recent[key]=now


func _make_jet() -> Dictionary:
	var spray := WaterFx.hoof_spray()
	spray.amount=8
	add_child(spray)
	if not _last_ring:
		_last_ring=Shader.new()
		_last_ring.code=RING
	var quad:=QuadMesh.new()
	quad.orientation=PlaneMesh.FACE_Y
	quad.size=Vector2.ONE
	var finish:=ShaderMaterial.new()
	finish.shader=_last_ring
	finish.render_priority=2
	var ring:=MeshInstance3D.new()
	ring.mesh=quad
	ring.material_override=finish
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return {"spray":spray,"ring":ring}

const RING := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
instance uniform float phase=0.0;
void fragment(){
	vec2 p=UV-0.5;
	float r=length(p);
	float fine=1.0-smoothstep(.013,.049,abs(r-.391));
	float echo=1.0-smoothstep(.012,.036,abs(r-.284));
	float breaks=.70+.30*sin(p.x*21.0+p.y*15.0+phase*1.4);
	ALBEDO=vec3(.67,.85,.94);
	ALPHA=(fine*.53+echo*.19)*breaks*(1.0-phase)*(1.0-phase);
}
"""
