extends SceneTree
const FIX=preload("res://tests/snow_enemy_baked_terrain_qa.gd")
func _initialize():run.call_deferred()
func run():
	var host=FIX.MainFixture.new();root.add_child(host)
	host.exploration_map=load("res://scripts/exploration_map.gd").new()
	var lower=load("res://scripts/world/lower_slopes.gd")
	var baked=lower.baked()
	var land:=Node3D.new();host.add_child(land);land.set_meta("land",lower.land())
	var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
	for q in baked.cells:
		var a:AABB=q[0].get_aabb()
		var region:=Rect2(a.position.x,a.position.z,a.size.x,a.size.z)
		if not region.intersects(Rect2(-82.,-42.,48.,42.)):continue
		var shape:=CollisionShape3D.new();var solid:=ConcavePolygonShape3D.new()
		solid.set_faces(q[0].get_faces());shape.shape=solid;ground.add_child(shape)
	var high=FIX.TerrainSlice.new();high.name="High";host.add_child(high);host.level.high=high
	var cps=load("res://scripts/upper_route_checkpoints.gd")
	for row in cps.SITES:
		var fire:=Node3D.new();host.add_child(fire);fire.position=cps.MOVED.get(row[0],row[1]);host.level.campfires.append(fire)
	var d=load("res://tests/snow_camp_baked_director.gd").new().setup(host,1);host.add_child(d);d.set_physics_process(false);d.fixture_land=land;d.source=lower
	for i in 4:await physics_frame
	var route:Array=load("res://scripts/valley.gd").pass_trail()
	var n:=0
	for i in route.size()-1:
		var a:Vector3=route[i];var b:Vector3=route[i+1]
		if a.x>-30 or a.x<-73:continue
		var aa:=Vector2(a.x,a.y);var bb:=Vector2(b.x,b.y);var axis:=bb-aa
		for t in [.1,.25,.4,.55,.7,.85]:
			for shift in [-2.,-1.,0.,1.,1.32,2.,3.]:
				var c:=aa.lerp(bb,t)+axis.normalized().orthogonal()*float(shift)
				var extent:=axis.normalized().abs()*4.5+axis.normalized().orthogonal().abs()*1.65
				var r:=Rect2(c-extent,extent*2.)
				# Encounters beside the tent, never inside the actual clearing.
				var camper:=Vector2(-44.,-13.5)
				if camper.distance_to(camper.clamp(r.position,r.end))<5.3:continue
				var data={"key":"camp_survey","bounds":r,"center":c,"axis":axis,"jitter":Vector2.ZERO,"surface":"lowland_west_pass","narrow_stagger":true,"pack_count":1,"lane_offsets":[-.67,.68]}
				if d._survey_stretch_supported(data):
					print("CAMP CANDIDATE ",c," bounds ",r," axis ",axis," y ",lower.ground_y(c.x,c.y));n+=1
	var base=load("res://scripts/lowland_snow_road.gd").windows(route)[0]
	print("BASE ACTUAL LOWER ",d._survey_stretch_supported(base))
	for c in [Vector2(-43,-4),Vector2(-47,-5),Vector2(-54,-10),Vector2(-57,-13),Vector2(-60,-16),Vector2(-64,-25)]:
		var at:=Vector3(c.x,lower.ground_y(c.x,c.y),c.y)
		print("CAMP SAMPLE ",at," snowy ",d._lowland_snowy(at)," hit ",d._surface_near(at)," safe ",d._away_from_checkpoint(at))
	var camp=load("res://scripts/lowland_snow_road.gd").camper_windows(route)[0]
	var accepted:bool=d._stretch_supported(camp)
	print("CAMP SURVEY ",n," exact downstream pocket ",accepted)
	host.queue_free();await process_frame;quit(0 if accepted else 1)
