extends SkeletonModifier3D
## Only visuals. The eaten berry has no Area and no collision. Sample the
## final skeleton after the animal's gait, look, ears and facial controls.
const Acting := preload("res://scripts/visual/jui_acting.gd")
const Fine := preload("res://scripts/visual/how_fine.gd")
var rig: Skeleton3D
var face: SkeletonModifier3D
var joints := {}
var key: String
var head: int
var profile: Array
var berry: Node3D
var eyes: Array[Node3D] = []
var tears: Array[Node3D] = []
var clouds: Array[Node3D] = []
var mounts: Array[int] = []
var hot := false
var age := 0.
var release := -1.
var last_lip := Vector3.INF
static var sphere: SphereMesh
var flush: StandardMaterial3D
static var paints := {}


func prepare(sk: Skeleton3D, who: String, source: SkeletonModifier3D) -> void:
	name = "JuiBite"
	rig = sk
	face = source
	for i in sk.get_bone_count():
		joints[sk.get_bone_name(i)]=i
	key = who
	head = sk.find_bone("head")
	profile = Acting.PROFILES[who]
	sk.add_child(self)
	berry = load("res://scripts/props/jui_jui.gd").berry_model(1.)
	add_child(berry)
	for side in 2:
		var eye := sk.find_bone(("eye.L" if side==0 else "eye.R") if key=="super_slug" else ("eye_R" if side==0 else "eye_L"))
		if key=="carl":eye=sk.find_bone("carl_eye.L" if side==0 else "carl_eye.R")
		mounts.append(eye if eye>=0 else head)
	for side in 2:
		var suffix := (".L" if side==0 else ".R")
		if key in ["stiffles","larry"]:suffix=".R" if side==0 else ".L"
		var ear := sk.find_bone("ear"+suffix)
		if ear<0:ear=sk.find_bone(key+"_ear"+suffix)
		mounts.append(ear if ear>=0 else head)


func _part(parent: Node3D, fill: String) -> MeshInstance3D:
	if not sphere:
		sphere=SphereMesh.new()
		sphere.radial_segments=10
		sphere.rings=5
		sphere.radius=1.
		sphere.height=2.
	if not paints.has(fill):
		var mat := StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(fill)
		paints[fill]=mat
	var part := MeshInstance3D.new()
	part.mesh=sphere
	part.material_override=paints[fill]
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end=Fine.swap(24.,12.)
	parent.add_child(part)
	return part


func _build_heat() -> void:
	# Per-actor alpha, shared skinned geometry. The flush follows the eye
	# surface even on side views, without covering the lid or pupil.
	var library: Resource=load("res://assets/models/folk/coat/jui_eyes.res")
	flush=StandardMaterial3D.new()
	flush.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	flush.vertex_color_use_as_albedo=true
	flush.vertex_color_is_srgb=true
	flush.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 2:
		var piece: ArrayMesh=library.get_meta(key+str(i),null)
		if piece:
			var source := rig.get_node_or_null(NodePath(piece.get_meta("body_name"))) as MeshInstance3D
			if source and source.skin and source.mesh.surface_get_array_index_len(0)==piece.get_meta("source_indices"):
				var eye := MeshInstance3D.new()
				eye.name="SpicyEye"+str(i)
				eye.mesh=piece
				eye.material_override=flush
				eye.skeleton=NodePath("../..")
				eye.skin=source.skin
				eye.transform=source.transform
				eye.layers=source.layers
				eye.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				eye.visibility_range_end=Fine.swap(24.,12.)
				add_child(eye)
				eyes.append(eye)
		var tear := _part(self,"4fd6ff")
		var shine := _part(tear,"e7ffff")
		shine.scale=Vector3(.42,.31,.34)
		shine.position=Vector3(-.21,.21,.77)
		tears.append(tear)
		for k in (3 if Fine.lite else 5):
			var ball := _part(self,"fff3db" if k%2 else "fffcf4")
			clouds.append(ball)


func begin(spicy: bool) -> void:
	active=true
	hot=spicy
	age=0.
	release=-1.
	if hot and not flush:_build_heat()
	for item in eyes+tears+clouds:item.visible=hot
	if not modification_processed.is_connected(place):modification_processed.connect(place)
	show()
	place()


func finish() -> void:
	if modification_processed.is_connected(place):modification_processed.disconnect(place)
	last_lip=Vector3.INF
	hot=false
	active=false
	hide()


func _bone_point(bone: int, at: Vector3) -> Vector3:
	return rig.get_bone_global_pose(bone)*(rig.get_bone_global_rest(bone).affine_inverse()*at)


func place() -> void:
	if not visible:return
	var lip := _bone_point(head,profile[0])
	last_lip=rig.to_global(lip)
	var size := 1.76 if key in ["stiffles","larry"] else 1.
	var frame := (rig.get_bone_global_pose(head).basis*rig.get_bone_global_rest(head).basis.inverse()).orthonormalized()
	berry.visible=age<.39
	if berry.visible:
		var u := smoothstep(0.,.32,age)
		var bite := 1.-smoothstep(.255,.39,age)
		var scoop := Vector3(.062*(1.-u),-.20*(1.-u)+.085*sin(u*PI),.15*(1.-u)+.037*bite)
		var radius := .147*size*bite*(.67+.33*smoothstep(0.,.08,age))
		berry.basis=frame*Basis(Vector3.RIGHT,-.45+u*1.2)*Basis(Vector3.BACK,.68*(1.-u))*radius
		berry.position=lip+frame*scoop*size-berry.basis.y*.42
	if not hot:return
	var heat := smoothstep(.35,.61,age)*(1.-smoothstep(.015,.32,release))
	flush.albedo_color=Color(1.,1.,1.,heat*(.94+.06*sin(26.*age)))
	var r: float=profile[5]
	var count := clouds.size()/2
	for i in 2:
		var side := -1. if i==0 else 1.
		var at := _bone_point(mounts[i],profile[i+1])
		var u := fposmod(age*2.9+.37*i,1.)
		tears[i].position=at+frame*Vector3(side*r*(.55+.63*u),-r*.67-.12*size*u*u,r*.20+u*.037)
		tears[i].scale=Vector3(.8,1.5,.8)*maxf(.0001,heat*minf(size*.019,r*.48)*sin(PI*u))
		var vent := _bone_point(mounts[i+2],profile[i+3])
		for k in count:
			var puff := clouds[i*count+k]
			var v := fposmod(age*2.14-float(k)/count+.18*i,1.)
			var arc := Vector3(side*(.023+.24*v),.12*v+.115*v*v+.020*sin(TAU*v+i),.036*sin(PI*v))
			puff.position=vent+frame*arc*size
			puff.scale=Vector3(1.23-.5*v,.75+.45*v,1.)*maxf(.0001,heat*size*(.022+.051*v)*(1.-smoothstep(.71,1.,v)))


# This modifier follows the ordinary gait, head look, hat, ears, and face.
# Rotate in skeleton space about each original pivot, preserving the local
# link lengths. The existing contacts, collision and action clocks still win.
func _turn(id: StringName, radians: Vector3) -> void:
	if not joints.has(id) or radians.length_squared()<.000001:return
	var i:int=joints[id]
	var frame:=rig.get_bone_global_pose(i).basis.orthonormalized()
	var local:=frame.transposed()*Basis.from_euler(radians)*frame
	rig.set_bone_pose_rotation(i,(rig.get_bone_pose_rotation(i)*local.get_rotation_quaternion()).normalized())


func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not visible or not is_instance_valid(face) or not is_instance_valid(face.owner_actor):return
	var catch_ := Acting.beat(age,.05,.215,.35)
	var gulp := 0. if hot else Acting.beat(age,.96,1.13,1.39)
	var shock := Acting.beat(age,.307,.492,.74) if hot else 0.
	var held := smoothstep(.52,.76,age)*(1.-smoothstep(-.04,.06,release)) if hot else 0.
	var recoil := Acting.beat(release,.0,.083,.265) if hot else 0.
	var settle := Acting.beat(release,.13,.236,.366) if hot else 0.
	var beat:float=face.foot_beat
	var alarm:=shock+.44*held+.66*recoil-.17*settle
	var lean:=.068*catch_-.082*gulp-.15*shock-.116*recoil+.053*settle
	# Leave fast actions, carried objects and other NPC rigs in control.
	if not face.owner_actor is Pet:return
	var pet:=face.owner_actor as Pet
	var grounded:=pet.is_on_floor()
	if not hot and (not pet.moves.clip.is_empty() or pet.charging>0. or pet.winding or pet.scooting):return
	if joints.has(&"neck"):
		_turn(&"neck",Vector3(lean,0.,-.026*beat))
	elif grounded and key!="ram":
		_turn(&"chest",Vector3(lean*.74,-.039*beat,.054*beat))
	if hot:
		# Correct only the residual heading change after the body turns.
		# This avoids a backwards neck snap when the camera swings around.
		var forward:=rig.global_basis.orthonormalized().z
		var gap:=wrapf(face.aim_yaw-atan2(forward.x,forward.z),-PI,PI)
		_turn(&"head",Vector3(0.,clampf(gap,-.41,.41)*held,0.))
	match key:
		"stiffles", "larry", "carl", "alf", "casey":
			var prefix: String = key+"_" if key in ["carl","alf","casey"] else ""
			for i in 2:
				var ear: StringName = prefix+("ear.L" if i==0 else "ear.R")
				var side:=signf(rig.get_bone_global_rest(joints[ear]).origin.x) if joints.has(ear) else 1.
				var flick:=alarm+.18*catch_+.12*beat*side
				var upright:=key in ["larry","alf","casey"]
				_turn(ear,Vector3(-.34*flick if upright else .08*flick,.09*side*flick,(.15 if upright else .365)*side*flick))
			if key=="larry":
				_turn(&"ear_tip.L",Vector3(-.24*alarm,.0,.058*beat))
				_turn(&"ear_tip.R",Vector3(-.19*alarm,.0,-.08*beat))
			if key=="carl":_turn(&"carl_bird_head_bob",Vector3(-.21*alarm,.17*beat,0.))
			_turn(&"tail",Vector3(.21*alarm+.13*gulp,.15*beat,.0))
		"walter", "cheeks":
			if not grounded:return
			# Two flustered wing beats. The horn stays with Cheeks' arm.
			var flap:float=alarm*(.31+.16*sin(age*29.)) if key=="walter" else .173*alarm
			_turn(&"upperarm.L",Vector3(.08*beat,0.,-flap))
			_turn(&"upperarm.R",Vector3(-.08*beat,0.,flap))
			_turn(&"forearm.L",Vector3(.0,-.11*beat,-.32*flap))
			_turn(&"forearm.R",Vector3(.0,-.11*beat,.32*flap))
		"belton":
			# Boxer tucks his elbows and snaps both shoulders up on the kick.
			_turn(&"upperarm.L",Vector3(-.28*alarm,.075*beat,-.12*alarm))
			_turn(&"upperarm.R",Vector3(-.28*alarm,.075*beat,.12*alarm))
		"ram":
			# Preserve both handles and the planted cane.
			_turn(&"ear.L",Vector3(-.18*alarm,0.,-.28*alarm))
			_turn(&"ear.R",Vector3(-.1*alarm,0.,.14*alarm))
		"ralph":
			_turn(&"forearm.L",Vector3(-.15*alarm,.16*beat,.12*shock))
			_turn(&"wrist.L",Vector3(.23*beat,-.17*alarm,.12*alarm))
		"gomez", "cat_frantic":
			_turn(&"ear.L",Vector3(.22*alarm,.09*beat,-.23*alarm))
			_turn(&"ear.R",Vector3(.24*alarm,-.07*beat,.21*alarm))
			_turn(&"tail.mid",Vector3(.20*alarm,.13*beat,0.))
			_turn(&"tail.tip",Vector3(.15*alarm,.25*beat,0.))
		"super_slug":
			# His bottle and flight controls stay independent of the gag.
			_turn(&"stalk.L",Vector3(-.24*alarm,.0,.158*alarm+.085*beat))
			_turn(&"stalk.R",Vector3(-.21*alarm,.0,-.153*alarm+.074*beat))
