extends RefCounted
## Fit the scan's shutter shades rigidly to the skull. Only the front lower
## bill and inner mouth get a jaw shape; the upper bill, cheeks and hat do not
## share the jaw movement. The original textures, bones, clips and props stay.
const OPEN:=[0.,.2,.94,.38,1.,.44,.12,0.]
const TIMES:=[0.,.10,.22,.33,.46,.55,.66,.78]
static var _meshes:Dictionary={}

static func attach(root:Node)->MeshInstance3D:
	for part in root.find_children("Meshy_AI_Cheeks*", "MeshInstance3D",true,false):
		var body:=part as MeshInstance3D
		if not body.mesh is ArrayMesh or body.skin==null:continue
		if body.find_blend_shape_by_name(&"CheeksShout")>=0:return body
		var source:=body.mesh as ArrayMesh
		if source.get_blend_shape_count()!=0:continue
		var sk:=body.get_node_or_null(body.skeleton) as Skeleton3D
		var head:=sk.find_bone("head") if sk!=null else -1
		var bind:=-1
		for i in body.skin.get_bind_count():
			if body.skin.get_bind_name(i)==&"head" or (head>=0 and body.skin.get_bind_bone(i)==head):
				bind=i
				break
		if bind<0:continue
		if not _meshes.has(source):_meshes[source]=_build(source,bind)
		var fitted:=_meshes[source] as ArrayMesh
		if fitted!=null:
			body.mesh=fitted
			return body
	return null

static func add_track(clip:Animation,target:NodePath,rally:bool)->void:
	var i:=clip.add_track(Animation.TYPE_BLEND_SHAPE)
	clip.track_set_path(i,target)
	clip.track_set_interpolation_type(i,Animation.INTERPOLATION_LINEAR)
	if rally:
		for k in TIMES.size():clip.blend_shape_track_insert_key(i,TIMES[k],OPEN[k])
	else:
		clip.blend_shape_track_insert_key(i,0.,0.)

static func _build(source:ArrayMesh,head:int)->ArrayMesh:
	var out:=ArrayMesh.new()
	out.resource_name=source.resource_name
	out.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	out.add_blend_shape(&"CheeksShout")
	var packed:Array=source.get("_surfaces")
	var touched:=0
	for surface in source.get_surface_count():
		var a:=source.surface_get_arrays(surface)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var width:=roundi(float(bones.size())/v.size())
		if width!=4 and width!=8:return null
		var delta:=PackedVector3Array()
		delta.resize(v.size())
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
		var restore_normals:=PackedVector3Array()
		restore_normals.resize(normals.size())
		if surface==0:
			for i in v.size():
				var p:=v[i]
				# The shutter fronts and temple bars follow the head; fade
				# outside the sunglasses to keep surrounding skin supple.
				var shades:=smoothstep(.673,.711,p.y)*(1.-smoothstep(.854,.886,p.y))
				shades*=smoothstep(.045,.105,p.z)*(1.-smoothstep(.212,.251,p.z))
				shades*=1.-smoothstep(.231,.281,absf(p.x+.086))
				var lift:=_jaw_lift(p)
				if absf(lift)>.00012:
					touched+=1
					var up:=Vector3(0.,1.,.09)
					delta[i]=-up*lift
					v[i]-=delta[i]
					if i<normals.size():
						var old:=normals[i]
						var eps:=.001
						var g:=Vector3(
							_jaw_lift(p+Vector3.RIGHT*eps)-_jaw_lift(p-Vector3.RIGHT*eps),
							_jaw_lift(p+Vector3.UP*eps)-_jaw_lift(p-Vector3.UP*eps),
							_jaw_lift(p+Vector3.BACK*eps)-_jaw_lift(p-Vector3.BACK*eps))/(2.*eps)
						var fitted:=(old-g*(old.dot(up)/maxf(.55,1.+g.dot(up)))).normalized()
						normals[i]=old.lerp(fitted,.48).normalized()
						restore_normals[i]=old-normals[i]
				var pin:=maxf(shades,smoothstep(.001,.038,absf(lift)))
				if pin>.0001:
					_pin_to_head(bones,weights,i*width,width,head,pin)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_BONES]=bones
		a[Mesh.ARRAY_WEIGHTS]=weights
		var morph:=[]
		morph.resize(Mesh.ARRAY_MAX)
		morph[Mesh.ARRAY_VERTEX]=delta
		if not normals.is_empty():
			a[Mesh.ARRAY_NORMAL]=normals
			morph[Mesh.ARRAY_NORMAL]=restore_normals
		if a[Mesh.ARRAY_TANGENT]!=null:
			var tangents:=PackedFloat32Array()
			tangents.resize(v.size()*4)
			morph[Mesh.ARRAY_TANGENT]=tangents
		var flags:=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if width==8 else 0
		var lods:=preload("res://scripts/muzzle_shapes.gd")._lods(packed[surface].get("lods",[]),v.size())
		out.add_surface_from_arrays(source.surface_get_primitive_type(surface),a,[morph],lods,flags)
		out.surface_set_material(surface,source.surface_get_material(surface))
		out.surface_set_name(surface,source.surface_get_name(surface))
	return out if touched>=15 else null

# Close both bill surfaces toward their meeting line, using the scan's
# front-depth contours so the glass frames and the cheeks stay out.
static func _jaw_lift(p:Vector3)->float:
	var x:=absf(p.x+.087)
	var center:=1.-smoothstep(.053,.087,x)
	var underside:=smoothstep(.511,.563,p.y)
	var lower_depth:=smoothstep(.134,.202,p.z)
	var meet_y:=.706-.028*smoothstep(.020,.075,x)
	var lower:=maxf(0.,meet_y-p.y)*center*underside*lower_depth
	var upper_depth:=smoothstep(.201,.220,p.z)
	var upper:=maxf(0.,p.y-meet_y)*.995*center*upper_depth*(1.-smoothstep(.754,.786,p.y))
	return lower-upper


static func _pin_to_head(bones:PackedInt32Array,w:PackedFloat32Array,i:int,width:int,head:int,mix:float)->void:
	var head_slot:=-1
	var weakest:=i
	for k in range(i,i+width):
		if bones[k]==head:head_slot=k
		if w[k]<w[weakest]:weakest=k
	if head_slot<0:
		head_slot=weakest
		w[head_slot]=0.
		bones[head_slot]=head
	var total:=0.
	for k in range(i,i+width):
		w[k]*=1.-mix
		total+=w[k]
	w[head_slot]+=mix
	total+=mix
	for k in range(i,i+width):w[k]/=total
