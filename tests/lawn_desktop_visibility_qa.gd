extends SceneTree
## Actual Lantern and Honey Bog source land plans, native near-only tile
## placement buffers, mesh/AABB draw boundaries and camera frusta.
## Not a GPU/pixel or physical-hardware comparison.
const LAWN:=preload("res://scripts/land/lawn.gd")
const DRESS:=preload("res://scripts/land/dress.gd")
const FINE:=preload("res://scripts/visual/how_fine.gd")
var checks:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:bad+=1
	print("LAWN DESKTOP ", "PASS " if ok else "FAIL ",label)
func tile(at:Vector3)->Vector2i:return Vector2i(floori(at.x/LAWN.SIDE),floori(at.z/LAWN.SIDE))
func plan(lawn,eye:Vector2i,box:Rect2):
	var eyes:Array[Vector2i]=[eye]
	lawn._replan(eyes,box)
func test_region(name_:String,land,center:Vector2i):
	var owner:=Node3D.new()
	root.add_child(owner)
	var lawn:=DRESS.make_lawn(land,owner,DRESS.chosen(land))
	lawn.set_process(false)
	check(lawn._prepared_kinds==lawn.kinds.size() and lawn._mesh_center_pad>0.,name_+" exact desktop mesh catalog prepared")
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.fov=70
	var misses:=0
	var corrected:=0
	var sampled:=0
	var batch_count:=0
	var max_delta:=0.0
	var max_candidates:=0
	var old_candidates:=0
	var victim:=Vector2i.ZERO
	var witness:=Vector2i.ZERO
	var actual_tile:Node3D=null
	var box:Rect2=land.g.box()
	for dz in range(-2,3):
		for dx in range(-2,3):
			var c:=center+Vector2i(dx,dz)
			if not box.intersects(Rect2(Vector2(c)*LAWN.SIDE,Vector2.ONE*LAWN.SIDE)):continue
			var made:=LAWN._sums(c,land,lawn.kinds,LAWN.thick)
			lawn._lay(c,made)
			var n:Node3D=lawn.tiles[c]
			for item in n.get_children():
				if not item is MultiMeshInstance3D or item.multimesh.instance_count==0:continue
				if item.visibility_range_begin>0.:continue
				var bounds:AABB=item.custom_aabb if item.custom_aabb.has_surface() else FINE.multimesh_lod_bounds([item.multimesh.mesh],item.multimesh.buffer)
				var middle:=bounds.get_center()
				batch_count+=1
				# Preserve actual source variant and world placement. For each
				# real tile sample grounded nearby lenses aimed at its center.
				var matching:Array=lawn.kinds.filter(func(k):return k._mesh.has(item.multimesh.mesh) or k._plain.has(item.multimesh.mesh))
				if matching.is_empty():check(false,name_+" source batch variant unrecognized");continue
				var k:Dictionary=matching[0]
				for side in range(16):
					var o:=Vector2.from_angle(float(side)*TAU/16.)*(float(k.far)-1.5)
					var at:=Vector3(middle.x+o.x,0.,middle.z+o.y)
					if not box.has_point(Vector2(at.x,at.z)):continue
					at.y=land.height(at.x,at.z)+2.3
					if at.distance_to(middle)>=float(k.far):continue
					camera.position=at
					camera.look_at(middle,Vector3.UP)
					if not camera.is_position_in_frustum(middle):continue
					sampled+=1
					var eye:=tile(at)
					var original:bool=Vector2(c-eye).length()*LAWN.SIDE<lawn._reach
					if original:continue
					misses+=1
					# Direct production admission, isolated from retirement
					# of the other scoped inspection meshes.
					var old_tiles:Dictionary=lawn.tiles
					lawn.tiles={}
					plan(lawn,eye,box)
					var candidate_count:int=lawn._pending.size()
					lawn.tiles=old_tiles
					if lawn._wanted.has(c):
						corrected+=1
						if actual_tile==null:victim=c;witness=eye;actual_tile=n
					var count_original:=0
					for z in range(-8,9):
						for x in range(-8,9):
							if Vector2(x,z).length()*LAWN.SIDE<lawn._reach and box.intersects(Rect2(Vector2(eye+Vector2i(x,z))*LAWN.SIDE,Vector2.ONE*LAWN.SIDE)):count_original+=1
					max_candidates=maxi(max_candidates,candidate_count)
					old_candidates=maxi(old_candidates,count_original)
					max_delta=maxf(max_delta,Vector2(c-eye).length()*LAWN.SIDE-at.distance_to(middle))
	check(batch_count>0 and sampled>0 and misses>0,name_+" old tile admission excludes native in-range AABB cameras")
	check(corrected==misses and misses>0,name_+" every old omission admitted by corrected production planner")
	check(near_equal(lawn._reach,lawn.kinds.map(func(k):return float(k.far)).max()),name_+" original maximum draw distance unchanged")
	check(max_candidates<=int(ceil(pow(lawn._resident_reach()/LAWN.SIDE+2.,2.)*PI)),name_+" finite bounded preload footprint")
	print("LAWN DESKTOP WITNESSES ",name_," batches=",batch_count," cameras=",sampled," original_omissions=",misses," corrected=",corrected," max_distance_error=",max_delta," original_max_tiles=",old_candidates," candidate_max_tiles=",max_candidates," mesh_pad=",lawn._mesh_center_pad)
	if actual_tile!=null:
		# Leave the actual authored tile resident and select a nearby eye
		# in the retirement-only ring, where no new tile would be admitted.
		for c in lawn.tiles.keys():
			if c!=victim:lawn.tiles[c].free();lawn.tiles.erase(c)
		var kept:=false
		for x in range(-10,11):
			for z in range(-10,11):
				var eye:=victim+Vector2i(x,z)
				var d:=LAWN._cell_distance(victim-eye,true)
				if d>=lawn._resident_reach() and d<lawn._resident_reach()+LAWN.DESKTOP_RETIRE:
					plan(lawn,eye,box)
					kept=lawn.tiles.has(victim) and not actual_tile.is_queued_for_deletion();break
			if kept:break
		check(kept,name_+" actual authored tile retained in bounded hysteresis ring")
		plan(lawn,victim+Vector2i(100,100),box)
		check(not lawn.tiles.has(victim) and actual_tile.is_queued_for_deletion(),name_+" distant actual tile retired")
	owner.free();camera.free()
func near_equal(a:float,b:float)->bool:return absf(a-b)<.001
func run():
	FINE.lite=false;FINE.handheld=0
	var lower:=load("res://scripts/world/lower_slopes.gd")
	var planner=load("res://tools/land/region_bake_cache.gd").new()
	var sha:=FileAccess.get_sha256(lower.FILE)
	var bog=planner.fresh_live_plan("bog",sha)
	var lantern=planner.fresh_live_plan("lantern",sha)
	if bog==null or lantern==null:quit(3);return
	test_region("Honey Bog",bog,Vector2i(-22,-8))
	test_region("Lantern Town",lantern,Vector2i(-1,4))
	print("LAWN DESKTOP RESULT ",checks-bad,"/",checks)
	quit(int(bad>0 or checks!=14))
