extends SceneTree
## Bake the in-place cycles on the actual imported hoof chains.
const JUMP := preload("res://scripts/visual/carl_jump.gd")
const MODEL := "res://assets/models/folk/carl.glb"
const OUT := "res://animations/walk/"
const SAMPLES := 64

func _initialize() -> void:
	call_deferred(&"run")

func run() -> void:
	var n := (load(MODEL) as PackedScene).instantiate()
	root.add_child(n)
	var sk := n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap := n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	load("res://scripts/character_walk.gd").apply(ap,"carl")
	var helper = load("res://scripts/visual/carl_jump.gd").new()
	helper.setup(n,sk)
	sk.add_child(helper)
	var ok := true
	for fast: bool in [false,true]:
		var key := "run" if fast else "walk"
		var clip:=bake(sk,ap.get_animation(key),helper._limbs,fast)
		ok=ResourceSaver.save(clip,OUT+"carl_playable_"+key+".res")==OK and ok
	quit(0 if ok else 1)

func bake(sk: Skeleton3D, source: Animation, limbs: Array, fast: bool) -> Animation:
	var clip := source.duplicate() as Animation
	clip.loop_mode=Animation.LOOP_LINEAR
	var base_path := String(clip.track_get_path(0)).get_slice(":",0)
	var written := [sk.find_bone("root"),sk.find_bone("hips"),sk.find_bone("chest"),sk.find_bone("neck"),sk.find_bone("head")]
	for chain: PackedInt32Array in limbs:
		for i in chain:written.append(i)
	for i in range(clip.get_track_count()-1,-1,-1):
		var p:=clip.track_get_path(i)
		if p.get_subname_count()==1 and sk.find_bone(p.get_subname(0)) in written:
			clip.remove_track(i)
	var position_tracks: Dictionary={}
	var rotation_tracks: Dictionary={}
	for bone: int in written:
		var path:=NodePath(base_path+":"+String(sk.get_bone_name(bone)))
		var rp := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rp,path)
		var pp := clip.add_track(Animation.TYPE_POSITION_3D)
		clip.track_set_path(pp,path)
		rotation_tracks[bone]=rp
		position_tracks[bone]=pp
	for i in SAMPLES+1:
		var t:=float(i)/SAMPLES
		sk.reset_bone_poses()
		var hip:=sk.find_bone("hips")
		var chest:=sk.find_bone("chest")
		var neck:=sk.find_bone("neck")
		var head:=sk.find_bone("head")
		var home:=sk.get_bone_rest(hip).origin
		sk.set_bone_pose_position(hip,home+Vector3(.010*sin(TAU*t),(-.034 if fast else -.026)+.010*sin(TAU*2.0*t),0.))
		rotate_scene(sk,hip,Vector3.BACK,.047*sin(TAU*(t-.04)))
		rotate_scene(sk,chest,Vector3.BACK,-.029*sin(TAU*(t-.18)))
		rotate_scene(sk,chest,Vector3.RIGHT,.028*sin(TAU*2.0*(t-.12)))
		rotate_scene(sk,neck,Vector3.RIGHT,-.037*sin(TAU*2.0*(t-.23)))
		rotate_scene(sk,head,Vector3.RIGHT,.021*sin(TAU*2.0*(t-.32)))
		for leg in limbs.size():
			var side:=float(leg%2)*.5
			var onset:float = side+(.25 if leg<2 else 0.0)
			if fast:
				onset = side+(.5 if leg>=2 else .0) # diagonal pairs at the faster, cartoon trot
			pose_leg(sk,limbs[leg],fposmod(t-onset,1.0),leg<2,fast)
		for bone: int in written:
			clip.rotation_track_insert_key(rotation_tracks[bone],t*clip.length,sk.get_bone_pose_rotation(bone))
			clip.position_track_insert_key(position_tracks[bone],t*clip.length,sk.get_bone_pose_position(bone))
	return clip

func pose_leg(sk: Skeleton3D, chain: PackedInt32Array, phase: float, fore: bool, fast: bool) -> void:
	var step := JUMP.TROT if fast else JUMP.WALK
	var duty := step.y
	var reach := step.x
	var swing := clampf((phase-duty)/(1.-duty),0.,1.)
	var u := swing*swing*swing*(10.+swing*(-15.+6.*swing))
	var tangent := -2.*reach*(1.-duty)/duty
	# Fade the take-off tangents before they overextend the leg.
	var tangent_falloff := 1.0 - smoothstep(.0, .19, minf(swing, 1. - swing))
	var sweep := reach-2.*reach*phase/duty if phase<duty else -reach+2.*reach*u+tangent*(swing-u)*tangent_falloff
	var air := pow(sin(PI*swing),2.)
	var d := sk.get_bone_global_rest(chain[3])
	var rotation := Basis(Vector3.RIGHT,(.25 if fore else -.19)*air*cos(PI*swing))
	var desired := d.origin+Vector3(0.,(.111 if fast else .076)*air,sweep)
	var distal_rest := sk.get_bone_global_rest(chain[2])
	var distal_home := desired+rotation*(distal_rest.origin-d.origin)
	var parent := pose(sk,sk.get_bone_parent(chain[0])).basis
	sk.set_bone_pose_position(chain[0],sk.get_bone_rest(chain[0]).origin+parent.inverse()*Vector3(
		0.,-.019+.038*air,.28*sweep))
	var start:=pose(sk,chain[0]).origin
	var upper:=sk.get_bone_rest(chain[1]).origin.length()
	var lower:=sk.get_bone_rest(chain[2]).origin.length()
	var line: Vector3=(distal_home-start).normalized()
	var length:=clampf(start.distance_to(distal_home),absf(upper-lower)+.005,upper+lower-.001)
	var pole:=Vector3.BACK if fore else Vector3.FORWARD
	pole=(pole-line*pole.dot(line)).normalized()
	var along:=(upper*upper-lower*lower+length*length)/(2.*length)
	var knee:=start+line*along+pole*sqrt(maxf(.0,upper*upper-along*along))
	aim(sk,chain[0],chain[1],knee-start)
	aim(sk,chain[1],chain[2],start+line*length-knee)
	var basis:=pose(sk,chain[1]).basis.orthonormalized()
	sk.set_bone_pose_rotation(chain[2],(basis.inverse()*rotation*distal_rest.basis).orthonormalized().get_rotation_quaternion())
	basis=pose(sk,chain[2]).basis.orthonormalized()
	sk.set_bone_pose_rotation(chain[3],(basis.inverse()*rotation*d.basis).orthonormalized().get_rotation_quaternion())

func pose(sk: Skeleton3D, bone: int) -> Transform3D:
	var current:=Transform3D.IDENTITY
	while bone>=0:
		current=Transform3D(Basis(sk.get_bone_pose_rotation(bone)).scaled_local(sk.get_bone_pose_scale(bone)),sk.get_bone_pose_position(bone))*current
		bone=sk.get_bone_parent(bone)
	return current

func rotate_scene(sk: Skeleton3D, bone: int, direction: Vector3, radians: float) -> void:
	var basis:=pose(sk,bone).basis.orthonormalized()
	sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*Quaternion(basis.inverse()*direction,radians)).normalized())

func aim(sk: Skeleton3D, from: int, toward: int, dir: Vector3) -> void:
	var current:=pose(sk,from)
	var local:=current.basis.orthonormalized().inverse()
	var source:=local*(pose(sk,toward).origin-current.origin)
	sk.set_bone_pose_rotation(from,(sk.get_bone_pose_rotation(from)*Quaternion(source.normalized(),(local*dir).normalized())).normalized())
