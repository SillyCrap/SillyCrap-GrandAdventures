extends RefCounted
## The two resident farm cats perform one recoverable stunt loop. Their NPC
## identity stays stable across dives, sky drops and uphill returns.
const RAID_FOG := "res://scripts/alf_raid_fog.gd"
const FIELD_MIN := Vector3(181.0,0.0,-646.0)
const FIELD_MAX := Vector3(207.0,0.0,-622.0)
static var _sprig_mesh: Mesh
static var _sprig_mat: Material


static func guard(alf) -> Variant:
	if not is_instance_valid(alf.folk) or alf.folk.get("farm_cats") == null:
		return null
	var chosen: Node3D
	var nearest := 22.0
	for cat in alf.folk.farm_cats:
		if not is_instance_valid(cat) or not cat.visible:
			continue
		if cat.extra.get("farm_phase","") not in ["grab","flee"]:
			continue
		var d: float=alf.global_position.distance_to(cat.global_position)
		if d<nearest:
			nearest=d
			chosen=cat
	if chosen == null:
		return null
	var goal := chosen.global_position
	# The farmhand skids to a stop several metres shy of the cat launch.
	goal.x=minf(goal.x,205.0)
	var delta := _flat(goal-alf.global_position)
	alf.state="walk" if delta.length()>.59 else "idle"
	var look := _flat(chosen.global_position-alf.global_position)
	if look.length_squared()>.03:
		alf.facing=atan2(look.x,look.z)
	if alf.clock>float(alf.extra.get("farm_shoo",0.0)):
		alf.extra["farm_shoo"]=alf.clock+11.5
		alf.extra["farm_chases"]=int(alf.extra.get("farm_chases",0))+1
		alf.say("Hey! Bring that honeyweed back!")
		alf.play_act()
	return delta.normalized()*alf.speed*2.54 if delta.length()>.59 else Vector3.ZERO


static func walk(cat) -> Vector3:
	var x: Dictionary=cat.extra
	var now: float=cat.clock
	var phase: String=x.get("farm_phase","wait")
	var weed=x.get("farm_plot")
	if not is_instance_valid(weed):
		return cat._wander(.55)
	var second := float(x.get("farm_delay",1.0))>5.0
	if phase=="wait":
		if not x.get("farm_waiting_on_bench",false):
			# The old outer den is on the slope. Stage the two initial
			# approaches on the shoulder so wandering cannot fall into the fog.
			var sx:=205.1 if second else 204.4
			var sz:=-626.5 if second else -634.8
			cat.global_position=Vector3(sx,_ground(cat,sx,sz)+.08,sz)
			cat.velocity=Vector3.ZERO
			x["farm_waiting_on_bench"]=true
		cat.state="idle"
		var pet: Node3D=cat._nearest_pet(32.0)
		if pet==null or absf(pet.global_position.y-cat.global_position.y)>6.0:
			x.erase("farm_notice")
			return Vector3.ZERO
		if not x.has("farm_notice"):
			x["farm_notice"]=now
		var delay: float=x.get("farm_delay",1.15)
		if now < float(x["farm_notice"])+delay:
			return Vector3.ZERO
		_phase(cat,"sneak")
		cat.say("Alf won't miss one little sprig.")
		phase="sneak"
	if phase=="sneak":
		var grab: Vector3=Vector3(201.4,0.,-636.4) if second else Vector3(200.1,0.,-632.2)
		var to := _flat(grab-cat.global_position)
		if to.length()<.64 or now-float(x.get("farm_phase_at",now))>8.5:
			_phase(cat,"grab")
			_set_sprig(cat,true)
			x["farm_takes"]=int(x.get("farm_takes",0))+1
			weed.scuff_at(cat.global_position,Vector3.RIGHT,1.65)
			cat.squash=-.19
			cat.say("Yoink!")
			cat.state="idle"
			return Vector3.ZERO
		cat.state="walk"
		return to.normalized()*cat.speed*.84
	if phase=="grab":
		if now-float(x["farm_phase_at"])<.50:
			return Vector3.ZERO
		_phase(cat,"flee")
		x["farm_sprint_corner"]=false
		phase="flee"
	if phase=="flee":
		var lip:=_lip(cat,second)
		var corner:=Vector3(205.5,lip.y,lip.z)
		var arc := _flat(corner-cat.global_position)
		if not bool(x.get("farm_sprint_corner",false)) and arc.length()<.73:
			x["farm_sprint_corner"]=true
		var to := _flat(lip-cat.global_position) if x["farm_sprint_corner"] else arc
		if (x["farm_sprint_corner"] and to.length()<.80) or now-float(x["farm_phase_at"])>7.0:
			_begin_dive(cat,lip)
			return Vector3.ZERO
		cat.state="walk"
		return to.normalized()*cat.speed*1.93
	if phase=="climb":
		var route: PackedVector3Array=_climb_route(second)
		var index: int=x.get("farm_climb_leg",0)
		var to := _flat(route[index]-cat.global_position)
		if to.length()<.74:
			index+=1
			if index>=route.size():
				_phase(cat,"sneak")
				x["farm_returns"]=int(x.get("farm_returns",0))+1
				cat.say("Round two?")
				return Vector3.ZERO
			x["farm_climb_leg"]=index
			to=_flat(route[index]-cat.global_position)
		# The furrow lips and bench roots are stable; ordinary move_and_slide
		# walks this ascent and its collider stays enabled the whole way.
		cat.state="walk"
		return to.normalized()*cat.speed*1.19
	return Vector3.ZERO


static func exclusive(cat,dt: float) -> bool:
	var x: Dictionary=cat.extra
	var phase: String=x.get("farm_phase","wait")
	var elapsed: float=cat.clock-float(x.get("farm_phase_at",cat.clock))
	match phase:
		"leap":
			var lip: Vector3=x["farm_jump_from"]
			var turn: float=x["farm_jump_z"]
			var d:=elapsed*5.8
			cat.global_position=lip+Vector3(d,2.15*elapsed-9.2*elapsed*elapsed,turn*elapsed)
			cat.velocity=Vector3(5.8,2.15-18.4*elapsed,turn)
			cat.state="flung"
			cat.spin=elapsed*1.8
			cat._animate(dt)
			if elapsed>.40 and not x.get("farm_mist",false):
				x["farm_mist"]=true
				var out:=Vector3(1.,0.,turn).normalized()
				var at: Vector3=cat.global_position+Vector3(.52,.2,0.)
				var fog=load(RAID_FOG) if ResourceLoader.exists(RAID_FOG) else null
				if fog!=null:
					fog.escape(cat.get_parent(),at,out)
				else:
					_fog(cat.get_parent(),at)
			if elapsed>.91:
				_set_sprig(cat,false)
				cat.visible=false
				cat.velocity=Vector3.ZERO
				_phase(cat,"fog")
			return true
		"fog":
			var quiet: float=7.5 if float(x.get("farm_delay",1.0))<5.0 else 9.7
			if elapsed>quiet and _witness(cat):
				_begin_drop(cat)
			return true
		"drop":
			var body: RigidBody3D=x.get("farm_body")
			if not is_instance_valid(body):
				_begin_drop(cat)
				return true
			cat.global_position=body.global_position-Vector3.UP*.33
			cat.velocity=body.linear_velocity
			cat.state="flung"
			cat.spin=0.0
			cat._animate(dt)
			cat.model_root.basis=body.global_basis.orthonormalized()*Basis(Vector3.RIGHT,sin(elapsed*7.9)*.22)
			cat.model_root.position.y=.20
			if (body.get_contact_count()>0 and elapsed>.33) or elapsed>3.6:
				_land(cat,body)
			return true
		"recover":
			cat.velocity=Vector3.ZERO
			cat.state="down"
			cat.fall=clampf(1.0-elapsed/1.15,0.,1.)
			cat._animate(dt)
			cat.model_root.rotation.z=lerpf(1.49,0.,smoothstep(.44,1.14,elapsed))
			if elapsed>1.26:
				cat.spin=0.
				cat.fall=0.
				cat.state="idle"
				x["farm_climb_leg"]=0
				_phase(cat,"climb")
			return true
	return false


static func _lip(cat,second: bool) -> Vector3:
	var x:=208.78 if second else 208.55
	var z:=-630.0 if second else -632.0
	return Vector3(x,_ground(cat,x,z),z)


static func _climb_route(second: bool) -> PackedVector3Array:
	return PackedVector3Array([Vector3(190.7,0.,-639.8),Vector3(194.4,0.,-637.9)]) if second else (
		PackedVector3Array([Vector3(188.6,0.,-640.8),Vector3(192.6,0.,-636.1),Vector3(195.3,0.,-632.9)]))


static func _ground(cat,x:float,z:float) -> float:
	if is_instance_valid(cat.folk) and is_instance_valid(cat.folk.main) and cat.folk.main.level:
		var high=cat.folk.main.level.high
		if is_instance_valid(high):
			return high.ground_y(x,z)
	return cat.home.y


static func _begin_dive(cat, lip: Vector3) -> void:
	var x: Dictionary=cat.extra
	cat.say("See ya!")
	x["farm_jump_from"]=cat.global_position if cat.global_position.distance_to(lip)<1.8 else lip
	x["farm_jump_z"]=.48 if float(x.get("farm_delay",1.0))<5.0 else -.37
	x["farm_mist"]=false
	x["farm_jumps"]=int(x.get("farm_jumps",0))+1
	_phase(cat,"leap")


static func _begin_drop(cat) -> void:
	var x: Dictionary=cat.extra
	var second:=float(x.get("farm_delay",1.0))>5.0
	var px:=190.0 if second else 187.9
	var pz:=-642.1 if second else -642.9
	var land:=Vector3(px,_ground(cat,px,pz),pz)
	var release:=land+Vector3(-.86,11.8,-.17)
	var body:=RigidBody3D.new()
	body.name="FarmCatCartoonRagdoll"
	body.collision_layer=0
	body.collision_mask=1
	body.contact_monitor=true
	body.max_contacts_reported=2
	body.linear_damp=.18
	body.angular_damp=.36
	body.gravity_scale=1.65
	var rubber:=PhysicsMaterial.new()
	rubber.bounce=.22
	rubber.friction=.83
	body.physics_material_override=rubber
	var shape:=CollisionShape3D.new()
	var rounded:=SphereShape3D.new()
	rounded.radius=.33
	shape.shape=rounded
	body.add_child(shape)
	cat.get_parent().add_child(body)
	body.global_position=release+Vector3.UP*.33
	body.linear_velocity=Vector3(.79,-1.65,.16)
	body.angular_velocity=Vector3(6.0,1.4,-3.1) if second else Vector3(-5.2,1.65,3.7)
	x["farm_body"]=body
	x["farm_landing"]=land
	x["farm_drops"]=int(x.get("farm_drops",0))+1
	cat.global_position=release
	cat.visible=true
	_set_sprig(cat,false)
	_phase(cat,"drop")
	if ResourceLoader.exists(RAID_FOG):
		var script=load(RAID_FOG)
		if script!=null:
			script.arrive(cat.get_parent(),release,land)


static func _land(cat,body: RigidBody3D) -> void:
	var x: Dictionary=cat.extra
	var aim: Vector3=x["farm_landing"]
	var at:=body.global_position
	at.y-=.33
	# Fall back only if another collision bounced the stunt clear of its shoulder.
	if _flat(at-aim).length()>2.6 or absf(at.y-aim.y)>2.4:
		at=aim
	at.y=_ground(cat,at.x,at.z)+.035
	body.queue_free()
	x.erase("farm_body")
	cat.global_position=at
	cat.velocity=Vector3.ZERO
	cat.fall=1.
	cat.squash=-.23
	cat.state="down"
	_phase(cat,"recover")
	Sfx.play("thud",at,-8.0,1.38,.15)
	Anime.emote(cat,"dizzy",1.20)
	var fog=load(RAID_FOG) if ResourceLoader.exists(RAID_FOG) else null
	if fog!=null:
		fog.landing(cat.get_parent(),at+Vector3.UP*.21)
	else:
		_fog(cat.get_parent(),at+Vector3.UP*.21,.42)


static func _phase(cat,s: String) -> void:
	cat.extra["farm_phase"]=s
	cat.extra["farm_phase_at"]=cat.clock


static func _witness(cat) -> bool:
	for p in cat._pets():
		if is_instance_valid(p):
			var v: Vector3=p.global_position
			if v.x>FIELD_MIN.x-12. and v.x<FIELD_MAX.x+15. and v.z>FIELD_MIN.z-11. and v.z<FIELD_MAX.z+11. and absf(v.y-cat.home.y)<20.:
				return true
	return false


static func _flat(v:Vector3) -> Vector3:
	return Vector3(v.x,0.,v.z)


static func _set_sprig(cat,on:bool) -> void:
	var prop: MeshInstance3D=cat.extra.get("farm_sprig")
	if not is_instance_valid(prop):
		if not on:
			return
		if _sprig_mesh==null:
			_sprig_mesh=WeedField.plant_mesh()
			var m:=StandardMaterial3D.new()
			m.vertex_color_use_as_albedo=true
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.albedo_color=Color(.95,1.,.81)
			m.roughness=.64
			m.emission_enabled=true
			m.emission=Color(.18,.29,.055)
			m.emission_energy_multiplier=.18
			_sprig_mat=m
		prop=MeshInstance3D.new()
		prop.name="StolenHoneyweedSprig"
		prop.mesh=_sprig_mesh
		prop.material_override=_sprig_mat
		prop.scale=Vector3.ONE*.39
		prop.rotation=Vector3(1.29,-.29,-.90)
		prop.position=Vector3(-.04,cat.height*.65,cat.height*.47)
		cat.model_root.add_child(prop)
		cat.extra["farm_sprig"]=prop
	prop.visible=on


static func _fog(parent:Node3D,at:Vector3,scale:float=1.) -> void:
	var root:=Node3D.new()
	root.name="FarmCaperMist"
	parent.add_child(root)
	root.global_position=at
	for i in 5:
		var p:=Sprite3D.new()
		p.texture=WindFx.puff_texture()
		p.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		p.shaded=false
		p.pixel_size=.046*scale
		p.position=Vector3(float(i)-1.7,(i%3)*.31,sin(i*1.28)*.91)*scale
		p.modulate=Color(.70,.76,.79,0.)
		p.scale=Vector3.ONE*(.70+i*.13)
		root.add_child(p)
		var tween:=p.create_tween()
		tween.tween_property(p,"modulate:a",.51-i*.046,.18+i*.045)
		tween.parallel().tween_property(p,"position",p.position+Vector3(2.3,.71, -.28)*scale,1.17)
		tween.parallel().tween_property(p,"scale",p.scale*1.85,1.17)
		tween.tween_property(p,"modulate:a",0.,.42)
	root.get_tree().create_timer(1.84,false).timeout.connect(root.queue_free)
