extends SceneTree
## Real baked upper-mountain triangle collision, no relaxed safety tests.
const FIX=preload("res://tests/snow_enemy_baked_terrain_qa.gd")
class WholeRouteTerrain extends FIX.TerrainSlice:
	func build()->void:
		baked=load("res://assets/land/high_mountain.res")
		var land:=Node3D.new();land.name="Land";add_child(land)
		var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
		for q in baked.cells:
			var a:AABB=q[0].get_aabb()
			var region:=Rect2(a.position.x,a.position.z,a.size.x,a.size.z)
			if not region.intersects(Rect2(23.,-315.,140.,95.)) and not region.intersects(Rect2(-187.,-582.,120.,155.)) and not region.intersects(Rect2(-184.,-932.,370.,320.)):continue
			var shape:=CollisionShape3D.new()
			var solid:=ConcavePolygonShape3D.new()
			solid.set_faces(q[0].get_faces());shape.shape=solid;ground.add_child(shape)
func _initialize():run.call_deferred()
func run():
	var host=FIX.MainFixture.new();root.add_child(host)
	var high=WholeRouteTerrain.new();host.add_child(high);high.build();host.level.high=high
	var checkpoints=load("res://scripts/upper_route_checkpoints.gd")
	for row in checkpoints.SITES:
		var at:Vector3=checkpoints.MOVED.get(row[0],row[1])
		var fire:=Node3D.new();host.add_child(fire);fire.position=at;host.level.campfires.append(fire)
	var director=load("res://scripts/snow_enemy_encounters.gd").new().setup(host,123);host.add_child(director);director.set_physics_process(false)
	for i in 4:await physics_frame
	var highest:=0
	var valid:=0
	var fallback_count:=0
	for id in director.STRETCHES:
		for data in director.STRETCHES[id]:
			if not director._stretch_supported(data):continue
			var y:float=high.land_face_y(data.center.x,data.center.y)
			var layouts:Array=director.encounter_layouts(data,id,y,.99)
			var picked:=0
			for layout in layouts:
				if director._stretch_supported(layout):
					picked=layout.general_count
					print("BAKED_DIFFICULTY ",data.key," y=",y," generals=",picked," pack=",layout.pack_count)
					break
			if picked==0:
				printerr("FAIL no safe layout for previously certified road ",data.key)
				quit(2);return
			if picked<layouts[0].general_count:fallback_count+=1
			highest=maxi(highest,picked)
			valid+=1
	print("BAKED_DIFFICULTY_SUMMARY valid=",valid," highest=",highest," fallback=",fallback_count)
	host.queue_free();await process_frame
	quit(0 if highest==3 and valid>=10 else 1)
