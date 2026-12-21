extends SceneTree
## Walk normal Main entry with two local players. Test the exact real control
## positions, not a global keyboard callback or a teleport onto a slab.
const POINTS := [Vector2(69.65,-4.55),Vector2(71.,-4.1),Vector2(72.2,-3.56),Vector2(73.13,-2.66),Vector2(73.2,-1.10)]

func _initialize() -> void: go.call_deferred()

func ticks(n: int) -> void:
	for i in n:await physics_frame

func check(ok: bool, why: String) -> bool:
	if not ok:
		printerr("LIVE SLUICE FAIL: ",why)
		quit(1)
	return ok

func floor_at(xz: Vector2, exclude: Array[RID]) -> Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,32,xz.y),Vector3(xz.x,16,xz.y),1,exclude)
	return root.get_world_3d().direct_space_state.intersect_ray(ray)

func stride(p, at: Vector2) -> bool:
	for i in 220:
		var d: Vector3=Vector3(at.x-p.position.x,0,at.y-p.position.z)
		if d.length()<.34:
			p.forced={"move":Vector3.ZERO}
			await ticks(4)
			return p.is_on_floor()
		p.forced={"move":d.normalized()*.29}
		await physics_frame
	p.forced={"move":Vector3.ZERO}
	print("LIVE WALK STOP ",p.position," wanted ",at," on floor ",p.is_on_floor()," slides ",p.get_slide_collision_count())
	for i in p.get_slide_collision_count():
		var collision = p.get_slide_collision(i)
		var node = collision.get_collider()
		print("LIVE WALK COLLIDER ",node.get_path() if is_instance_valid(node) else "?"," normal ",collision.get_normal()," contact ",collision.get_position())
	return false

func tap(p) -> void:
	p.forced={"move":Vector3.ZERO,"interact":true}
	await ticks(2)
	p.forced={"move":Vector3.ZERO}
	await ticks(5)

func rim_follows_bank(area:Node3D, terrain:Node)->bool:
	var over:=area.get_node_or_null("TarnOverflow") as MeshInstance3D
	if over==null or over.mesh==null:return false
	var data:=over.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	if vertices.size()<20 or tags.size()!=vertices.size():return false
	var points:PackedVector3Array=terrain.visual_surface_vertices()
	var edges:=0
	var center_rows:=0
	var worst_gap:=-INF
	for i in vertices.size():
		var u:=absf(tags[i].x)
		if u<.99 and u>.001:continue
		var at:=over.to_global(vertices[i])
		var ground:float=terrain.visual_surface_y(at.x,at.z,points)
		if not is_finite(ground):return false
		var gap:=at.y-ground
		if u>=.99:
			worst_gap=maxf(worst_gap,gap)
			edges+=1
		elif gap>.075:
			center_rows+=1
	print("TARN CONTACT ",edges," water edges, worst gap ",worst_gap,"; ",center_rows," wet center rows.")
	return edges>=60 and center_rows>=12 and worst_gap<=-.035


func go() -> void:
	var g=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	for i in 800:
		if g.pause!=null and g.is_processing():break
		await process_frame
	if not check(g.pause!=null and g.is_processing(),"Main did not start"):return
	g.start(0,0)
	var s1=g.player(1)
	var s2=g.join(2,1)
	var p=s1.pet
	var q=s2.pet
	var area := g.find_child("EastGlacierTarn",true,false)
	if not check(area!=null and area.get_node_or_null("GlacierTarn")!=null and area.get_node_or_null("ChasmCatchpool")!=null,
		"existing stock waters missing"):return
	var rail := area.get_node_or_null("GlacierOverlookRail")
	var shoreline := area.get_node_or_null("BrokenWetShore") as MultiMeshInstance3D
	var stone := shoreline.material_override as StandardMaterial3D if shoreline else null
	if not check(rail!=null and rail.get_child_count()==8 and stone!=null
			and stone.normal_enabled and stone.normal_texture!=null,"missing authored rail or scanned shoreline finish"):return
	for i in [0,2,4,6,7]:
		var piece := rail.get_child(i) as MeshInstance3D
		var finish := piece.mesh.material as ShaderMaterial
		if not check(finish!=null and finish.get_shader_parameter("grain_detail")!=null
				and Vector3(finish.get_shader_parameter("box_dimensions")).distance_to(piece.mesh.size)<.002,
				"wood grain not mapped to actual timber dimensions"):return
	if not check(rim_follows_bank(area,g.level.terrain),"upper spillway still has a detached outer surface edge"):return
	var station=area.get_node_or_null("GlacierMeltwaterSluice")
	if not check(station!=null and not station.seated,"prototype woke before a player came near"):return
	var ignored: Array[RID]=[p.get_rid(),q.get_rid()]
	for point:Vector2 in POINTS:
		if not check(not floor_at(point,ignored).is_empty(),"lost dry ground along surveyed walk"):return
	var original := floor_at(POINTS[0],ignored)
	var gate: Vector3=station.gate_operating_point()
	var drop: Vector3=station.drop_operating_point()
	var inlet_y := float(station.model.head(0))
	await tap(q)
	if not check(station.gate_commands==0,"interact away from Glacier toggled the sluice"):return
	q.frozen=true
	q.global_position=Vector3(65,21,-8.5)
	q.velocity=Vector3.ZERO
	p.global_position=original.position+Vector3.UP*.15
	p.velocity=Vector3.ZERO
	await ticks(20)
	for point:Vector2 in POINTS+[Vector2(gate.x,gate.z)]:
		if not check(await stride(p,point),"P1 could not walk to control without jumping"):return
	if not check(station.running and station.seated and station.model.span_scale<.5,
		"race did not activate in the live compact footprint"):return
	gate=station.gate_operating_point()
	var drop_xz:=Vector2(drop.x,drop.z)
	if not check(await stride(p,drop_xz),"P1 could not reach adjacent drop control"):return
	var held_before:float=station.model.head(0)
	await tap(p)
	if not check(station.drop_commands==1 and station.gate_commands==0 and station.last_local_slot==1,
		"first Interact didn't actuate only the rock control"):return
	var started_inlet:float=station.model.inlet_total
	var displace:=0.0
	var error:=0.0
	var held_mass:float=station.model.mass()
	for i in 144:
		await physics_frame
		var effective:float=station.model.head(0)
		displace=maxf(displace,effective-held_before-(station.model.inlet_total-started_inlet)/station.model.surface_area)
		error=maxf(error,absf(station.model.mass()-held_mass-(station.model.inlet_total-started_inlet)))
	if not check(displace>.035 and station.drops.impact_count==1 and error<.000001,
		"rock didn't push water back in the live rotated station"):return
	await tap(p)
	if not check(station.reset_commands==1 and not is_instance_valid(station.drops.stone),
		"interact on the rock control did not clear the stone"):return
	if not check(await stride(p,Vector2(gate.x,gate.z)),"cannot reach gate from the adjacent drop"):return
	await tap(p)
	if not check(station.gate_commands==1 and station.drop_commands==1 and station.last_local_slot==1,
		"rock and gate prompts overlapped or first gate input didn't open"):return
	var wet := 0.0
	var move := -INF
	for i in 470:
		await physics_frame
		wet=maxf(wet,station.stream.wet_reach)
		move=maxf(move,station.wooden_float.position.x)
	if not check(station.gate_is_open and wet>3.5 and station.model.outlet_total>.035 and move>station.model.cell_span*.5,
		"surge or float didn't reach downstream of the real gate: wet=%s, out=%s, float=%s, pose=%s, velocity=%s, upstream=%s"%
		[wet,station.model.outlet_total,move,station.wooden_float.position,station.wooden_float.linear_velocity,station.model.sample(station.wooden_float.position.x)]):return
	if not check(station.ice.spawned>0 and station.ice.max_drift>.30 and station.ice.chips.size()<=2,
		"ice did not flow downstream: %s spawned, %s drifted" % [station.ice.spawned,station.ice.max_drift]):return
	for i in range(POINTS.size()-1,-1,-1):
		if not check(await stride(p,POINTS[i]),"P1 could not return to stock overlook trail"):return
	p.frozen=true
	p.global_position=Vector3(65,21,-8.5)
	q.frozen=false
	q.global_position=original.position+Vector3.UP*.15
	q.velocity=Vector3.ZERO
	await ticks(15)
	for point:Vector2 in POINTS+[Vector2(gate.x,gate.z)]:
		if not check(await stride(q,point),"P2 could not reach the same gate on foot"):return
	await tap(q)
	if not check(station.gate_commands==2 and station.last_local_slot==2 and not station.gate_is_open,
		"second local interaction didn't close the same gate exactly once"):return
	await ticks(60)
	if not check(absf(station.model.flow[0])<.000001 and station.gate_body.position.y<2.101,
		"closed gate failed to hold after player two pressed it"):return
	for i in range(POINTS.size()-1,-1,-1):
		if not check(await stride(q,POINTS[i]),"P2 could not return to stock overlook trail"):return
	p.global_position=Vector3(0,2,5)
	q.global_position=Vector3(3,2,5)
	await ticks(22)
	if not check(not station.running and station.wooden_float.freeze,
		"far-away test did not suspend the simulation and physical float"):return
	print("LIVE SLUICE PASS: both local seats walked to controls and returned; impacts=",station.drops.impact_count,
		" rise_m=",displace," wet_reach_m=",wet," outflow_m3=",station.model.outlet_total,
		" ice_spawned=",station.ice.spawned," ice_drift=",station.ice.max_drift," floated_to=",move," initial_head=",inlet_y," mass_error=",error,"; stock waters present")
	g.queue_free()
	await process_frame
	quit()
