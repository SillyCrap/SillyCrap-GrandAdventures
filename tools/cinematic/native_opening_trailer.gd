extends SceneTree
## Offline cinematic recorder. Actual authored MountainLevel, real Pet/Npc rigs,
## original game models/animation tracks/props. Never launched by gameplay.
## Set TRAILER_CAPTURE_DIR for numbered 24 fps PNGs. -- --trailer-qa is native
## scene/pose/line-of-sight review only (headless cannot produce images).
const FPS := 24
const PRELUDE := 30 # Quiet 1.25s into Stump House, before the approved music starts.
const END_FRAME := PRELUDE + 365
const CUTS := [0, 30, 65, 99, 122, 156, 190, 213, 236, 259, 293, 316, 350, END_FRAME]
const SHOTS := ["hut", "bear_cave", "chef_chase", "casey_carl", "alf", "carl_hearts", "chef_close", "ralphs", "jui_bite", "spicy", "belton", "bear_finale", "title"]
var P
var N
var CHARACTERS
var FOLK
var BOOZE
var ALF
var GOLD
var cave_path
var high_path
var save
var graphics
var level_script
var stage: Node3D
var mountain
var cast_root: Node3D
var camera: Camera3D
var actors := {}
var bees: Array[Node3D] = []
var nuggets: Array[MeshInstance3D] = []
var hearts: Array[Sprite3D] = []
var chicks: Array[Node3D] = []
var frogs: Array[Node3D] = []
var cart: Node3D
var casey_booze
var alf_guitar: Node
var overlay: CanvasLayer
var title: VBoxContainer
var fade: ColorRect
var center := Vector3.ZERO
var qa := false
var failed := 0
var checks := 0
var shot_index := -1
var sample_plan := []
var width := 1920
var use_full := true
var run_clip := {}
var floor_failures := {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error("TRAILER QA FAIL: " + label)
	else: print("TRAILER QA PASS: " + label)

func hero(nm: String, variant := "") -> Node3D:
	var p = P.new()
	var d: Dictionary = CHARACTERS.named(nm)
	assert(not d.is_empty())
	p.setup(d, "trailer")
	p.set_meta("trailer_pet",true)
	cast_root.add_child(p)
	p.name = (nm + variant).replace(" ", "_")
	p.set_process(false); p.set_physics_process(false)
	p.collision_layer = 0; p.collision_mask = 0
	p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.visible = false
	return p

func npc(nm: String, model: String, role: String, height: float) -> Node3D:
	var p = N.new().setup({"name":nm,"model":model,"role":role,"height":height,"at":Vector3.ZERO,"vary":false}, null)
	cast_root.add_child(p)
	p.set_process(false); p.set_physics_process(false)
	p.collision_layer = 0; p.collision_mask = 0
	assert(p.authentic_visual_available() and p.anim != null)
	p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.visible = false
	return p

func prop(path: String, size: float) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	cast_root.add_child(node)
	node.scale = Vector3.ONE * size
	node.hide()
	return node

func reset_shot() -> void:
	for n: Node3D in cast_root.get_children(): n.hide()
	# The bottle node is top level; it must be explicitly hidden too.
	casey_booze.hide()
	if is_instance_valid(actors["Stiffles"].face_pose): actors["Stiffles"].face_pose.stop_spicy()
	if is_instance_valid(alf_guitar): alf_guitar.tick(false, 1.0)
	title.hide()

func surface(at: Vector3, cave := false) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * (1.7 if cave else 3.0), at - Vector3.UP * 7.0, 1 | 8)
	var hit: Dictionary = stage.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < .55:
		if not floor_failures.has(shot_index):
			floor_failures[shot_index] = true
			push_error("No authored support in shot %s at %s" % [SHOTS[shot_index], at])
		return at
	return hit.position + Vector3.UP * .035

func place(actor, at: Vector3, yaw: float, clip: String, age: float, speed := 1.0, ground := true) -> void:
	actor.show()
	actor.global_position = surface(at, shot_index == 1) if ground else at
	actor.model_root.rotation.y = yaw
	if actor.has_meta("trailer_pet"): actor.facing = Vector3(sin(yaw),0,cos(yaw))
	else: actor.facing = yaw
	if not actor.anim.has_animation(clip):
		if not run_clip.has(clip):
			run_clip[clip] = false
			check(false,"native clip %s on %s" % [clip,actor.name])
		return
	var a: Animation = actor.anim.get_animation(clip)
	if not run_clip.has(str(actor.name)+clip): run_clip[str(actor.name)+clip] = true
	if actor.anim.current_animation != clip: actor.anim.play(clip,0.0)
	var t := fposmod(maxf(age*speed,0.0),maxf(a.length,.001)) if a.loop_mode != Animation.LOOP_NONE else clampf(age*speed,0.0,maxf(a.length-.001,0.0))
	actor.anim.seek(t,true)

func camera_pose(target: Vector3, eye: Vector3, fov: float) -> void:
	camera.global_position = target + eye
	camera.look_at(target,Vector3.UP)
	camera.fov=fov
	camera.reset_physics_interpolation()

func crowd(at: Vector3, t: float, count: int, wide := 1.0) -> void:
	for i in count:
		var c = chicks[i]
		var side := -1.0 if i%2==0 else 1.0
		var pt := at + Vector3(side*(1.15+float(i/2)*.67)*wide,0,-.8-float(i/2)*.46+minf(t*.85,.9))
		place(c,pt,side*-.20,"run",t+float(i)*.17,1.45)

func gold_trail(at: Vector3,t:float) -> void:
	for i in nuggets.size():
		var n:=nuggets[i];n.show()
		var v:=fposmod(t*1.8+i*.16,1.0)
		n.global_position=at+Vector3(sin(i*2.4)*(.22+v*.65),.42+sin(PI*v)*.72,-v*1.8)
		n.rotation=Vector3(v*8.,i*.52+v*6.,v*4.)

func love_trail(a:Vector3,b:Vector3,t:float) -> void:
	for i in hearts.size():
		var h:=hearts[i];h.show()
		var v:=fposmod(t*1.2+i*.14,1.)
		h.global_position=a.lerp(b,v)+Vector3(0,.22*sin(v*PI)+.18*sin(i*2.7),.12*sin(i))
		h.scale=Vector3.ONE*(.68+.35*sin(PI*v))

func initialize_cast() -> void:
	for nm in ["Stiffles","Larry","Carl","Casey","Alf","Ralph","Belton","Chef Whiskers","Cheeks"]:
		actors[nm]=hero(nm)
	actors["Bear"]=npc("Punk Bear","bear","bear",2.8)
	for i in 7: chicks.append(npc("Chick%d"%i,"chick","chick",.43))
	for i in 4: frogs.append(hero("Ralph",str(i)))
	for i in 5:
		bees.append(prop("res://assets/models/props/mine_bee_rigged.glb", .45))
	for i in 10:
		var n:=MeshInstance3D.new();n.mesh=GOLD.nugget_mesh();cast_root.add_child(n);n.scale=Vector3.ONE*.60;n.hide();nuggets.append(n)
	for i in 9:
		var s:=Sprite3D.new();s.texture=FOLK.heart_texture();s.billboard=BaseMaterial3D.BILLBOARD_ENABLED;s.pixel_size=.012;s.shaded=false;cast_root.add_child(s);s.hide();hearts.append(s)
	cart=prop("res://assets/models/kit/hand_cart.glb",1.0)
	casey_booze=BOOZE.new().build(actors["Casey"]);casey_booze.scripted=true;casey_booze.keep_after_drink=true;actors["Casey"].add_child(casey_booze);casey_booze.set_process(false)
	alf_guitar=ALF.make_for(actors["Alf"],actors["Alf"].model)
	check(is_instance_valid(alf_guitar),"actual fitted upside-down Alf guitar")

func start_shot(i:int) -> void:
	shot_index=i;reset_shot()
	if i==0:
		center=mountain.home.house.to_global(Vector3(0,.12,.2))
	elif i==1:
		center=cave_path.ROUTE[-1]+Vector3(0,0,-2.0)
	elif i==7:
		center=Vector3(-161.0,-31.0,-78.0)
	elif i==11:
		center=high_path.PEAK+Vector3(0,0,5.5)
	elif i==12:
		center=Vector3(1.0,0.1,27.0)
	else:
		center=Vector3(0.0,0.1,28.0)
	if i==3:
		casey_booze.trick="drink";casey_booze.trick_t=.12;casey_booze.show()
	if i==4 and is_instance_valid(alf_guitar):
		alf_guitar.tick(true,.8)
	if i==9:
		var goat=actors["Stiffles"];goat.facing=Vector3.BACK
		goat.face_pose.chew(true,true)
	if i==12: title.show()
	print("TRAILER SHOT ",i," ",SHOTS[i]," frame ",CUTS[i])

func frame(i:int,t:float,p:float) -> void:
	var a:=center
	match i:
		0:
			var house:Node3D=mountain.home.house
			place(actors["Stiffles"],mountain.home.bunk(0),atan2(mountain.home.bunk_way(0).x,mountain.home.bunk_way(0).z),"sleep",t*.5,1.0,false)
			place(actors["Larry"],mountain.home.bunk(1),atan2(mountain.home.bunk_way(1).x,mountain.home.bunk_way(1).z),"sleep",t*.5,1.0,false)
			var target:=house.to_global(Vector3(.4,.95,-2.0))
			var eye:=house.to_global(Vector3(-1.1+float(p)*.3,1.3,2.6-p*.45))
			camera_pose(target,eye-target,53.0)
		1:
			place(actors["Bear"],a,0.05,"bear_boxing_hook",t+.10,1.0)
			for k in bees.size():
				var b:=bees[k];b.show();var angle:=float(k)*TAU/bees.size()+t*2.4
				b.global_position=a+Vector3(cos(angle)*2.1,1.35+.47*sin(angle*2.0),sin(angle)*1.6)
				b.rotation.y=angle+PI*.5
			camera_pose(a+Vector3.UP*1.55,Vector3(-.3+p*.3,.20,5.2-p*.45),53.0)
		2:
			var cat:=a+Vector3(-.25+p*.55,0,-.9+p*1.8)
			place(actors["Chef Whiskers"],cat,.14,"run",t,1.65);crowd(a+Vector3(0,0,-.55),t,5);gold_trail(actors["Chef Whiskers"].global_position,t)
			camera_pose(cat+Vector3.UP*.56,Vector3(-.2,.19,3.5+p*.4),57.0)
		3:
			place(actors["Casey"],a+Vector3(-.8,0,0),-.55,"idle",t)
			place(actors["Carl"],a+Vector3(1.15,0,-.18),-.50,"act",t+.1)
			cart.show();cart.global_position=surface(a+Vector3(.2,0,-1.15));cart.rotation.y=-.35
			casey_booze._process(1.0/FPS)
			camera_pose(a+Vector3.UP*.86,Vector3(3.2,.1,4.3)-Vector3(.25*p,0,0),54.0)
		4:
			place(actors["Alf"],a,.05,"idle",t)
			if is_instance_valid(alf_guitar):
				if roundi(t*FPS)%6==0: alf_guitar.tap_note()
				alf_guitar.tick(true,1.0/FPS)
			crowd(a+Vector3(0,0,-.9),t,4)
			camera_pose(a+Vector3.UP*.93,Vector3(-.28,.05,3.6-.18*p),48.0)
		5:
			place(actors["Carl"],a+Vector3(-.9+p*.2,0,0),1.05,"act",t+.15)
			place(actors["Stiffles"],a+Vector3(.95+.45*p,0,.12),-1.05,"startled",t)
			love_trail(actors["Carl"].global_position+Vector3.UP*1.05,actors["Stiffles"].global_position+Vector3.UP*.83,t)
			camera_pose(a+Vector3.UP*.83,Vector3(-.1,.18,4.4-.20*p),52.0)
		6:
			var cat:=a+Vector3(.45,0,-.42+p*.85)
			place(actors["Chef Whiskers"],cat,-.18,"run",t,1.75);crowd(a+Vector3(-.25,0,-.45),t,5)
			gold_trail(actors["Chef Whiskers"].global_position,t)
			camera_pose(cat+Vector3.UP*.59,Vector3(.1,.05,2.55+.1*p),49.0)
		7:
			place(actors["Ralph"],a,.03,"act",t+.12)
			for k in frogs.size():
				place(frogs[k],a+Vector3((-1.0 if k%2==0 else 1.0)*(1.0+float(k/2)*.65),0,-.70-float(k/2)*.3),.1*(-1 if k%2==0 else 1),"laugh",t+.13*k)
			camera_pose(a+Vector3.UP*.52,Vector3(-.10,.04,3.3-.2*p),54.0)
		8:
			var goat=actors["Stiffles"]
			place(goat,a,.23,"eat",t+.15,1.15)
			if t<.052: goat.face_pose.chew(true,false)
			camera_pose(goat.global_position+Vector3.UP*.78,Vector3(.48,.11,1.72-.12*p),47.0)
		9:
			var goat=actors["Stiffles"]
			place(goat,a,.05,"startled",t)
			goat.face_pose.heat_clock=1.05+t
			goat.face_pose.aim_yaw=.05
			camera_pose(goat.global_position+Vector3.UP*.79,Vector3(-.05,.03,1.77-.17*p),46.0)
		10:
			place(actors["Belton"],a,.05,"act",t+.22,1.25)
			crowd(a+Vector3(0,0,-.6),t,7)
			camera_pose(a+Vector3.UP*.86,Vector3(-.12,.10,3.75-.10*p),54.0)
		11:
			place(actors["Bear"],a+Vector3(0,0,-1.4),.0,"bear_boxing_jab",t+.10,1.0)
			place(actors["Stiffles"],a+Vector3(-1.3,0,.65),-.20,"startled",t)
			place(actors["Larry"],a+Vector3(1.3,0,.60),.25,"laugh",t)
			camera_pose(a+Vector3.UP*1.4,Vector3(-.2,.20,5.2-.22*p),56.0)
		12:
			camera_pose(a+Vector3.UP*2.4,Vector3(.1,.9,13.5-.8*p),58.0)
	fade.color.a=clampf(1.0-p*2.5,0,1) if i==0 else 0.0

func make_label(text:String, font_size:int, tint:Color) -> Label:
	var l := Label.new();l.text=text;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var font:=SystemFont.new();font.font_names=PackedStringArray(["Georgia","DejaVu Serif"]);font.font_weight=800
	l.add_theme_font_override("font",font);l.add_theme_font_size_override("font_size",roundi(font_size*width/1920.0))
	l.add_theme_color_override("font_color",tint);l.add_theme_color_override("font_outline_color",Color("4c2512"));l.add_theme_constant_override("outline_size",10)
	l.add_theme_color_override("font_shadow_color",Color("20120b"));l.add_theme_constant_override("shadow_offset_y",7)
	return l

func setup_overlay() -> void:
	overlay=CanvasLayer.new();root.add_child(overlay)
	var cover:=Control.new();overlay.add_child(cover);cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var align:=CenterContainer.new();cover.add_child(align);align.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title=VBoxContainer.new();align.add_child(title);title.add_theme_constant_override("separation",8)
	title.add_child(make_label("THE GRAND ADVENTURES OF",54,Color("f5d792")))
	title.add_child(make_label("STIFFLES & LARRY",112,Color("ffc65e")))
	title.add_child(make_label("MOUNTAIN MAYHEM",48,Color("ffe0a3")))
	fade=ColorRect.new();fade.color=Color.BLACK;cover.add_child(fade);fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.hide()

func run() -> void:
	qa="--trailer-qa" in OS.get_cmdline_user_args()
	var out:=OS.get_environment("TRAILER_CAPTURE_DIR")
	if not qa and (DisplayServer.get_name()=="headless" or not out.is_absolute_path()):
		push_error("Need a graphical Godot renderer and absolute TRAILER_CAPTURE_DIR.");quit(2);return
	if not qa and DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	width=clampi(int(OS.get_environment("TRAILER_WIDTH")),640,3840) if OS.has_environment("TRAILER_WIDTH") else 1920
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_size=Vector2i.ZERO;root.size=Vector2i(width,roundi(width*9.0/16.0))
	P=load("res://scripts/pet.gd");N=load("res://scripts/npc.gd");CHARACTERS=load("res://scripts/characters.gd");FOLK=load("res://scripts/folk.gd")
	BOOZE=load("res://scripts/props/booze.gd");ALF=load("res://scripts/props/alf_performance.gd");GOLD=load("res://scripts/props/gold_nugget.gd")
	cave_path=load("res://scripts/bee_cave_passage.gd");high_path=load("res://scripts/high_mountain.gd");level_script=load("res://scripts/level.gd")
	save=load("res://scripts/save_game.gd");graphics=load("res://scripts/game_graphics.gd")
	save.load_settings();save.settings["texture_detail"]=2;save.settings["material_quality"]=2;graphics.material_settings(2)
	root.get_node("Game").reset()
	stage=Node3D.new();stage.name="TrailerStage";root.add_child(stage)
	load("res://tools/game_light.gd").on(stage,"",Vector2(-22,-34),.0011)
	mountain=level_script.new();mountain.name="AuthoredMountain"
	# Build original world once, not a fabricated or duplicated route.
	mountain.build();stage.add_child(mountain)
	cast_root=Node3D.new();cast_root.name="TrailerCast";stage.add_child(cast_root)
	camera=Camera3D.new();camera.name="TrailerCamera";stage.add_child(camera);camera.near=.05;camera.far=2200;camera.make_current()
	initialize_cast();setup_overlay()
	for j in 6: await physics_frame
	for i in SHOTS.size():
		start_shot(i)
		var count:int=CUTS[i+1]-CUTS[i]
		for j in count:
			frame(i,float(j)/FPS,float(j)/maxi(count-1,1))
			await process_frame
			if not qa:
				await RenderingServer.frame_post_draw
				var im:=root.get_texture().get_image()
				if im==null or im.is_empty() or im.save_png(out.path_join("frame_%04d.png"%(CUTS[i]+j)))!=OK:
					push_error("Frame capture failed");quit(2);return
			elif j in [0,count/2,count-1]:
				check(camera.global_position.is_finite() and camera.global_transform.is_finite(),"finite actual camera: %s frame %d"%[SHOTS[i],j])
		check(not floor_failures.has(i),"native ground support: "+SHOTS[i])
		print("TRAILER SHOT COMPLETE ",SHOTS[i]," frames=",count)
	print("TRAILER QA ",checks-failed,"/",checks," frames=",END_FRAME," distinct actual clip selections=",run_clip.size())
	stage.queue_free();overlay.queue_free();await process_frame
	quit(0 if failed==0 else 1)
