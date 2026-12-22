extends CharacterBody3D
## Anonymous costumed training opponents. These are not quest actors, cannot
## hurt spectators, and exist only during a voluntary local arena bout.
var arena:Node
var home:=Vector3.ZERO
var life:=2
var clock:=0.
var ready_at:=0.
var windup:=0.
var recovery:=0.
var target:Node3D
var mesh_root:Node3D
var anim:AnimationPlayer
var label:Label3D
var stride:=1.65
var pace:=2.1
var actor_name:=""
var active:=false
var _hit_cooldown:={}
const WALK:=preload("res://scripts/character_walk.gd")

func build(owner_:Node,at:Vector3,model_key:String,title:String,tint:Color,run_speed:float)->Node3D:
	arena=owner_;home=at;position=at;actor_name=title;name=title.replace(" ","")
	pace=run_speed
	collision_layer=1
	collision_mask=1
	floor_snap_length=.45
	var shape:=CapsuleShape3D.new();shape.radius=.32;shape.height=1.35
	var col:=CollisionShape3D.new();col.shape=shape;col.position.y=.675
	add_child(col)
	mesh_root=(load("res://assets/models/folk/%s.glb"%model_key) as PackedScene).instantiate()
	mesh_root.scale=Vector3.ONE*1.15
	add_child(mesh_root)
	# Distinct arm wraps, tournament banner color and head name make clear
	# that these are friendly training club members, not named heroes.
	var skeletons:=mesh_root.find_children("*","Skeleton3D",true,false)
	if not skeletons.is_empty():
		var sk:Skeleton3D=skeletons[0]
		for side:String in ["forearm.L","forearm.R"]:
			if sk.find_bone(side)<0:continue
			var tag:=BoneAttachment3D.new();tag.bone_name=side;sk.add_child(tag)
			var wrap:=MeshInstance3D.new();var band:=CylinderMesh.new();band.height=.14;band.top_radius=.085;band.bottom_radius=.088;wrap.mesh=band
			var mat:=StandardMaterial3D.new();mat.albedo_color=tint;mat.roughness=.92;wrap.material_override=mat;tag.add_child(wrap)
	for item in mesh_root.find_children("*","AnimationPlayer",true,false):
		var a:AnimationPlayer=item
		if not a.has_animation("walk"):continue
		anim=a;WALK.apply(anim,model_key)
		var own:=anim.get_animation_library(&"").duplicate() as AnimationLibrary
		for key:String in ["idle","walk","run"]:
			if own.has_animation(key):
				var cycle:=own.get_animation(key).duplicate() as Animation;cycle.loop_mode=Animation.LOOP_LINEAR
				own.remove_animation(key);own.add_animation(key,cycle)
		anim.remove_animation_library(&"");anim.add_animation_library(&"",own);break
	label=Label3D.new();label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.pixel_size=.012;label.font_size=32;label.outline_size=8
	label.position=Vector3.UP*1.66;add_child(label)
	_refresh();_clip("idle")
	active=true
	add_to_group("pit_sparrer")
	return self

func _refresh()->void:
	label.text=actor_name+"   "+("● ●" if life==2 else "●" if life==1 else "OUT")
	label.modulate=Color("#f4d59b") if life>0 else Color("#c4ccdd")

func _clip(key:String)->void:
	if not is_instance_valid(anim) or not anim.has_animation(key):return
	if not anim.is_playing() or anim.current_animation!=key:anim.play(key,.14)
	anim.speed_scale=1.25 if key=="run" else 1.

func _physics_process(dt:float)->void:
	clock+=dt
	if not active:return
	var aim:=Vector3.ZERO
	if life<=0:
		velocity=velocity.move_toward(Vector3.ZERO,dt*8.)
		velocity.y-=17.*dt
		move_and_slide()
		return
	target=arena.nearest_contender(global_position)
	if recovery>clock:pass
	elif windup>0.:
		if clock>=windup:
			windup=0.;recovery=clock+.65;ready_at=clock+2.9
			_clip("act")
			if is_instance_valid(target) and target.global_position.distance_to(global_position)<1.65 and arena.is_contender(target):
				var direction:Vector3=(target.global_position-global_position).slide(Vector3.UP).normalized()
				target.knocked(direction*.68)
				arena.defender_strike(self,target)
	elif is_instance_valid(target):
		var d:Vector3=(target.global_position-global_position).slide(Vector3.UP)
		if d.length()>1.27:aim=d.normalized()*pace
		elif clock>=ready_at:
			windup=clock+.55
			_clip("fidget")
			label.modulate=Color("#ffd56d")
		if d.length()>.1:mesh_root.rotation.y=lerp_angle(mesh_root.rotation.y,atan2(d.x,d.z),minf(1.,dt*10.))
	else:
		var to:Vector3=(home-global_position).slide(Vector3.UP)
		if to.length()>.55:aim=to.normalized()*1.
	var flat:=Vector3(global_position.x-arena.PLAN.CENTER.x,0.,global_position.z-arena.PLAN.CENTER.z)
	if flat.length()>13.15 and aim.dot(flat)>0.:aim=Vector3.ZERO
	if recovery<=clock and windup<=0.:_clip("run" if aim.length()>1.4 else ("walk" if aim.length()>.15 else "idle"))
	velocity.x=move_toward(velocity.x,aim.x,dt*8.)
	velocity.z=move_toward(velocity.z,aim.z,dt*8.)
	velocity.y-=18.*dt
	move_and_slide()
	if flat.length()>15.0 or global_position.y<home.y-3.:
		position=home;velocity=Vector3.ZERO
	if windup<=0.:_refresh()

## Called by the game's existing real Pet contact / signature attacks. Only
## registered competitors can score; ordinary jostling cannot win the bout.
func can_be_hit_by(source:Node3D)->bool:
	return active and life>0 and arena.is_contender(source)

func get_hit(direction:Vector3,force:float,source:Node3D=null)->void:
	if not active or life<=0 or not arena.is_contender(source) or force<.65:return
	var id:=source.get_instance_id()
	if clock-float(_hit_cooldown.get(id,-10.))<.65:return
	_hit_cooldown[id]=clock
	life-=1
	windup=0.;recovery=clock+.85;ready_at=clock+2.0
	velocity=direction.slide(Vector3.UP).normalized()*2.5+Vector3.UP*1.5
	_clip("crouch");_refresh()
	arena.score_hit(self,source)
	if life<=0:
		set_deferred("collision_layer",0)
		_clip("crouch")
