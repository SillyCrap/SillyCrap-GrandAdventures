extends Node3D
## Shared campaign entrance: actual native door collisions and validated
## Pet action epochs; one private, unobstructed actor-aware film lease.
const LEAF:=preload("res://scripts/story/mansion_door_leaf.gd")
const WORK:=preload("res://scripts/story/mansion_workbench.gd")
const GUIDE:=preload("res://scripts/rider_waite_guide_plan.gd")
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const STEP:=[0.,8.,16.,100.]
const SHOT_ONE:=2.35
const LENGTH:=6.25
var manor:Node3D
var leaves:Array[Node3D]=[]
var work:Node3D
var shown_hits:=0
var visual_seen:=false
var remote_ready:=false
var remote_hits:=0
var remote_seen:=false
var _scene_token:=0
var _serial:=0
var _host_owner:Node
var _host_seat:int=0
var _elapsed:=0.
var _poses:Array=[]
var _old_frozen:=false
var _start:=Vector3.ZERO
var _camera:Camera3D
var _original:Camera3D
var _view_seat
var _view_hero:Node
var _bars:Array[ColorRect]=[]
var _guide_leases:Dictionary={}
var _old_cam_block:=false
var _old_pet_block:=false
var _guest_row:Array=[]
var _guest_token:=0
var _guest_elapsed:=0.
var _retry:=0.
var _prior_steps:Dictionary={}
var _pending_entry:Dictionary={}
func build(parent:Node3D)->Node3D:
	manor=parent;name="MansionEntry"
	add_to_group("mansion_entry_controller")
	var wood:Material=manor._mat(manor.WOOD)
	var iron:=StandardMaterial3D.new();iron.albedo_color=Color("#282827");iron.metallic=.62;iron.roughness=.64
	var brass:=StandardMaterial3D.new();brass.albedo_color=Color("#9b783c");brass.metallic=.65;brass.roughness=.48
	for row in [[0.,18.14,8.4,5.8,true],[-12.,18.14,6.,5.8,false],[10.8,18.14,5.6,5.8,false]]:
		for side:float in [-1.,1.]:
			var half:float=float(row[2])*.5
			var at:=Vector3(float(row[0])-side*half,0,float(row[1]))
			var leaf=LEAF.new().build(self,at,side,half,float(row[3]),bool(row[4]),wood,iron,brass)
			leaf.name=("GrandGate" if row[4] else ("WestGate" if row[0]<0. else "EastGate"))+("Left" if side>0. else "Right")
			add_child(leaf);leaves.append(leaf)
	work=WORK.new().build(manor);add_child(work)
	return self
func _main()->Node:
	var p:Node=manor
	while is_instance_valid(p):
		if p.has_method("player") and p.has_method("is_playing"):return p
		p=p.get_parent()
	return null
func _game()->Node:return get_node_or_null("/root/Game")
func _authority(main:Node)->bool:
	return is_instance_valid(main) and main.is_playing() and not main.guest and (main.net==null or main.net.mode in [0,1])
func _seat_owner(main:Node,p:Node)->int:
	if not _authority(main) or not is_instance_valid(p) or not p.is_inside_tree() or not p.get_script() or p.get_script().resource_path!="res://scripts/pet.gd":return 0
	if not p.controlled or p.puppet or p.frozen or p.menu_input_blocked or p.fainted or p.death_active or not p.can_return_to_checkpoint() or p.has_meta("dev_encounter_practice") or p._on_ride_surface(p):return 0
	var g:=_game()
	if not is_instance_valid(g):return 0
	var slot:int=g.wallet_owner(p)
	if slot<1:return 0
	var seat=main.player(slot)
	if seat==null or seat.pet!=p or seat.leaving or main.menu_for(slot)!=null:return 0
	if seat.remote and (not is_instance_valid(main.net) or not main.net.quest_remote_owner(slot,p) or not main.net.snow_remote_ready(slot)):return 0
	return slot
func _action_live(p:Node,epoch:int)->bool:
	if epoch<=0 or int(p.snow_ram_epoch)!=epoch:return false
	match str(p.snow_ram_kind):
		"charge":return p.charging>0.
		"butt":return p.butt>0.
		"scoot":return p.scooting
		"glide":return p.glide>0.
		"roster":return p.moves.sweep_live and not p.moves.evading
		"bottle":return p._casey_arc>=0.
		"slug_check":return p.who=="super_slug" and p.power_t<p._snow_slug_ram_until
	return false
func _at_front(p:Node3D)->bool:
	var at:=manor.to_local(p.global_position)
	return absf(at.x)<=5.3 and at.z>=16.4 and at.z<=21.6 and at.y>=-.7 and at.y<=2.6
func can_body_check(p:Node3D)->bool:
	var m:=_main();var g:=_game()
	return is_instance_valid(g) and _seat_owner(m,p)>0 and not g.mansion_entry.broken() and _at_front(p)
func _clear_real_contact(leaf:Node3D,p:Node3D)->bool:
	var at:=leaf.to_local(p.global_position+Vector3.UP*.65)
	if absf(at.x)>leaf.width*.5+1.35 or absf(at.z)>2.45 or at.y<-.2 or at.y>leaf.height+.2:return false
	var target:=leaf.to_global(Vector3(clampf(at.x,-leaf.width*.5+.035,leaf.width*.5-.035),clampf(at.y,.085,leaf.height-.085),0))
	var origin:=p.global_position+Vector3.UP*.65
	var ray:=PhysicsRayQueryParameters3D.create(origin,target,1,[p.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider==leaf
func accept_ram(leaf:Node3D,p:Node3D,dir:Vector3,force:float,epoch:int)->bool:
	var m:=_main();var g:=_game()
	if not is_instance_valid(g) or not leaves.has(leaf) or not leaf.central or g.mansion_entry.broken() or GATE.cinematic(m):return false
	if _seat_owner(m,p)<=0 or not _action_live(p,epoch) or not _at_front(p) or not dir.is_finite() or not is_finite(force) or force<.9:return false
	if (manor.global_basis.inverse()*dir).normalized().z>-.20 or not _clear_real_contact(leaf,p):return false
	if not g.mansion_entry.strike(p.get_instance_id(),epoch):return false
	_apply_visual(g.mansion_entry.hits,g.mansion_entry.intro_seen,false,true)
	return true
func _sound(hits:int)->void:
	var s:=get_node_or_null("/root/Sfx")
	if not is_instance_valid(s):return
	var at:=manor.to_global(Vector3(0,1.8,18.15))
	s.play("mansion_door_creak",at,-12.,.92+float(hits)*.08)
	if hits==3:s.play("thud",at,-4.,.76,.7)
	else:s.play("thud",at,-15.,1.05,.15)
func _apply_visual(hits:int,seen:bool,snap:bool,play_sound:=false)->void:
	var old:=shown_hits;shown_hits=clampi(hits,0,3);visual_seen=seen
	if snap:
		for leaf in leaves:leaf.set_leaf_angle(deg_to_rad(STEP[shown_hits] if leaf.central else STEP[3] if shown_hits==3 else 0.))
	elif play_sound and shown_hits>old:_sound(shown_hits)
func sync_saved_state()->void:
	var g:=_game()
	if is_instance_valid(g):_apply_visual(g.mansion_entry.hits,g.mansion_entry.intro_seen,true)
	_prior_steps.clear();_pending_entry.clear()
func _tick_leaves(dt:float)->void:
	for leaf in leaves:
		var goal:=deg_to_rad(STEP[shown_hits] if leaf.central else STEP[3] if shown_hits==3 else 0.)
		if absf(goal-leaf.angle)<.0004:continue
		# First two short, heavy creaks. The last shove swings rapidly
		# inward and seats on the jamb. Actual collision follows the leaf.
		var speed:=2.9 if shown_hits==3 else .27
		leaf.set_leaf_angle(move_toward(leaf.angle,goal,dt*speed))
func _clear_camera_eye(eye:Vector3,targets:Array,exclude:Array[RID])->bool:
	var space:=get_world_3d().direct_space_state
	var sh:=SphereShape3D.new();sh.radius=.30
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.transform=Transform3D(Basis.IDENTITY,eye);q.collision_mask=1;q.exclude=exclude
	if not space.intersect_shape(q,1).is_empty():return false
	for target in targets:
		var r:=PhysicsRayQueryParameters3D.create(eye,target,1,exclude)
		if not space.intersect_ray(r).is_empty():return false
	return true
func _camera_pose(eye:Vector3,target:Vector3)->Transform3D:
	return Transform3D(Basis.looking_at(target-eye,Vector3.UP),eye)
func _camera_pair(a:Vector3,b:Vector3,targets:Array,look:Vector3,exclude:Array[RID])->Array:
	for i in 5:
		if not _clear_camera_eye(a.lerp(b,float(i)/4.),targets,exclude):return []
	return [_camera_pose(a,look),_camera_pose(b,look)]
func _guide_pair(m:Node,acquire:=false)->Array:
	if not is_instance_valid(m) or not is_instance_valid(m.folk):return []
	var out:Array=[]
	for spec:Dictionary in GUIDE.SPECS:
		var g=m.folk.by_name.get(spec.name)
		if not is_instance_valid(g) or g.get_script()==null or g.get_script().resource_path!="res://scripts/rider_waite_guides_actor.gd" or g.get_meta("stable_character_id","")!=spec.id or g.has_meta("guide_visual_invalid"):return []
		var path:=GUIDE.exact_model_path(spec)
		if not is_instance_valid(g.model) and acquire and g.authentic_visual_available() and g.visual_path()==path:
			# Cinematic cast may acquire only the authentic existing bundle.
			# Do not call the generic fallback/stand-in path on missing art.
			var bundle:=ResourceLoader.load(path,"PackedScene") as PackedScene
			if is_instance_valid(bundle):g.mount_visual(bundle)
		if not is_instance_valid(g.model) or g.model.scene_file_path!=path or not is_instance_valid(g.anim) or not g.anim.has_animation("idle") or not g.anim.has_animation("fidget") or not g.model_root.is_visible_in_tree():return []
		out.append(g)
	return out
func _hold_guides(guides:Array)->void:
	for g in guides:
		if not is_instance_valid(g) or _guide_leases.has(g):continue
		# Existing cinematic visual-residency lease, no change to actor
		# identity, animation library, dialogue or physical placement.
		_guide_leases[g]={"had":g.extra.has("opening_story_target"),"old":g.extra.get("opening_story_target")}
		g.extra["opening_story_target"]=g.global_position
func _release_guides()->void:
	for g in _guide_leases:
		if not is_instance_valid(g):continue
		var row:Dictionary=_guide_leases[g]
		if row.had:g.extra["opening_story_target"]=row.old
		else:g.extra.erase("opening_story_target")
	_guide_leases.clear()
func _find_poses(p:Node3D,guide_pair:Array)->Array:
	var hero_at:=p.global_position+Vector3.UP*.75
	var local:=manor.to_local(p.global_position)
	var exclude:Array[RID]=[p.get_rid()]
	for g in guide_pair:exclude.append(g.get_rid())
	var first:Array=[]
	# Below the first storey slab, looking down at the real entrant.
	# The central entrance has solid masonry and actual ceiling above.
	for offset in [Vector3(2.7,5.9,-3.7),Vector3(-2.7,5.9,-3.7),Vector3(0.,6.1,-4.4),Vector3(2.,5.4,-3.),Vector3(-2.,5.4,-3.)]:
		var a:=manor.to_global(Vector3(local.x,0,local.z)+offset)
		var b:=a+Vector3(0,-.45,-.32)
		first=_camera_pair(a,b,[hero_at],hero_at,exclude)
		if not first.is_empty():break
	if first.is_empty():return []
	var t0:Vector3=guide_pair[0].global_position+Vector3.UP*.96
	var t1:Vector3=guide_pair[1].global_position+Vector3.UP*.96
	var look:Vector3=(t0+t1)*.5
	# The real open central atrium is x +/-6, z +/-7. Keep all camera
	# samples within it, never over the covered southern/northern wings.
	for a_local in [Vector3(0,10.7,4.1),Vector3(0,9.3,4.7),Vector3(1.1,10.1,5.1),Vector3(-1.1,10.1,5.1),Vector3(0,6.4,4.9)]:
		var a:=manor.to_global(a_local);var b:=a+Vector3(0,-.44,-.35)
		var second:=_camera_pair(a,b,[t0,t1],look,exclude)
		if not second.is_empty():return first+second
	return []
func _scene_actor_ok(m:Node)->bool:
	if not _authority(m) or not is_instance_valid(_host_owner) or not _host_owner.is_inside_tree() or _host_owner.fainted or _host_owner.death_active or _host_owner.get_meta("mansion_entry_cinematic",0)!=_scene_token or _host_owner.global_position.distance_to(_start)>1.25:return false
	var seat=m.player(_host_seat)
	if seat==null or seat.pet!=_host_owner or seat.leaving or m.menu_for(_host_seat)!=null:return false
	if seat.remote and (not is_instance_valid(m.net) or not m.net.quest_remote_owner(_host_seat,_host_owner)):return false
	if not seat.remote and (not is_instance_valid(_camera) or seat.vp.get_camera_3d()!=_camera):return false
	return _guide_pair(m).size()==2
func _begin_intro(m:Node,p:Node,slot:int)->bool:
	if _scene_token>0 or GATE.cinematic(m) or not p.is_on_floor() or _seat_owner(m,p)!=slot:return false
	var guides:=_guide_pair(m,true)
	if guides.size()!=2:return false
	var poses:=_find_poses(p,guides)
	if poses.size()!=4:return false
	var seat=m.player(slot)
	if not seat.remote and not _mount_camera(seat,p):return false
	_hold_guides(guides)
	_serial+=1;_scene_token=_serial;_host_owner=p;_host_seat=slot;_poses=poses;_elapsed=0.;_start=p.global_position
	_old_frozen=p.frozen;p.frozen=true;p.velocity=Vector3.ZERO;p.set_meta("mansion_entry_cinematic",_scene_token)
	if is_instance_valid(_camera):_draw_camera(_poses,0.)
	return true
func _mount_camera(seat,hero:Node)->bool:
	if not is_instance_valid(seat.vp) or not is_instance_valid(seat.cam) or not is_instance_valid(seat.cam.cam) or seat.vp.get_camera_3d()!=seat.cam.cam:return false
	_original=seat.cam.cam;_view_seat=seat;_view_hero=hero;_old_cam_block=seat.cam.menu_input_blocked
	seat.cam.menu_input_blocked=true
	_old_pet_block=hero.menu_input_blocked;hero.menu_input_blocked=true;hero.set_meta("mansion_entry_view",true)
	_camera=Camera3D.new();_camera.name="MansionEntranceOverhead";_camera.near=_original.near;_camera.far=_original.far;_camera.cull_mask=_original.cull_mask
	seat.vp.add_child(_camera);_camera.fov=58.;_camera.make_current()
	if is_instance_valid(seat.view):
		for top in [true,false]:
			var b:=ColorRect.new();b.name="MansionFilmBar";b.color=Color.BLACK;b.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.z_index=95
			seat.view.add_child(b)
			b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
			var h:float=seat.view.size.y*.085
			b.offset_top=0. if top else -h;b.offset_bottom=h if top else 0.
			b.modulate.a=0.;_bars.append(b)
			b.create_tween().tween_property(b,"modulate:a",1.,.25)
	return true
func _draw_camera(poses:Array,time:float)->void:
	if not is_instance_valid(_camera) or poses.size()!=4:return
	var pair:=0 if time<SHOT_ONE else 2
	var t:=clampf(time/SHOT_ONE,0.,1.) if pair==0 else clampf((time-SHOT_ONE)/(LENGTH-SHOT_ONE),0.,1.)
	t=t*t*(3.-2.*t)
	_camera.global_transform=poses[pair].interpolate_with(poses[pair+1],t)
	_camera.fov=58. if pair==0 else 66.
func _release_camera()->void:
	_release_guides()
	for bar in _bars:
		if is_instance_valid(bar):bar.queue_free()
	_bars.clear()
	if is_instance_valid(_view_hero) and _view_hero.has_meta("mansion_entry_view"):
		_view_hero.remove_meta("mansion_entry_view");_view_hero.menu_input_blocked=_old_pet_block
	if is_instance_valid(_view_seat) and is_instance_valid(_view_seat.cam) and _view_seat.pet==_view_hero:
		if is_instance_valid(_original) and is_instance_valid(_camera) and _view_seat.vp.get_camera_3d()==_camera:_original.make_current()
		_view_seat.cam.menu_input_blocked=_old_cam_block
	if is_instance_valid(_camera):_camera.queue_free()
	_camera=null;_original=null;_view_seat=null;_view_hero=null
func _finish_intro(success:bool)->void:
	var g:=_game()
	if success and is_instance_valid(g):g.mansion_entry.finish_intro();visual_seen=g.mansion_entry.intro_seen
	if is_instance_valid(_host_owner) and _host_owner.get_meta("mansion_entry_cinematic",0)==_scene_token:
		_host_owner.remove_meta("mansion_entry_cinematic")
		if not _host_owner.fainted and not _host_owner.death_active:_host_owner.frozen=_old_frozen
	_release_camera()
	_scene_token=0;_host_owner=null;_host_seat=0;_poses.clear();_elapsed=0.;_retry=1.1
func _is_entry_at(at:Vector3)->bool:
	return at.y>=-.55 and at.y<=2.1 and at.z>=11.5 and at.z<=17.7 and (absf(at.x)<4.6 or absf(at.x+12.)<2.8 or absf(at.x-10.8)<2.65)
func _tick_entry(m:Node,dt:float)->void:
	_retry=maxf(0.,_retry-dt)
	for seat in m.players:
		if not is_instance_valid(seat.pet):continue
		var p=seat.pet;var slot:=_seat_owner(m,p)
		if slot==0:continue
		var at:=manor.to_local(p.global_position)
		var before:Vector3=_prior_steps.get(slot,Vector3.INF)
		_prior_steps[slot]=at
		if before.is_finite() and before.z>=17.7 and _is_entry_at(at) and before.distance_to(at)<3.0:_pending_entry[slot]=p.get_instance_id()
		if not _is_entry_at(at):_pending_entry.erase(slot)
		# A restored new-format breached save may physically spawn on
		# the real inside kettle corridor; no teleport or mandatory replay.
		if not before.is_finite() and _is_entry_at(at):_pending_entry[slot]=p.get_instance_id()
		if _retry<=0. and shown_hits==3 and leaves[0].angle>deg_to_rad(75.) and _pending_entry.get(slot,0)==p.get_instance_id():
			if _begin_intro(m,p,slot):_pending_entry.clear();return
			_retry=.65
func guide_look(guide:Node3D)->Vector3:
	if visual_seen:return Vector3.INF
	var stable:String=guide.get_meta("stable_character_id","")
	if not work.bench_points.has(stable):return Vector3.INF
	if _scene_token>0 and _elapsed>=SHOT_ONE and is_instance_valid(_host_owner):return _host_owner.global_position
	# If presentation is temporarily unavailable, never block the guide's
	# existing information/conversion interactions to a physically nearby visitor.
	if _scene_token==0 and shown_hits==3 and guide._nearest_pet(GUIDE.TALK_RANGE)!=null:return Vector3.INF
	return work.to_global(work.bench_points[stable])
func guide_working()->bool:return not visual_seen and (_scene_token==0 or _elapsed<SHOT_ONE)
func network_row(slot:int)->Array:
	var g:=_game()
	if not is_instance_valid(g):return []
	var scene:Array=[_scene_token,_poses.duplicate()] if _scene_token>0 and slot==_host_seat else []
	return [g.mansion_entry.hits,g.mansion_entry.intro_seen,scene]
func apply_remote(row:Array)->bool:
	var m:=_main()
	if not is_instance_valid(m) or not m.guest or row.size()!=3 or not row[0] is int or row[0]<0 or row[0]>3 or not row[1] is bool or (row[1] and row[0]!=3) or not row[2] is Array:return false
	var scene:Array=row[2]
	if not scene.is_empty():
		if row[0]!=3 or row[1] or scene.size()!=2 or not scene[0] is int or scene[0]<=0 or not scene[1] is Array or scene[1].size()!=4:return false
		for pose in scene[1]:
			if not pose is Transform3D or not pose.is_finite() or (manor.to_local(pose.origin)).length()>40.:return false
	_apply_visual(row[0],row[1],not remote_ready,remote_ready)
	remote_ready=true;remote_hits=row[0];remote_seen=row[1]
	if scene.is_empty():
		_guest_row.clear();_guest_token=0;_release_camera()
	elif _guest_token!=scene[0]:
		_release_camera();_guest_row=scene.duplicate(true);_guest_token=scene[0];_guest_elapsed=0.
	return true
func clear_remote()->void:
	_guest_row.clear();_guest_token=0;remote_ready=false;_release_camera();_apply_visual(0,false,true)
func _tick_guest(m:Node,dt:float)->void:
	if _guest_row.is_empty():return
	var seat=m.player(1)
	if not is_instance_valid(seat) or not is_instance_valid(seat.pet) or m.menu_for(1)!=null:return
	if not is_instance_valid(_camera):
		var guides:=_guide_pair(m,true)
		if guides.size()!=2 or GATE.cinematic(m) or not _mount_camera(seat,seat.pet):return
		_hold_guides(guides)
	_guest_elapsed=minf(LENGTH,_guest_elapsed+dt);_draw_camera(_guest_row[1],_guest_elapsed)
func _physics_process(dt:float)->void:
	var m:=_main();var g:=_game()
	if not is_instance_valid(m) or not is_instance_valid(g):return
	if m.guest:
		_tick_leaves(dt);_tick_guest(m,dt);return
	if not _authority(m):return
	if g.mansion_entry.hits!=shown_hits:_apply_visual(g.mansion_entry.hits,g.mansion_entry.intro_seen,true)
	visual_seen=g.mansion_entry.intro_seen
	_tick_leaves(dt)
	if _scene_token>0:
		if not _scene_actor_ok(m):_finish_intro(false);return
		_elapsed+=dt;_draw_camera(_poses,_elapsed)
		if _elapsed>=LENGTH:_finish_intro(true)
	elif shown_hits==3 and not visual_seen:_tick_entry(m,dt)
	# Instruments animate only near the actual estate.
	for seat in m.players:
		if is_instance_valid(seat.pet) and seat.pet.global_position.distance_to(manor.global_position)<40.:
			work.animate_work(dt);break
func _exit_tree()->void:
	if _scene_token>0:_finish_intro(false)
	else:_release_camera()
