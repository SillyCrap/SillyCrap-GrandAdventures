extends Node3D
## Physical environmental liquid sources. The normal Godot listener and output
## device handle panning/speakers; these are not virtual surround or music beds.
## Only quiet supplemental water and honey sources are owned here.
const WATERFALL := preload("res://scripts/ambient/waterfall_soundscape.gd")
const DIR := "res://assets/sfx/ambient/"
const MAX_VOICES := 3
const POLL := .5
const REFRESH := 8.0
const CELL_SIZE := 12.0
const FLOOR_DB := -60.0
const REACH := 34.0
const UNIT := 5.5
const GATE := preload("res://scripts/story/voice_scene_gate.gd")
var main: Node
var anchors: Dictionary = {}
var leases: Dictionary = {}
var streams: Dictionary = {}
var until := 0.0
var refresh := 0.0
var _rng := RandomNumberGenerator.new()

func setup(host:Node)->Node3D:
	main = host
	name = "LiquidSoundscape"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	return self

## One real output listener per device. Match Main's local camera selection
## rather than waking every remote player's sources (LAN is not an audio mix).
func listener()->Node3D:
	if not is_instance_valid(main) or not main.is_playing() or GATE.cinematic(main): return null
	for pl in main.players:
		if pl.remote or pl.leaving: continue
		if main.menu_for(pl.slot)!=null: return null
		if not is_instance_valid(pl.pet) or pl.pet.bubble_visit or pl.pet.roster_dormant or not pl.pet.visible: return null
		# The native dungeon visit lease and real mirror actor metadata also
		# isolate alternate scenes when their camera happens to be near a
		# surface coordinate. A private realm must not wake overworld ponds.
		if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot): return null
		for key in ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice"]:
			if pl.pet.has_meta(key): return null
		if not is_instance_valid(pl.cam) or not is_instance_valid(pl.cam.cam): return null
		if not pl.vp.audio_listener_enable_3d: return null
		return pl.cam.cam
	return null

## A sampled vertex, not a guessed AABB centre. Sparse fixed world anchors are
## kept by spatial cell; the nearest source for any one surface is selected.
## Don't emit from ice, buried transparent shore rims, or waterfall curtains
## whose genuine plunge has its own roar or authored WaterFx sound.
static func sample(surface: MeshInstance3D, kind: String)->Array[Vector3]:
	var out: Array[Vector3] = []
	if not is_instance_valid(surface) or not surface.mesh: return out
	var mat:=surface.get_active_material(0) as ShaderMaterial
	if mat and mat.shader and "uniform float cold" in mat.shader.code:
		var cold:Variant=mat.get_shader_parameter("cold")
		if cold!=null and float(cold)>=.75: return out
	var cells: Dictionary={}
	for i in surface.mesh.get_surface_count():
		var arrays: Array=surface.mesh.surface_get_arrays(i)
		if arrays[Mesh.ARRAY_VERTEX]==null: continue
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
		var skip:=maxi(1,ceili(verts.size()/1800.0))
		for k in range(0,verts.size(),skip):
			if k<normals.size() and normals[k].y<.65: continue
			if k<colors.size() and colors[k].a<(.20 if kind=="honey" else .28): continue
			var p:=surface.global_transform*verts[k]
			if not p.is_finite(): continue
			var key:=Vector3i(floori(p.x/CELL_SIZE),floori(p.y/CELL_SIZE),floori(p.z/CELL_SIZE))
			if cells.has(key): continue
			cells[key]=true
			out.append(p+Vector3.UP*.35)
	return out

func _discover()->void:
	var level:Node=main.level
	if not is_instance_valid(level): return
	var meshes: Dictionary = {}
	for node in get_tree().get_nodes_in_group("land_water"):
		if node is MeshInstance3D and level.is_ancestor_of(node):
			meshes[node] = "mountain" if String(node.name).begins_with("River") else "soft"
	# Native source mesh names from WorldWaterContact.install. The waterfall
	# itself and plunge pool already have WaterFx's authored roar.
	for label in ["HighMountainLake","FlowingRace"]:
		var mesh = level.find_child(label,true,false)
		if mesh is MeshInstance3D:
			meshes[mesh] = "soft" if label=="HighMountainLake" else "mountain"
	# Honey Bog's real warm basin has separate Liquid.sea ownership.
	var bog=level.find_child("HoneyBog",true,false)
	if is_instance_valid(bog):
		var honey=bog.find_child("Honey",true,false)
		if honey is MeshInstance3D: meshes[honey]="honey"
	var next:Dictionary={}
	for mesh in meshes:
		var id:int=mesh.get_instance_id()
		if anchors.has(id) and anchors[id].origin==mesh.global_transform:
			next[id]=anchors[id]
		else:
			var pts:=sample(mesh,meshes[mesh])
			if not pts.is_empty(): next[id]={"node":weakref(mesh),"kind":meshes[mesh],"points":pts,"origin":mesh.global_transform}
	anchors=next

## Stable anchor choice, capped at three. One spatial source per liquid
## surface, no doubling just because another split-screen seat approaches it.
func wanted(ear:Vector3)->Dictionary:
	var rows: Array=[]
	var plunges:=WATERFALL.plunge_points(get_tree(),ear,get_world_3d())
	for id in anchors:
		var item: Dictionary=anchors[id]
		var mesh:Node3D=item.node.get_ref()
		if not is_instance_valid(mesh) or not mesh.is_visible_in_tree(): continue
		var closest:=Vector3.INF
		var d:=REACH*REACH
		for pos:Vector3 in item.points:
			if item.kind!="honey" and WATERFALL.at_plunge(plunges,pos):continue
			var dd:=pos.distance_squared_to(ear)
			if dd<d:
				d=dd; closest=pos
		if not closest.is_finite(): continue
		# Stay at an existing fixed anchor until moving it really helps. Never
		# drag a playing source with the camera or induce artificial Doppler.
		if leases.has(id):
			var previous:Vector3=leases[id].at
			if previous.distance_to(ear)<sqrt(d)+6.0 and previous.distance_to(ear)<REACH and (item.kind=="honey" or not WATERFALL.at_plunge(plunges,previous)):
				closest=previous
		rows.append({"id":id,"at":closest,"kind":item.kind,"dist":d})
	rows.sort_custom(func(a,b):return a.dist<b.dist)
	var result:Dictionary={}
	for i in mini(MAX_VOICES,rows.size()):
		result[rows[i].id]=rows[i]
	return result

func _clip(kind:String)->AudioStream:
	if streams.has(kind):return streams[kind]
	var names:Dictionary={"soft":"water_soft_stream","mountain":"water_mountain_stream","honey":"honey_pond_bed"}
	var path:=DIR+String(names[kind])+".ogg"
	if not ResourceLoader.exists(path):return null
	var audio:=load(path) as AudioStreamOggVorbis
	if audio==null:return null
	audio=audio.duplicate()
	audio.loop=true
	streams[kind]=audio
	return audio

func _bed_db(kind:String)->float:
	return -15.0 if kind=="mountain" else -11.0

func _open(id:int,row:Dictionary)->void:
	var audio:=_clip(row.kind)
	if audio==null:return
	var player:=AudioStreamPlayer3D.new()
	player.name="LiquidVoice"
	player.bus=&"Ambience" if AudioServer.get_bus_index(&"Ambience")>=0 else &"Master"
	player.unit_size=UNIT
	player.max_distance=REACH
	player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	player.attenuation_filter_cutoff_hz=16000.0
	player.volume_db=FLOOR_DB
	player.stream=audio
	add_child(player)
	player.global_position=row.at
	player.play(_rng.randf_range(0.0,maxf(0.0,audio.get_length()-1.0)))
	leases[id]={"player":player,"at":row.at,"kind":row.kind,"target":_bed_db(row.kind),"cutoff":16000.0,"next_pop":_rng.randf_range(9.0,18.0)}

func _remove(id:int)->void:
	var p:AudioStreamPlayer3D=leases[id].player
	if is_instance_valid(p):
		p.stop()
		p.queue_free()
	leases.erase(id)

func _clear()->void:
	for id in leases.keys():_remove(id)
	until=0.0

## Only at most three checks per half second, using the physical world mask.
## Ignore hits immediately at the source, e.g. its bank; dynamic characters
## don't count as room walls. This is light terrain/wall occlusion, not
## impulse response simulation or a global filter on voices/music.
func _occluded(ear:Vector3,at:Vector3)->bool:
	if ear.distance_squared_to(at)<4.0:return false
	var ray:=PhysicsRayQueryParameters3D.create(ear,at,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not hit.collider is StaticBody3D:return false
	var point:Vector3=hit.position
	return point.distance_to(at)>.8 and point.distance_to(ear)>.3

func _tick_sources(ear:Vector3)->void:
	var want:=wanted(ear)
	for id in leases:
		var r:Dictionary=leases[id]
		# Relocation fades completely; don't jump a live source.
		if not want.has(id) or r.at.distance_squared_to(want[id].at)>.02:
			r.target=FLOOR_DB
			continue
		var blocked:=_occluded(ear,r.at)
		var range_gain:=smoothstep(8.0,REACH,ear.distance_to(r.at))*4.0
		r.target=_bed_db(r.kind)-range_gain-(8.0 if blocked else 0.0)
		r.cutoff=2200.0 if blocked else 16000.0
	for id in want:
		if not leases.has(id) and leases.size()<MAX_VOICES:_open(id,want[id])

func _pop(r:Dictionary)->void:
	# The small ASMR details are local and never fire in the distance.
	var variant:=_rng.randi_range(1,2)
	var path:=DIR+"honey_pond_pop_%02d.ogg"%variant
	if not ResourceLoader.exists(path):return
	var audio:=load(path) as AudioStream
	var sfx:=get_node_or_null("/root/Sfx")
	if audio and sfx:sfx.play_stream(audio,r.at,-10.0,_rng.randf_range(.94,1.05),"Ambience",14.0,2.5)

func _physics_process(dt:float)->void:
	var ear:=listener()
	if not is_instance_valid(ear):
		_clear()
		return
	refresh-=dt
	if refresh<=0.0:
		refresh=REFRESH
		_discover()
	until-=dt
	if until<=0.0:
		until=POLL
		_tick_sources(ear.global_position)
	for id in leases.keys():
		var r:Dictionary=leases[id]
		var p:AudioStreamPlayer3D=r.player
		p.volume_db=move_toward(p.volume_db,float(r.target),dt*30.0)
		p.attenuation_filter_cutoff_hz=lerpf(p.attenuation_filter_cutoff_hz,float(r.cutoff),minf(dt*4.0,1.0))
		if r.target<=FLOOR_DB and p.volume_db<=FLOOR_DB+.01:
			_remove(id)
			continue
		if r.kind=="honey" and r.target>FLOOR_DB and ear.global_position.distance_squared_to(r.at)<100.0:
			r.next_pop-=dt
			if r.next_pop<=0.0:
				r.next_pop=_rng.randf_range(12.0,24.0)
				_pop(r)

func _exit_tree()->void:
	for id in leases:
		var p:AudioStreamPlayer3D=leases[id].player
		if is_instance_valid(p):p.stop()
	leases.clear()
