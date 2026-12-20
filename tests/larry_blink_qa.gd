extends SceneTree
## Native playable model, independent visual clocks, and exact lid skin binding.

func _initialize() -> void:
	run.call_deferred()


func require(ok: bool, message: String) -> bool:
	if ok: return true
	printerr("LARRY BLINK FAIL: ",message)
	quit(1)
	return false


func run() -> void:
	var actors: Array[Node3D] = []
	var blinkers: Array[Node3D] = []
	var pet_script := load("res://scripts/pet.gd") as Script
	for seat in range(5):
		var pet: Node3D = pet_script.new()
		pet.setup(Characters.named("Larry"),"p%d_" % (seat+1))
		pet.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(pet)
		actors.append(pet)
		var blink:=pet.model.find_child("LarryBlink",true,false) as Node3D
		if not require(blink!=null,"playable setup did not install a blink controller"):return
		blinkers.append(blink)
		var cover:MeshInstance3D=blink._cover
		var body:MeshInstance3D=blink.get_parent()
		if not require(cover.skin==body.skin and cover.get_node_or_null(cover.skeleton)==body.get_node_or_null(body.skeleton) and not cover.visible,
			"open eyes need the original fitted face and no visible overlay"):return
		if not require(not pet.model.find_child("lidmesh_L",true,false).visible and not pet.model.find_child("lidmesh_R",true,false).visible,
			"old expanding eyes still visible"):return
		var source:=body.mesh.surface_get_arrays(0)
		var lid:=cover.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
		var lut:Dictionary={}
		var scale:=body.mesh.get_aabb().size.y/1.9019874
		for i in vertices.size():
			var point:Vector3=vertices[i]+normals[i]*.00155*scale
			var grid:=Vector3i(roundi(point.x*100000.0),roundi(point.y*100000.0),roundi(point.z*100000.0))
			if not lut.has(grid):lut[grid]=[]
			lut[grid].append(i)
		var count: int=lid[Mesh.ARRAY_VERTEX].size()
		if not require(count>60 and count<1100,"eye mesh footprint is not a small local patch"):return
		@warning_ignore("integer_division")
		var stride:int=lid[Mesh.ARRAY_BONES].size()/count
		for j in count:
			var hit:Vector3=lid[Mesh.ARRAY_VERTEX][j]
			var token:=Vector3i(roundi(hit.x*100000.0),roundi(hit.y*100000.0),roundi(hit.z*100000.0))
			var same:=false
			for nearest in lut.get(token,[]):
				var candidate:=true
				for k in stride:
					if lid[Mesh.ARRAY_BONES][j*stride+k]!=source[Mesh.ARRAY_BONES][nearest*stride+k] or absf(lid[Mesh.ARRAY_WEIGHTS][j*stride+k]-source[Mesh.ARRAY_WEIGHTS][nearest*stride+k])>.00002:
						candidate=false
						break
				if candidate:
					same=true
					break
			if not require(same,"an eye surface vertex did not keep the matching skinned weights"):return
		if seat>0 and not require(blinkers[0]._material!=blink._material and blinkers[0]._cover.mesh==cover.mesh,
			"a seat shares its blink shader state or wastes shared geometry"): return
	var a:=blinkers[0]
	var b:=blinkers[1]
	a._countdown=0.0
	b._countdown=10.0
	a._process(1.0/120.0)
	var peak:=0.0
	var samples:=0
	for step in 32:
		a._process(1.0/120.0)
		b._process(1.0/120.0)
		if a._cover.visible:samples+=1
		peak=maxf(peak,a._closure)
		if not require(not b._cover.visible,"seat 1 blink bled into seat 2"):return
	if not require(samples>=22 and peak>.999 and not a._cover.visible and a._countdown>2.0,
		"blink must close gradually, hold, reopen, and schedule a new blink"):return
	var anim:AnimationPlayer=actors[1].anim
	anim.play("sleep")
	anim.advance(.16)
	b._process(1.0/60.0)
	if not require(b._closure==1.0 and b._cover.visible and not a._cover.visible,"sleep eye closure was not isolated"):return
	anim.play("idle")
	anim.advance(.10)
	b._process(1.0/60.0)
	if not require(not b._cover.visible,"eyes did not reopen after sleep"):return
	for pet in actors:pet.free()
	print("LARRY BLINK PASS 5 playable rigs; ",samples," gradual samples; per-player material; exact source skin; sleep and reopen")
	quit()
