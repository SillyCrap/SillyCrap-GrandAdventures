extends SceneTree
## Measure skinned edges across the front of Cheeks’s face and glasses.
## Compare to idle, not to the unposed GLB, to isolate the rally.
const RALLY=preload("res://scripts/visual/cheeks_rally_pose.gd")
func _initialize()->void: run.call_deferred()
func run()->void:
	var d:=GLTFDocument.new()
	var s:=GLTFState.new()
	assert(d.append_from_file("res://assets/models/folk/cheeks_playable_airhorn.glb",s)==OK)
	var actor:=d.generate_scene(s)
	root.add_child(actor)
	var sk:=actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var body:=actor.find_children("Meshy*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var anim:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var idle:=anim.get_animation("idle")
	var lib:=anim.get_animation_library(&"")
	lib.add_animation(&"chick_rally",RALLY.make(idle))
	var a:=body.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var tris:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var facial:Dictionary={}
	var pairs:Dictionary={}
	for i in vertices.size():
		var v:=vertices[i]
		if v.y>.535 and absf(v.x)<.32 and v.z>.125: facial[i]=true
	for t in range(0,tris.size(),3):
		for k in 3:
			var i:int=tris[t+k]
			var j:int=tris[t+(k+1)%3]
			if facial.has(i) and facial.has(j) and vertices[i].distance_to(vertices[j])>.003:
				pairs[Vector2i(mini(i,j),maxi(i,j))]=true
	if pairs.size()<=100:
		printerr("Not enough face edges; update the anatomical sample for the new mesh")
		quit(1)
		return
	anim.play("idle")
	anim.seek(0.,true)
	var neutral:=points(sk,body.skin,vertices,bones,weights,facial)
	var max_change:=0.
	var high:=0
	var total:=0.
	anim.play("chick_rally")
	for k in range(1,25):
		anim.seek(float(k)*RALLY.DURATION/25.0,true)
		var deformed:=points(sk,body.skin,vertices,bones,weights,facial)
		for p:Vector2i in pairs:
			var base:float=neutral[p.x].distance_to(neutral[p.y])
			if base<=.003:continue
			var delta:=absf(deformed[p.x].distance_to(deformed[p.y])/base-1.)
			if delta>.015:high+=1
			total+=delta
			max_change=maxf(max_change,delta)
	var mean:=total/(24.*pairs.size())
	print("CHEEKS RALLY FACE: tracked edges=",pairs.size()," peak=",max_change," mean=",mean," samples over 1.5%=",high)
	if mean>=.001 or max_change>=.08:
		printerr("Cheeks face or glasses stretched during the squad call")
		quit(1)
		return
	print("CHEEKS RALLY FACE STRAIN PASS")
	quit()
func points(sk:Skeleton3D,skin:Skin,verts:PackedVector3Array,bones:PackedInt32Array,w:PackedFloat32Array,ids:Dictionary)->Dictionary:
	sk.force_update_all_bone_transforms()
	var xfs:Array[Transform3D]=[]
	for i in skin.get_bind_count():
		var b:=sk.find_bone(skin.get_bind_name(i))
		if b<0:b=skin.get_bind_bone(i)
		xfs.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
	var out:Dictionary={}
	var width:=int(float(bones.size())/verts.size())
	for i:int in ids:
		var p:=Vector3.ZERO
		for k in width:
			var q:=i*width+k
			if w[q]>0.: p+=(xfs[bones[q]]*verts[i])*w[q]
		out[i]=p
	return out
