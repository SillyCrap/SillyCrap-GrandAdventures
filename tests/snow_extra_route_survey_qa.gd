extends SceneTree
const FIX=preload("res://tests/snow_enemy_baked_terrain_qa.gd")
class SurveyTerrain extends FIX.TerrainSlice:
	func build()->void:
		baked=load("res://assets/land/high_mountain.res")
		var land:=Node3D.new();land.name="Land";add_child(land)
		var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
		for q in baked.cells:
			var a:AABB=q[0].get_aabb()
			var region:=Rect2(a.position.x,a.position.z,a.size.x,a.size.z)
			if not region.intersects(Rect2(-184.,-932.,340.,220.)) and not region.intersects(Rect2(-170.,-586.,95.,150.)):continue
			var shape:=CollisionShape3D.new()
			var solid:=ConcavePolygonShape3D.new();solid.set_faces(q[0].get_faces())
			shape.shape=solid;ground.add_child(shape)
func _initialize():run.call_deferred()
func run():
	var host=FIX.MainFixture.new();root.add_child(host)
	var high=SurveyTerrain.new();high.name="High";host.add_child(high);high.build();host.level.high=high
	var checkpoints=load("res://scripts/upper_route_checkpoints.gd")
	for row in checkpoints.SITES:
		var at:Vector3=checkpoints.MOVED.get(row[0],row[1])
		var fire:=Node3D.new();host.add_child(fire);fire.position=at;host.level.campfires.append(fire)
	var director=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,123);host.add_child(director);director.set_physics_process(false)
	for i in 4:await physics_frame
	var route=load("res://scripts/high_mountain.gd")
	var pass_count:=0
	# survey narrow, straight bands around actual authored road polylines
	for spec in [["mine",route.MINE_SPUR],["peak",route.TRAIL.slice(29)],["upper",route.TRAIL.slice(14,19)],["west",route.TRAIL.slice(9,13)]]:
		var route_points:Array=spec[1]
		for n in route_points.size()-1:
			var a:Vector3=route_points[n];var b:Vector3=route_points[n+1]
			var a2:=Vector2(a.x,a.y);var b2:=Vector2(b.x,b.y);var axis:=b2-a2
			if axis.length()<8.:continue
			for t in [.20,.40,.60,.80]:
				var center:=a2.lerp(b2,t)
				for len_ in [14.,11.,9.]:
					# AABB includes centerline and 1.7m shoulder, formation staggers.
					var extent:Vector2=axis.normalized().abs()*len_*.5+axis.normalized().orthogonal().abs()*1.9
					var data:Dictionary={"key":"survey","bounds":Rect2(center-extent,extent*2.),"center":center,"axis":axis,"jitter":Vector2.ZERO,"narrow_stagger":true,"survey_upper":true}
					# Test geometry and checkpoint clearances, separate from policy of
					# retaining the blanket lake exclusion for existing windows.
					if not director._survey_stretch_supported(data):continue
					print("SUPPORT ",spec[0]," ",center," bounds ",data.bounds," axis ",axis," length ",len_," y ",high.land_face_y(center.x,center.y))
					pass_count+=1;break
	print("SURVEY_SUPPORTED ",pass_count)
	var approved:=0
	for id in ["snow_high_ridge_approach","snow_manor_road_approach","snow_mine_approach"]:
		for data in director.STRETCHES[id]:
			var ok:bool=director._stretch_supported(data)
			print("APPROVED ",data.key," ",ok)
			if ok:approved+=1
	print("EXTRA ROUTE SUPPORT ",approved,"/7")
	if approved!=7:quit(4);return
	host.queue_free();await process_frame;quit()
