extends CharacterBody3D
## Short, authentic root-motion locomotion integration review ONLY.
## Not a production creature actor, attack, AI, capture or new animation.
## The imported source clip travels 0.12m over 2.04s; do not misrepresent
## this slow contact study as a combat run. No game/quest APIs.
const BASE="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/locomotion/"
const SOURCE=BASE+"niu_hu_crushing_chasm_locomotion.gltf"
const CONTACT=BASE+"niu_contact_fixture.json"
const WALK="Niu Hu — Contact Walk Preview"
# Conservative prior measured full sampled source influence envelope,
# not a new hurtbox or a weapon. Reference NIU_HU_RIFT_REHEARSAL.md.
const RESERVE_RADIUS=1.912606
const RESERVE_HEIGHT=2.009409
const FOOT_TOLERANCE=.035
var model:Node3D
var skeleton:Skeleton3D
var animation:AnimationPlayer
var ground:StaticBody3D
var body_shape:CylinderShape3D
var root_bone:int=-1
var root_track:int=-1
var clip:Animation
var authored_start:Vector3
var authored_stride:float=0.
var cycle_duration:float=0.
var cycle_at:float=0.
var cycles:int=0
var contact_data:Dictionary={}
var _ready:bool=false

func prepare(native_ground:StaticBody3D)->bool:
	if not OS.is_debug_build() or not is_inside_tree() or not is_instance_valid(native_ground) or model!=null:return false
	ground=native_ground
	var pack=load(SOURCE) as PackedScene
	if pack==null:return false
	model=pack.instantiate() as Node3D;add_child(model)
	var skeletons=model.find_children("*","Skeleton3D",true,false)
	var players=model.find_children("*","AnimationPlayer",true,false)
	if skeletons.size()!=1 or players.size()!=1:return false
	skeleton=skeletons[0] as Skeleton3D;animation=players[0] as AnimationPlayer
	root_bone=skeleton.find_bone("root")
	if root_bone<0 or skeleton.get_bone_parent(root_bone)!=-1 or not animation.has_animation(WALK):return false
	clip=animation.get_animation(WALK);cycle_duration=clip.length
	for i:int in clip.get_track_count():
		if clip.track_get_type(i)==Animation.TYPE_POSITION_3D and str(clip.track_get_path(i)).ends_with(":root"):
			if root_track!=-1:return false
			root_track=i
	if root_track<0 or cycle_duration<=0.:return false
	authored_start=clip.position_track_interpolate(root_track,0.)
	var finish:Vector3=clip.position_track_interpolate(root_track,cycle_duration)
	var delta:Vector3=finish-authored_start
	if not delta.is_finite() or absf(delta.x)>.001 or absf(delta.y)>.001 or delta.z<=0.:return false
	authored_stride=delta.z
	contact_data=JSON.parse_string(FileAccess.get_file_as_string(CONTACT))
	if contact_data.is_empty() or absf(authored_stride-float(contact_data.stride))>.0001:return false
	body_shape=CylinderShape3D.new();body_shape.radius=RESERVE_RADIUS;body_shape.height=RESERVE_HEIGHT
	var col=CollisionShape3D.new();col.shape=body_shape;col.position.y=RESERVE_HEIGHT*.5;add_child(col)
	collision_layer=1;collision_mask=1|(1<<22);safe_margin=.001
	# Source's true planted floor is in its contact fixture. Body is placed
	# above its conservative clearance floor, model receives exact native
	# floor offset so it does not float above that contact plane.
	model.position.y=-float(contact_data.ground_y)
	_pose(0.)
	return true

func _pose(at:float)->void:
	animation.play(WALK);animation.seek(at,true);animation.pause()
	var raw:Vector3=skeleton.get_bone_pose_position(root_bone)
	# Extract only authored forward translation. Physical body supplies
	# that forward motion; lateral weight transfer and Y bob stay native.
	raw.z=authored_start.z
	skeleton.set_bone_pose_position(root_bone,raw)
	skeleton.force_update_all_bone_transforms()

## Native contact surface verified at the centre and actual original
## four paw regions. Conservative cylinder checked separately. Current
## native authoring is level-ground only; no fake steep-slope IK.
func _floor_here(at:Vector3)->Dictionary:
	var space=get_world_3d().direct_space_state
	var centre=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.8,at-Vector3.UP*.8,1,[get_rid()]))
	if centre.is_empty() or centre.collider!=ground or centre.normal.y<.98:return {}
	var highest:float=centre.position.y;var lowest:float=highest
	for foot:Array in contact_data.ready_targets:
		var offset:Vector3=global_basis*Vector3(float(foot[0]),0.,float(foot[2]))
		var approach:Vector3=centre.position+offset.slide(Vector3.UP)
		var ray=space.intersect_ray(PhysicsRayQueryParameters3D.create(approach+Vector3.UP*.4,approach-Vector3.UP*.4,1,[get_rid()]))
		if ray.is_empty() or ray.collider!=ground or ray.normal.y<.98:return {}
		highest=maxf(highest,ray.position.y);lowest=minf(lowest,ray.position.y)
	if highest-lowest>FOOT_TOLERANCE:return {}
	# Check the complete 1.91m conservative source envelope rather than
	# trusting the paw region alone. Do not use only a centre ray.
	var clearance:float=highest
	for i:int in 8:
		var angle:float=float(i)*TAU/8.
		var p:Vector3=centre.position+Vector3(cos(angle),0.,sin(angle))*RESERVE_RADIUS
		var f=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.5,p-Vector3.UP*.5,1,[get_rid()]))
		if f.is_empty() or f.collider!=ground or f.normal.y<.96:return {}
		clearance=maxf(clearance,f.position.y)
	# Keep numerical clearance to avoid cylinder corner penetration. Mesh
	# offset below corrects body-vs-paw elevation separately.
	var body_y:float=clearance+.018
	var query=PhysicsShapeQueryParameters3D.new();query.shape=body_shape;query.collision_mask=collision_mask;query.exclude=[get_rid()]
	query.transform=Transform3D(global_basis,Vector3(centre.position.x,body_y+RESERVE_HEIGHT*.5,centre.position.z))
	if not space.intersect_shape(query,1).is_empty():return {}
	return {"feet":centre.position,"body":Vector3(centre.position.x,body_y,centre.position.z)}

func mount_here()->bool:
	if model==null or ground==null:return false
	var fit=_floor_here(global_position)
	if fit.is_empty():return false
	global_position=fit.body
	model.position.y=-float(contact_data.ground_y)+(fit.feet.y-fit.body.y)
	_ready=true;return true

## Called one physics tick at a time by the isolated native test. If real
## support is missing or the actual full-volume move is blocked, neither
## body nor animation advances. A held contact poses rather than sliding.
func advance_review(dt:float)->bool:
	if not _ready or not is_finite(dt) or dt<=0. or dt>.1:return false
	var time:float=cycle_at
	var next:float=minf(time+dt,cycle_duration)
	var z0:float=clip.position_track_interpolate(root_track,time).z
	var z1:float=clip.position_track_interpolate(root_track,next).z
	var motion:Vector3=global_basis*Vector3(0.,0.,z1-z0)
	var fit=_floor_here(global_position+motion)
	if fit.is_empty():return false
	motion=fit.body-global_position
	if test_move(global_transform,motion,null,.001):return false
	# Preflight exact positive-fit movement, then physics-server sweep.
	# A race still refuses to advance the source time, even though physics
	# may report a tiny safe travel before an intervening obstacle.
	if move_and_collide(motion,false,.001)!=null:return false
	model.position.y=-float(contact_data.ground_y)+(fit.feet.y-global_position.y)
	cycle_at=next;_pose(cycle_at)
	if cycle_at>=cycle_duration-.000001:
		cycles+=1;cycle_at=0.;_pose(0.)
	return true
