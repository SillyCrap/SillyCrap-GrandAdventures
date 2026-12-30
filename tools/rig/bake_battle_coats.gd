extends SceneTree
## Godot 4.8 after import. Run with -s tools/rig/bake_battle_coats.gd -- --write
## Rebuild from the native bodies only. Never sample a fitted or dressed instance.
const OUT := "res://assets/models/folk/coat/"
const TRAVELLERS := ["gomez","belton"]
const ACTING := preload("res://scripts/visual/jui_acting.gd")
const HEROES := ["stiffles","larry"]
const COUNTS := {"stiffles":708,"larry":786,"alf":585,"cat_frantic":425,"ram":275,"gomez":385,"belton":235,"bear":530,"pom_eye":590,"general_pom_kai":305}
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	if not "--write" in OS.get_cmdline_user_args():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if "--heroes" in OS.get_cmdline_user_args():
		quit(0 if bake("stiffles") and bake("larry") else 1)
		return
	if "--stage-alf" in OS.get_cmdline_user_args():
		quit(0 if stage_alf() else 1)
		return
	if "--alf" in OS.get_cmdline_user_args():
		var ok := fitted_body("alf") and fitted_body("alf","alf_playing") and bake("alf")
		quit(0 if ok else 1)
		return
	var chef := "--chef" in OS.get_cmdline_user_args()
	var granny := "--granny" in OS.get_cmdline_user_args()
	var new_pair := "--travellers" in OS.get_cmdline_user_args()
	for key in (["cat_frantic"] if chef else ["ram"] if granny else TRAVELLERS if new_pair else ["bear","ralph"]):
		if not fitted_body(key):
			push_error("Incompatible "+key)
			quit(1)
			return
	for key in (["cat_frantic"] if chef else ["ram"] if granny else TRAVELLERS if new_pair else ["bear","pom_eye","general_pom_kai"]):
		if not bake(key):
			push_error("Cannot bake "+key)
			quit(1)
			return
	quit(0)

# Stage the native guitar-free surface alongside the Blender exports.
# The ordinary scan supplies the same skin and armature for both.
func stage_alf() -> bool:
	var source := "res://animations/alf_noguitar.res"
	if FileAccess.get_sha256(source)!="4e366052e65c87e7094bcf1882aa658378443afa0bf9efefb706547c3decb837":
		push_error("Refit the guitar opening before staging a different Alf body")
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://fitted_tmp/"))
	var a: Array = load(source).surface_get_arrays(0)
	var f := FileAccess.open("res://fitted_tmp/alf_playing.bin",FileAccess.WRITE)
	if not f: return false
	f.store_32(a[Mesh.ARRAY_VERTEX].size())
	f.store_32(a[Mesh.ARRAY_INDEX].size()/3)
	for field in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_INDEX]:
		f.store_buffer(a[field].to_byte_array())
	f.close()
	return true

# Import the Blender surface against the original skin, in its original bind
# order. Mesh LOD indices belong to the new topology, never the old sleeve.
func fitted_body(key: String, variant := "") -> bool:
	var output := key if variant.is_empty() else variant
	var original: Node = load("res://assets/models/folk/"+key+".glb").instantiate()
	var imported: Node = load("res://fitted_tmp/"+output+"_fitted.glb").instantiate()
	var body := original.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var fitted := imported.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	out.add_blend_shape("WhiskerSweep" if key=="belton" else "ClothSweep")
	out.add_blend_shape("WhiskerLift" if key=="belton" else "ClothLift")
	if key in TRAVELLERS:out.add_blend_shape("Brow")
	var pixels: Image = body.mesh.surface_get_material(0).albedo_texture.get_image()
	if pixels.is_compressed() and pixels.decompress()!=OK: return false
	var names := PackedStringArray()
	for j in body.skin.get_bind_count():
		names.append(body.skin.get_bind_name(j))
	var mapping := PackedInt32Array()
	for k in fitted.skin.get_bind_count():
		var j := names.find(fitted.skin.get_bind_name(k))
		if j<0:return false
		var expected := body.skin.get_bind_pose(j)
		var exported := fitted.skin.get_bind_pose(k)
		# The Blender round-trip introduces tiny leg-axis drift (up to
		# 2.61e-5 at Chef's toe pads). Always bind to the original skin.
		var matches := expected.is_equal_approx(exported)
		var leg := key=="ram" and names[j].get_slice(".",0) in ["thigh","shin","foot","hoof"]
		var chef_leg := key=="cat_frantic" and names[j].get_slice(".",0) in ["thigh","shin","foot","toe_pad"]
		if key=="alf" or chef_leg or leg or (key=="gomez" and names[j].begins_with("toe_pad.")):
			var tolerance := .000027 if chef_leg and names[j].begins_with("toe_pad.") else .00002
			matches = expected.origin.is_equal_approx(exported.origin)
			for axis in 3:
				matches = matches and expected.basis[axis].distance_to(exported.basis[axis]) < tolerance
		if not matches:
			push_error("Wrong rest transform: "+fitted.skin.get_bind_name(k))
			return false
		mapping.append(j)
	if mapping.size()!=names.size(): return false
	for si in body.mesh.get_surface_count():
		var mesh := fitted.mesh if si == 0 else body.mesh
		var a := mesh.surface_get_arrays(si)
		if si == 0:
			var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
			for i in joints.size(): joints[i] = mapping[joints[i]]
			a[Mesh.ARRAY_BONES] = joints
		elif key=="cat_frantic" and si==2:
			# The painted pupil islands were inheriting jaw, tongue,
			# leg and paw weights. Match their new rigid head borders.
			var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var values: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var stride: int = joints.size()/a[Mesh.ARRAY_VERTEX].size()
			var head := names.find("head")
			if head<0:return false
			joints.fill(0)
			values.fill(0.)
			for row in range(0,joints.size(),stride):
				joints[row]=head
				values[row]=1.
			a[Mesh.ARRAY_BONES]=joints
			a[Mesh.ARRAY_WEIGHTS]=values
		var lods := {}
		var levels: Array = mesh.get("_surfaces")[si].get("lods",[])
		if a[Mesh.ARRAY_VERTEX].size() >= 65536: return false
		for i in range(0,levels.size(),2):
			var bytes: PackedByteArray = levels[i+1]
			var indices := PackedInt32Array()
			for offset in range(0,bytes.size(),2): indices.append(bytes.decode_u16(offset))
			lods[levels[i]]=indices
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size()==a[Mesh.ARRAY_VERTEX].size()*8 else 0
		var shapes := cloth_shapes(key,a,pixels,si)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes,lods,flags)
		if out.get_surface_count()!=si+1:return false
		out.surface_set_name(si,body.mesh.surface_get_name(si))
	out.set_meta("bind_names",names)
	out.set_meta("body_name",str(body.name))
	out.set_meta("source_indices",body.mesh.surface_get_array_index_len(0))
	print(key, " fitted ", out.surface_get_array_index_len(0)/3," body triangles")
	original.free()
	imported.free()
	return ResourceSaver.save(out,OUT+output+"_hide.res",ResourceSaver.FLAG_COMPRESS)==OK

# Each physical mode is a displacement from the original surface. Share
# weights across UV seams, pin the robe belt and towel collar, and taper
# the motion down to zero where cloth meets the body.
func cloth_shapes(key:String, a:Array, pixels:Image, surface:int)->Array:
	var p:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var mask := {}
	var count := 0
	for i in p.size():
		var v := p[i]
		var w := 0.
		if key=="alf":
			# Loose ends of the rainbow headband behind the left lens.
			w = smoothstep(.037,.081,-v.x)*(1.-smoothstep(.737,.846,v.y))
			w *= smoothstep(.669,.717,v.y)*(1.-smoothstep(.133,.167,v.z))
		elif surface==0 and key=="ralph":
			# The robe flares between the knees and the belt.
			var edge := Vector2(v.x,v.z+.048).length()
			w = smoothstep(.14,.18,v.y)*(1.-smoothstep(.188,.368,v.y))*smoothstep(.117,.18,edge)
		elif surface==0 and key=="bear":
			var col:=pixels.get_pixelv(Vector2i(uv[i].posmod(1.)*Vector2(pixels.get_size())))
			var ends := smoothstep(.068,.112,absf(v.x))*(1.-smoothstep(.145,.176,absf(v.x)))
			var face := smoothstep(.065,.10,v.z)*(1.-smoothstep(.145,.19,v.z))
			w = ends*face*smoothstep(.51,.561,v.y)*(1.-smoothstep(.582,.742,v.y))*smoothstep(.23,.51,col.g)
		elif key=="cat_frantic" and surface==0:
			# Only the lower red waistcoat panels move. The cut runs
			# across UV islands, so resolve the strongest mask per seam.
			var c := pixels.get_pixelv(Vector2i(uv[i].posmod(1.)*Vector2(pixels.get_size())))
			w = smoothstep(.22,.31,v.y)*(1.-smoothstep(.35,.475,v.y))
			w *= smoothstep(.05,.16,absf(v.x))*(1.-smoothstep(.132,.223,v.z))
			w *= smoothstep(.06,.165,c.r-1.27*c.g)
		elif key=="ram":
			# The quilted hem sits off-center above her staggered hooves.
			var edge := Vector2(v.x-.092,v.z+.126).length()
			w = smoothstep(.15,.204,edge)*smoothstep(.272,.321,v.y)*(1.-smoothstep(.359,.461,v.y))
			w *= 1.-smoothstep(.093,.135,v.z)
		elif key=="gomez":
			# The hanging coat flares either side of the staggered knees.
			var flare := maxf(absf(v.x),-v.z)
			w = smoothstep(.12,.161,v.y)*(1.-smoothstep(.21,.411,v.y))*smoothstep(.125,.195,flare)
			w *= 1.-smoothstep(.16,.226,-v.z)*smoothstep(.086,.182,-v.x)
			w *= 1.-smoothstep(.25,.3,-v.x)
		elif key=="belton":
			# White steam curls either side of the muzzle. Keep the
			# brass nose ring and the lower jaw independent of the tips.
			var c := pixels.get_pixelv(Vector2i(uv[i].posmod(1.)*Vector2(pixels.get_size())))
			var edge := absf(v.x-.05)
			w = smoothstep(.056,.111,edge)*smoothstep(.357,.421,v.z)
			w *= smoothstep(.647,.686,v.y)*(1.-smoothstep(.723,.771,v.y))*smoothstep(.38,.69,c.g)
		mask[v] = maxf(mask.get(v,0.),w)
	var shapes := []
	for mode in (3 if key in TRAVELLERS else 2):
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		var offsets := PackedVector3Array()
		offsets.resize(p.size())
		for i in p.size():
			var v := p[i]
			var w:float = mask[v]
			if mode==0 and w>.1:count+=1
			if mode==2:
				# Inner corners up for Gomez, down for Belton. Fade below
				# the hat and above the gaze so the irises stay put.
				var dog := key=="gomez"
				var edge := absf(v.x-(.082 if dog else .05))
				var high := .781 if dog else .804
				var brow := smoothstep(high-.036,high,v.y)*(1.-smoothstep(high,high+.047,v.y))
				brow *= 1.-smoothstep(.044,.124,edge)
				brow *= smoothstep(.134,.186,v.z) if dog else smoothstep(.296,.369,v.z)
				offsets[i] = Vector3(0.,.018 if dog else -.022,.008)*brow
			elif key=="alf":
				offsets[i] = w*(Vector3(.014,.006,0.) if mode==0 else Vector3(-.012,.014,-.017))
			elif key=="gomez":
				var out := Vector3(v.x,0.,v.z).normalized()
				offsets[i] = w*(Vector3(.042,.013*signf(v.x),0.) if mode==0 else .045*out+Vector3.UP*.032)
			elif key=="belton":
				offsets[i] = w*(Vector3(.009,.013*signf(v.x-.05),0.) if mode==0 else Vector3(0.,.024,.012))
			elif key=="cat_frantic":
				var flare := Vector3(v.x,0.,v.z+.035).normalized()
				offsets[i] = w*(Vector3(.028,.008*signf(v.x),0.) if mode==0 else .03*flare+Vector3.UP*.024)
			elif key=="ram":
				var out := Vector3(v.x-.092,0.,v.z+.126).normalized()
				offsets[i] = w*(Vector3(.022,.008*signf(out.x),0.) if mode==0 else .023*out+Vector3.UP*.017)
			elif key=="ralph":
				var out := Vector3(v.x,0.,v.z+.048).normalized()
				offsets[i] = w*(Vector3(.018,.006*signf(v.x),0.) if mode==0 else .024*out+Vector3.UP*.012)
			else:
				offsets[i] = w*(Vector3(.012,.004*signf(v.x),0.) if mode==0 else Vector3(.0,.008,.022))
		d[Mesh.ARRAY_VERTEX]=offsets
		var normals := PackedVector3Array()
		normals.resize(p.size())
		d[Mesh.ARRAY_NORMAL]=normals
		if a[Mesh.ARRAY_TANGENT]!=null:
			var tangents:=PackedFloat32Array()
			tangents.resize(p.size()*4)
			d[Mesh.ARRAY_TANGENT]=tangents
		shapes.append(d)
	if surface==0:print(key," free material vertices ",count)
	return shapes

func strongest(row: PackedFloat32Array) -> int:
	var best := 0
	for i in row.size():
		if row[i]>row[best]:best=i
	return best

func allowed(key:String, p:Vector3, joint:String, color:Color)->bool:
	var tail := joint.begins_with("tail")
	if key=="stiffles":
		# Sweep his chest, nape, flanks and tuft. Leave the entire horn,
		# bell, eye region, lower jaw and hoof cuffs clear.
		if color.g<.17 or color.b>color.r*1.04 or color.g>color.r*1.08:return false
		if tail:return p.z<-.766
		if joint=="neck":return p.y<.23 and p.z<.54
		if joint in ["hips","chest"]:return p.y>-.38 and p.z>-.72
		return joint.ends_with("_upper") and p.y>-.535
	if key=="larry":
		# White fleece only. Keep the scarf, can, pack, buckles and painted
		# goggles intact, including the irregular edge of the leather straps.
		if color.r<.51 or color.g<color.r*.8 or color.b<color.r*.68:return false
		if tail:return p.z<-.57 and p.y>-.16
		if joint=="neck":return p.y>.158 and p.y<.495 and p.z<.57
		if joint in ["hips","chest"]:return p.y<-.21 and p.y>-.445
		return joint.ends_with("_upper") and p.y>-.616
	if key=="alf":
		# Cream locks, never on the leather, peace sign, shades or wood.
		if color.g<.46 or color.g<.76*color.r or color.b<.51*color.r or color.b>color.r: return false
		if joint=="alf_tail_tuft":return p.z<-.332
		if joint=="head":
			if p.y>.88:return p.z>.205 and absf(p.x-.018)<.089
			return p.y>.685 and p.y<.778 and p.z>.184 and p.z<.285 and absf(p.x-.023)>.06
		if joint=="neck":return p.y>.514 and p.y<.69 and p.z>.122
		if joint.begins_with("frontupper"):return p.y>.172 and p.y<.337
		if joint.begins_with("backupper"):return p.y>.158 and p.z<-.18 and p.y<.49
		return false
	if key=="cat_frantic":
		if tail:return p.x<-.18 and p.z<-.105
		if joint=="head":
			return p.y>.557 and p.y<.75 and absf(p.x-.043)>.157 and p.z<.176
		if joint in ["upperarm.R","forearm.R"]:return p.x>.235 and p.z<.235
		if joint.begins_with("thigh"):return p.y>.116 and p.y<.24 and p.z>-.135
		return false
	if key=="ram":
		# Short cream fleece at the temples, cheeks and sock tops.
		# Exclude the red hood, horn curls, lenses and muzzle.
		if color.g<.38 or color.g<.73*color.r:return false
		if joint.begins_with("hoof."):return p.y>.064 and p.y<.127
		if joint!="head" or p.z<.138 or p.z>.292:return false
		var side := absf(p.x+.013)
		if p.y>.89:return side<.102 and p.y<.959 and p.z>.183
		return p.y>.697 and p.y<.86 and side>.085 and side<.15 and p.z<.262
	if key=="gomez":
		if tail:return p.x<-.144 and p.z<-.163
		if joint=="head":
			return p.y<.788 and p.y>.626 and absf(p.x-.076)>.102 and p.z<.239
		return joint in ["chest","spine"] and p.z>.082 and absf(p.x)<.072 and p.y<.60 and color.b>.37
	if key=="belton":
		if tail:return joint=="tail.tip" and p.y>.368 and p.z<-.426
		if p.y>.68 or p.z>.325 or p.y<.38:return false
		return joint in ["chest","upperarm.L","upperarm.R","spine"] and color.r>color.g*1.65 and color.r>.34
	if key=="bear":
		if joint.begins_with("glove") or p.y<.48: return false
		if p.z>.095 and absf(p.x)<.15 and p.y>.70 and p.y<.95: return false
		return color.r<.61 and color.r<color.g*1.9+.03 and color.g<.59
	# Keep the iris, claws, pointed ears, pauldrons, helmet, cape and shaft clear.
	var pink := color.r>.42 and color.r>color.g*1.38 and color.b>color.g*1.14
	var gold := color.r>.42 and color.g>color.b*1.4
	if tail: return gold
	if not pink: return false
	if key=="pom_eye":
		return p.y>.29 and not (p.z>.46 and absf(p.x)<.39 and p.y>.55)
	return joint in ["head","ear.L","ear.R","ear_tip.L","ear_tip.R"] and (absf(p.x)>.19 or p.y<1.17)


# Two independent food pockets in each hero's actual muzzle. Use a smooth
# rest-space field so every duplicate at a UV seam gets the same delta.
# The inverse transpose and forward derivative transport normals and tangents.
func hero_cheeks(key: String, body: MeshInstance3D, names: PackedStringArray) -> bool:
	var source := body.mesh as ArrayMesh
	if source.get_blend_shape_count()!=0 or names.find("jaw")<0:return false
	var goat := key=="stiffles"
	var units: float = ACTING.IMPORT_SCALE[key]
	var centers := [Vector3(-.191,.141,.636),Vector3(.139,.14,.61)] if goat else [Vector3(-.226,.432,.604),Vector3(.095,.428,.637)]
	var radius := Vector3(.111,.121,.149) if goat else Vector3(.111,.085,.117)
	radius *= units
	for side in 2:
		centers[side] *= units
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	out.add_blend_shape(&"JuiCheekMinusX")
	out.add_blend_shape(&"JuiCheekPlusX")
	var count := [0,0]
	for si in source.get_surface_count():
		var a := source.surface_get_arrays(si)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var shapes := []
		for side in 2:
			var morph := []
			morph.resize(Mesh.ARRAY_MAX)
			var offsets := PackedVector3Array()
			var normals := PackedVector3Array()
			var tangents := PackedFloat32Array()
			offsets.resize(v.size())
			if a[Mesh.ARRAY_NORMAL]!=null:normals.resize(v.size())
			if a[Mesh.ARRAY_TANGENT]!=null:tangents.resize(v.size()*4)
			var axis := Vector3(-1. if side==0 else 1.,.08,.19)*(.058 if goat else .046)*units
			# Do not touch the eye sockets, mouth lining or Larry's neck insert.
			if si==0:
				for j in v.size():
					var q:Vector3=(v[j]-centers[side])/radius
					var r := 1.-q.length_squared()
					if r<=0.:continue
					count[side]+=1
					var grad := -4.*r*q/radius
					offsets[j]=axis*r*r
					var n:Vector3=a[Mesh.ARRAY_NORMAL][j]
					normals[j]=(n-grad*(axis.dot(n)/(1.+axis.dot(grad)))).normalized()-n
					if not tangents.is_empty():
						var tangents0:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
						var t := Vector3(tangents0[4*j],tangents0[4*j+1],tangents0[4*j+2])
						var delta := (t+axis*grad.dot(t)).normalized()-t
						for k in 3:tangents[4*j+k]=delta[k]
			morph[Mesh.ARRAY_VERTEX]=offsets
			if not normals.is_empty():morph[Mesh.ARRAY_NORMAL]=normals
			if not tangents.is_empty():morph[Mesh.ARRAY_TANGENT]=tangents
			shapes.append(morph)
		var lods := preload("res://scripts/muzzle_shapes.gd")._lods(source.get("_surfaces")[si].get("lods",[]),v.size())
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size()==8*v.size() else 0
		out.add_surface_from_arrays(source.surface_get_primitive_type(si),a,shapes,lods,flags)
		if out.get_surface_count()!=si+1:return false
		out.surface_set_name(si,source.surface_get_name(si))
	if mini(count[0],count[1])<20:return false
	out.set_meta("bind_names",names)
	out.set_meta("body_name",str(body.name))
	out.set_meta("source_indices",source.surface_get_array_index_len(0))
	print(key," independent cheek vertices ", count)
	return ResourceSaver.save(out,OUT+key+"_hide.res",ResourceSaver.FLAG_COMPRESS)==OK

func bake(key:String)->bool:
	rng.seed=17293+int(COUNTS[key])
	var file := key+".glb" if key in ["bear","ram","cat_frantic","alf"] or key in TRAVELLERS else "snow_enemies/"+key+"/"+key+".gltf"
	var path := "res://assets/models/"+key+".glb" if key in HEROES else "res://assets/models/folk/"+file
	var source = load(path).instantiate()
	var body := source.find_children("Meshy_AI_*" if key in HEROES else "*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var mesh := body.mesh as ArrayMesh
	var names := PackedStringArray()
	for i in body.skin.get_bind_count(): names.append(body.skin.get_bind_name(i))
	if key in HEROES:
		if not hero_cheeks(key,body,names):
			source.free()
			return false
		mesh = load(OUT+key+"_hide.res") as ArrayMesh
	var pixels: Image = body.mesh.surface_get_material(0).albedo_texture.get_image()
	if pixels.is_compressed() and pixels.decompress()!=OK: return false
	if key in ["bear","ram","cat_frantic","alf"] or key in TRAVELLERS: mesh = load(OUT+key+"_hide.res") as ArrayMesh
	var a := mesh.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var bone:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var weight:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var stride:=int(bone.size()/p.size())
	var base:=PackedVector3Array()
	var bristle:=PackedVector3Array()
	var stream:=PackedVector3Array()
	var sweep_side:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var bones:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var faces:=PackedInt32Array()
	var used:={}
	var cell:=.022 if key=="bear" else .037 if key=="pom_eye" else .019
	var common := {}
	if key=="alf":
		cell = .012
		var other: Array = load(OUT+"alf_playing_hide.res").surface_get_arrays(0)
		for j in other[Mesh.ARRAY_VERTEX].size():
			common[other[Mesh.ARRAY_VERTEX][j]]=j
	# Keep density and placement in the sculpt's space, then emit every
	# root, tip and blend delta in the units of the imported skeleton.
	var units: float = ACTING.IMPORT_SCALE.get(key,1.0)
	if key in HEROES:cell=(.026 if key=="stiffles" else .024)*units
	if key=="cat_frantic":cell=.014
	if key=="ram":cell=.009
	if key in TRAVELLERS:cell=.013 if key=="gomez" else .011
	# Don't plant a fixed lock on independently animated eyelids, corrective
	# facial shapes, or loose cloth. Allow less travel than the root inset.
	var deformations := mesh.surface_get_blend_shape_arrays(0)
	var normalized := mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var checked := {}
	for _trial in 170000:
		if used.size()==COUNTS[key]:break
		var i:=rng.randi_range(0,p.size()-1)
		var id:=Vector3i((p[i]/cell).floor())
		if used.has(id) or checked.has(i):continue
		checked[i]=true
		var c:=pixels.get_pixel(int(fposmod(uv[i].x,1.)*pixels.get_width()),int(fposmod(uv[i].y,1.)*pixels.get_height()))
		var row:=weight.slice(i*stride,(i+1)*stride)
		var joint:=names[bone[i*stride+strongest(row)]]
		if not allowed(key,p[i]/units,joint,c):continue
		if key=="alf" and not common.has(p[i]):continue
		var safe := true
		for mode in deformations:
			var offset: Vector3 = mode[Mesh.ARRAY_VERTEX][i]
			if normalized: offset -= p[i]
			if offset.length()>.10*cell:
				safe = false
				break
		if not safe:continue
		used[id]=true
		var out:=n[i].normalized()
		var length:=cell*rng.randf_range(1.22,2.24)
		var sweep:=Vector3(signf(p[i].x)*.38,-1.,-.55)
		if joint.begins_with("tail"):sweep=Vector3(.16,.75,-.4)
		if key in HEROES:
			length*=.85 if key=="larry" else .72
			if joint=="neck":sweep=Vector3(signf(p[i].x)*.12,-1.,.29)
			if joint.ends_with("_upper"):sweep=Vector3(.1,-1.,-.22)
			if joint=="tail":sweep=Vector3(0.,.18,-1.)
			if joint in ["chest","hips"]:sweep=Vector3(.0,-.61,-.94)
			if sweep.slide(out).length_squared()<.01:sweep=Vector3.RIGHT
		if key=="cat_frantic":
			length*=.90 if joint.begins_with("tail") else .58
			if joint=="head":sweep=Vector3(signf(p[i].x-.043),-.42,-.77)
			if joint in ["upperarm.R","forearm.R"]:sweep=Vector3(.3,-.45,-1.)
		if key=="alf":
			length*=.71 if joint=="head" else 1.
			if joint=="alf_tail_tuft":sweep=Vector3(-.48,.42,-.94)
			elif joint=="head" and p[i].y>.88:sweep=Vector3(signf(p[i].x-.018)*.6,-.7,.51)
			elif joint=="head":sweep=Vector3(signf(p[i].x-.023)*.62,-.74,-.68)
			elif joint=="neck":sweep=Vector3(.12,-1.,.45)
		if key=="ram":length*=.68
		if key=="belton" and not joint.begins_with("tail"):length*=.59
		if key=="gomez" and joint=="head":sweep=Vector3(signf(p[i].x-.076),-.46,-.65)
		if joint.begins_with("ear") or (key=="bear" and p[i].y>.94):sweep.y=1.
		var along:=sweep.slide(out).normalized()
		var across:=along.cross(out).normalized()
		var start:=base.size()
		var root:=p[i]-out*cell*.16
		var tilt:=rng.randf_range(-.32,.32)
		for k in 5:
			var u:float=[0.,0.,.51,.55,1.][k]
			var width:float=[-.45,.45,-.33,.34,.0][k]
			var v:=root+across*(width*cell+tilt*length*u)+length*u*(along*.84+out*(.68-.19*u))
			base.append(v)
			bristle.append((out*.52-along*.29)*u*u*length)
			stream.append((Vector3.BACK*-.66-out*.13)*length*u*u)
			sweep_side.append(Vector3.RIGHT*length*.43*u*u)
			normals.append((out+across*width*.32).normalized())
			var shade:float=[.61,.65,.93,.99,1.17][k]
			colors.append(Color(c.r*shade,c.g*shade,c.b*shade))
			# All five vertices use the exact source vertex influences.
			bones.append_array(bone.slice(i*stride,(i+1)*stride))
			weights.append_array(row)
		for j in [0,2,1,1,2,3,2,4,3]:faces.append(start+j)
	print(key," locks=",used.size()," triangles=",faces.size()/3," stride=",stride)
	if used.size()!=COUNTS[key]:return false
	var fur:=ArrayMesh.new()
	fur.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	var shapes:=[]
	for title in ["Bristle","Stream","Sway"]:
		fur.add_blend_shape(title)
		var d:=[]
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX]=bristle if title=="Bristle" else stream if title=="Stream" else sweep_side
		var normals_delta:=PackedVector3Array()
		normals_delta.resize(base.size())
		d[Mesh.ARRAY_NORMAL]=normals_delta
		shapes.append(d)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=base
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_BONES]=bones
	data[Mesh.ARRAY_WEIGHTS]=weights
	data[Mesh.ARRAY_INDEX]=faces
	var half := PackedInt32Array()
	for j in range(0,faces.size(),18): half.append_array(faces.slice(j,j+9))
	var lods := {.012:half}
	if key in HEROES or key in TRAVELLERS or key in ["ram","cat_frantic","alf"]:
		# Narrow to a single tapered blade on every other root before
		# the distance cutoff. Keep the original animated tips.
		var far := PackedInt32Array()
		for i in range(0,base.size(),10):
			far.append(i)
			far.append(i+4)
			far.append(i+1)
		lods[.024] = far
	fur.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,shapes,lods,Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
	if fur.get_surface_count()!=1:return false
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.93
	mat.metallic_specular=.18
	fur.surface_set_material(0,mat)
	fur.set_meta("body_name",str(body.name))
	fur.set_meta("model",key)
	fur.set_meta("bind_names",names)
	fur.set_meta("source_indices",mesh.surface_get_array_index_len(0))
	source.free()
	return ResourceSaver.save(fur,OUT+key+"_coat.res",ResourceSaver.FLAG_COMPRESS)==OK
