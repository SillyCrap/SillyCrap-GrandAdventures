extends Control
## Original seat-local archive/news insert. Only three authentic small source
## assets; no Main duplicate, no gameplay actors, no music or fighter IP.
const PRINT_SHADER := preload("res://scripts/story/opening_archive_print.gdshader")
const BEAR := "res://assets/models/folk/bear.glb"
const RING := "res://assets/models/kit/boxing_ring.glb"
const BELT := "res://assets/models/kit/champ_belt.glb"
const PATHS := [BEAR,RING,BELT]
const RING_SCALE := 4.0
const MAT_HEIGHT := .311606*RING_SCALE # measured source ring centre surface
const PHASES := ["champion","boxing","change"]
var stage_vp:SubViewport
var stage:Node3D
var bear:Node3D
var ring:Node3D
var belt:Node3D
var pedestal:MeshInstance3D
var cam:Camera3D
var anim:AnimationPlayer
var key:OmniLight3D
var rim:OmniLight3D
var fill:OmniLight3D
var print_material:ShaderMaterial
var paper:Control
var graphics:ArchiveGraphics
var environment:Environment
var current_phase:=""
var current_cut:=-1
var active_clip:=""
var cut_count:=0
var displayed_time:=0.
var source_paths:Array[String]=[]
var _last_size:=Vector2i.ZERO

static func warm()->void:
	for path in PATHS:
		if not ResourceLoader.exists(path) or ResourceLoader.has_cached(path):continue
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(path,"PackedScene",false)

## Release completed preload results even if P1 skips before the insert.
## Never call the blocking get for an unfinished request.
static func retire()->bool:
	var still_loading:=false
	for path in PATHS:
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:still_loading=true
		elif status==ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(path)
	return not still_loading

static func ready()->bool:
	for path in PATHS:
		if not ResourceLoader.exists(path):return false
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_LOADED:return false
	return true

static func _source(path:String)->PackedScene:
	if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path) as PackedScene
	if ResourceLoader.has_cached(path):return ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	return null

func setup()->bool:
	if is_instance_valid(stage_vp):return true
	if not ready():return false
	var assets:Array[PackedScene]=[]
	for path in PATHS:
		var resource:=_source(path)
		if not resource:return false
		assets.append(resource)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	name="OpeningBearArchive"
	stage_vp=SubViewport.new()
	stage_vp.name="ArchiveOnlyWorld"
	stage_vp.own_world_3d=true
	stage_vp.audio_listener_enable_3d=false
	stage_vp.audio_listener_enable_2d=false
	stage_vp.transparent_bg=false
	stage_vp.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	stage_vp.msaa_3d=Viewport.MSAA_DISABLED
	add_child(stage_vp)
	stage=Node3D.new()
	stage.name="ArchiveStage"
	stage_vp.add_child(stage)
	paper=Control.new();paper.name="PrintedNewspaper";paper.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(paper);paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var texture:=TextureRect.new()
	texture.name="ArchiveImage"
	texture.texture=stage_vp.get_texture()
	print_material=ShaderMaterial.new()
	print_material.shader=PRINT_SHADER
	texture.material=print_material
	texture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.add_child(texture)
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var world_env:=WorldEnvironment.new()
	environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color(.028,.038,.072)
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color(.72,.76,1.)
	environment.ambient_light_energy=.48
	world_env.environment=environment
	stage.add_child(world_env)
	# Use the original ring at a physical scale suited to the 3m Bear.
	ring=assets[1].instantiate() as Node3D
	stage.add_child(ring)
	ring.scale=Vector3.ONE*RING_SCALE
	ring.name="ActualSnowboundArena"
	bear=assets[0].instantiate() as Node3D
	stage.add_child(bear)
	bear.name="ActualOrdinaryBoxingBear"
	bear.scale=Vector3.ONE*3.
	bear.position=Vector3(0,MAT_HEIGHT,0)
	anim=bear.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if not anim or not anim.has_animation("idle") or not anim.has_animation("act") or not anim.has_animation("special") or not anim.has_animation("crouch"):
		return false
	belt=assets[2].instantiate() as Node3D
	stage.add_child(belt)
	belt.name="ActualChampionBelt"
	belt.scale=Vector3.ONE*.69
	belt.position=Vector3(-2.10,MAT_HEIGHT+.72,1.25)
	belt.rotation.y=.23
	pedestal=MeshInstance3D.new()
	var plinth:=CylinderMesh.new()
	plinth.top_radius=.46;plinth.bottom_radius=.52;plinth.height=.72
	pedestal.mesh=plinth
	pedestal.material_override=_mat(Color(.13,.095,.065),.64,.35)
	pedestal.position=Vector3(-2.10,MAT_HEIGHT+.36,1.25)
	stage.add_child(pedestal)
	var ground:=MeshInstance3D.new()
	var floor_mesh:=PlaneMesh.new();floor_mesh.size=Vector2(30,30)
	ground.mesh=floor_mesh
	ground.material_override=_mat(Color(.035,.045,.070),.95,.02)
	stage.add_child(ground)
	ground.position.y=-.035
	key=_light(Vector3(-4.8,8.2,5.0),Color(1.,.77,.45),4.4,14.,true)
	rim=_light(Vector3(5.7,6.2,-3.7),Color(.38,.60,1.),3.9,15.,false)
	fill=_light(Vector3(4.,5.5,7.5),Color(.66,.74,1.),1.8,14.,false)
	# Small authentic-looking perimeter lights provide stage depth without
	# crowds, duplicate terrain or a fictional opponent.
	for index in 16:
		var lamp:=MeshInstance3D.new()
		var bulb:=SphereMesh.new();bulb.radius=.075;bulb.height=.15;bulb.radial_segments=6;bulb.rings=3
		lamp.mesh=bulb
		var light_mat:=_mat(Color(.60,.72,1.),.5,0.)
		light_mat.emission_enabled=true;light_mat.emission=Color(.28,.43,.72);light_mat.emission_energy_multiplier=1.1
		lamp.material_override=light_mat
		var angle:=TAU*float(index)/16.
		lamp.position=Vector3(cos(angle)*8.5,2.8+sin(float(index)*1.81)*.6,sin(angle)*8.5)
		stage.add_child(lamp)
	cam=Camera3D.new();cam.name="ArchiveCamera";cam.fov=44.;cam.near=.04;cam.far=40.
	stage.add_child(cam);cam.make_current()
	graphics=ArchiveGraphics.new()
	graphics.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.add_child(graphics)
	graphics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	source_paths.assign(PATHS)
	resized.connect(_resize)
	_resize()
	present("champion",0.,4.)
	return true

func _mat(color:Color,rough:float,metal:float)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.roughness=rough;mat.metallic=metal
	return mat

func _light(at:Vector3,color:Color,energy:float,reach:float,shadow:bool)->OmniLight3D:
	var light:=OmniLight3D.new();light.position=at;light.light_color=color;light.light_energy=energy
	light.omni_range=reach;light.shadow_enabled=shadow
	stage.add_child(light)
	return light

func _resize()->void:
	if not is_instance_valid(stage_vp):return
	var size_:Vector2=size if size.x>8. and size.y>8. else Vector2(800,450)
	# Resolution bound rather than a second full-size scene on mobile.
	var scale_:float=minf(1.,minf(800./size_.x,480./size_.y))
	var wanted:=Vector2i(maxi(180,roundi(size_.x*scale_)),maxi(140,roundi(size_.y*scale_)))
	if wanted!=_last_size:
		_last_size=wanted
		stage_vp.size=wanted
		print_material.set_shader_parameter("panel_aspect",Vector2(wanted))

func needs_world()->bool:
	return (current_phase=="champion" and displayed_time<.46) or (current_phase=="change" and is_instance_valid(paper) and paper.modulate.a<.98)

func _clip(name_:String,t:float)->void:
	if not is_instance_valid(anim) or not anim.has_animation(name_):return
	if active_clip!=name_:
		active_clip=name_;anim.play(name_);anim.pause()
	var duration:=anim.get_animation(name_).length
	# Manual time sampling preserves native source animation in deterministic
	# playback, including host-authenticated guest projection.
	anim.seek(clampf(t,0.,maxf(.001,duration-.001)),true)

func present(phase_:String,t:float,duration:float)->void:
	if not is_instance_valid(cam) or not phase_ in PHASES:return
	displayed_time=maxf(0.,t)
	var progress:=clampf(t/maxf(.01,duration),0.,1.)
	var cut:=0
	var eye:=Vector3.ZERO
	var focus:=Vector3(0,MAT_HEIGHT+1.57,0)
	var fov:=44.
	var changed:=phase_=="change"
	belt.visible=phase_=="champion"
	pedestal.visible=belt.visible
	bear.rotation.y=0.
	if phase_=="champion":
		if progress<.53:
			eye=Vector3(5.6-1.0*progress,4.75,8.6-.5*progress)
			focus=Vector3(-.5,MAT_HEIGHT+1.32,.1)
			fov=42.
			_clip("idle",fposmod(t*.76,anim.get_animation("idle").length))
		else:
			cut=1
			eye=Vector3(1.25,3.55,1.80-.08*progress)
			focus=Vector3(-.85,MAT_HEIGHT+1.60,.25)
			fov=72.
			_clip("idle",fposmod(t*.76,anim.get_animation("idle").length))
	elif phase_=="boxing":
		# Three genuine action cut angles, not a replica game HUD.
		cut=2+mini(2,int(progress*3.))
		match cut:
			2:eye=Vector3(1.55,3.45,1.75);fov=70.
			3:eye=Vector3(-1.55,3.45,1.70);fov=70.
			_:eye=Vector3(.20,3.50,1.82);fov=72.
		focus=Vector3(0,MAT_HEIGHT+(2.08 if cut==4 else 1.84),0)
		var attack:="act" if cut!=3 else "special"
		_clip(attack,fposmod(t*1.03,anim.get_animation(attack).length))
		bear.rotation.y=.16 if cut==2 else -.20 if cut==3 else 0.
	else:
		cut=5
		# Same ordinary physical Bear, no corrupted replacement. The
		# broadcast's colour/light and increasingly tense pose mark the change.
		eye=Vector3(.38-.15*progress,3.35-.20*progress,1.90-.14*progress)
		focus=Vector3(0,MAT_HEIGHT+2.10,0)
		fov=68.
		if progress<.34:_clip("idle",fposmod(t*.56,anim.get_animation("idle").length))
		else:_clip("crouch",minf(anim.get_animation("crouch").length*.82,(progress-.34)*1.9))
	if phase_!=current_phase or cut!=current_cut:
		current_phase=phase_;current_cut=cut;cut_count+=1
	key.light_color=Color(.64,.22,.40) if changed else Color(1.,.77,.45)
	key.light_energy=2.0 if changed else 4.4
	rim.light_color=Color(.20,.82,.72) if changed else Color(.38,.60,1.)
	rim.light_energy=4.5 if changed else 3.9
	fill.light_energy=.9 if changed else 1.8
	environment.ambient_light_energy=.29 if changed else .48
	# Portrait or narrow seat uses a modest wider framing, no zoom crop.
	if size.x/maxf(1.,size.y)<1.2:
		fov=minf(75.,fov+15.)
	cam.position=eye
	cam.fov=fov
	cam.look_at(focus,Vector3.UP)
	# Actual moving paper over the seat's real underlying source world.
	var entry:=smoothstep(0.,.46,t) if phase_=="champion" else 1.
	var exit_:=smoothstep(.86,1.,progress) if changed else 0.
	paper.pivot_offset=size*.5
	paper.position=Vector2(-size.x*.90*(1.-entry)+size.x*.33*exit_,size.y*.25*(1.-entry)-size.y*.18*exit_)
	paper.rotation=(-.62*(1.-entry)+sin(entry*PI*2.)*.045*(1.-entry))+.21*exit_
	paper.scale=Vector2.ONE*(.86+.14*entry+.09*exit_)
	paper.modulate.a=1.-exit_*.85
	print_material.set_shader_parameter("tear",exit_)
	print_material.set_shader_parameter("change_ink",1. if changed else 0.)
	print_material.set_shader_parameter("panel_inset",.022 if cut==3 or cut==4 else .042 if cut==1 or cut==5 else .032)
	graphics.phase=phase_;graphics.cut=cut;graphics.progress=progress;graphics.age=t
	graphics.queue_redraw()

class ArchiveGraphics extends Control:
	var phase:=""
	var cut:=0
	var progress:=0.
	var age:=0.
	func _text(value:String,at:Vector2,width:float,font_size:int,color:Color)->void:
		var font:=ThemeDB.fallback_font
		var fit:=font_size
		while fit>10 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fit).x>width:fit-=1
		if color.get_luminance()>.45:draw_string_outline(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,width,fit,3,Color(.10,.13,.13,.92))
		draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,width,fit,color)
	func _draw()->void:
		if size.x<10. or size.y<10.:return
		var w:=size.x;var h:=size.y
		var paper:=Color(.94,.88,.73)
		var ink:=Color(.105,.135,.137)
		var accent:=Color(.55,.19,.15) if phase=="change" else Color(.20,.25,.24)
		var left:=w*.052
		var scale_:float=clampf(minf(w/800.,h/450.),.45,1.5)
		# The masthead and actual cut image are the only "news" information.
		# Printed borders and speed marks change with each real camera panel.
		var header:=Rect2(left,h*.07,w*.90,h*.078)
		draw_rect(header,paper)
		draw_rect(header,ink,false,2.*scale_)
		_text("MOUNTAIN SPORTS  /  ARCHIVE" if phase!="change" else "MOUNTAIN NEWS  /  EXTRA",Vector2(left+8.*scale_,h*.123),w*.84,roundi(17.*scale_),ink)
		var headline:="WORLD BOXING CHAMPION" if phase=="champion" else "CHAMPION IN ACTION" if phase=="boxing" else "DIMENSION BEASTS ARRIVE"
		var y:=h*.68
		var box:=Rect2(left,y-h*.047,w*.89,h*.093)
		draw_rect(box,paper)
		draw_rect(box,ink,false,2.*scale_)
		draw_rect(Rect2(left+4.*scale_,y-h*.039,4.*scale_,h*.077),accent)
		_text(headline,Vector2(left+16.*scale_,y+h*.015),w*.82,roundi(26.*scale_),ink)
		var sub:="THE BEAR" if phase!="change" else "A CHAMPION CHANGED"
		_text(sub,Vector2(left+5.*scale_,y+h*.080),w*.82,roundi(17.*scale_),paper)
		if phase=="boxing":
			for i in 10:
				var j:=float(i)
				var side:=1. if i%2==0 else -1.
				var start:=Vector2(w*.5+side*w*(.34+fposmod(j*.073,1.)*.09),h*(.22+fposmod(j*.177,1.)*.37))
				var ending:=start+Vector2(side*w*.045,-h*.025)
				draw_line(start,ending,ink,.9+scale_,true)
		elif phase=="change":
			# Red editorial registration strokes, not a fictional monster.
			for i in 3:
				var x:=w*(.83+float(i)*.036)
				var z:=h*(.25+float(i)*.084)
				draw_polyline(PackedVector2Array([Vector2(x,z),Vector2(x-14.*scale_,z+14.*scale_),Vector2(x-7.*scale_,z+29.*scale_)]),accent,2.*scale_,true)
		if phase=="champion" or phase=="boxing":
			for i in 5:
				var pulse:=maxf(0.,1.-absf(age-(.33+float(i)*.39))/.14)
				if pulse<=0.:continue
				var at:=Vector2(w*(.11+fposmod(float(i)*.27,1.)*.76),h*(.24+fposmod(float(i)*.21,1.)*.27))
				for j in 4:
					var dir:=Vector2.from_angle(j*PI*.5+float(i)*.13)
					draw_line(at-dir*6.*scale_*pulse,at+dir*6.*scale_*pulse,Color(.98,.91,.66,.65*pulse),1.6*scale_,true)
		elif phase=="change":
			draw_polyline(PackedVector2Array([Vector2(w*.80,h*.18),Vector2(w*.75,h*.28),Vector2(w*.79,h*.32),Vector2(w*.69,h*.42),Vector2(w*.73,h*.52),Vector2(w*.61,h*.62)]),Color(.12,.50,.49,.75),2.2*scale_,true)
