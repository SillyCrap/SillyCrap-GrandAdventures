extends Area3D
class_name PowerUp
## A jui jui berry, lying in the snow where the wind dropped it. Controlled players store ordinary berries. Now
## and then it's a BAD jui jui: a darker, shimmering one, and whoever eats it (a player or anyone in town)
## gets its power. Once eaten, a while later another one's shaken off a bush (or blown in from somewhere
## up the mountain) and comes tumbling down on the wind.

const SPICY := preload("res://scripts/spicy_jui.gd")
const RESPAWN := 25.0
const BAD_CHANCE := 0.3             # how often a jui jui's a bad one
const FALL := 2.6                   # seconds tumbling down on the wind
var grove_id := ""                  # ordinary local grove lease (not fixed regional powers)
var grove_wind:=Vector3.ZERO
var fixed_kind := ""                # Regional player-only berry; respawns as the same power.
var kind := ""                      # "" a plain berry; else the power a bad jui jui gives
var orb: Node3D
var berry: Node3D
var shimmer: CPUParticles3D
var icon: Sprite3D                  # (kept for the HUD's sake: the power's picture, shown only as it's eaten)
var t := 0.0
var base_y := 0.0
var spot := Vector3.ZERO            # where it comes to rest
var gone_until := 0.0
var taken := 0
var eaten_plain := 0
var falling := -1.0                 # >= 0: tumbling in, this far through
var fall_from := Vector3.ZERO
var _threaded_landing:=bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false))
var _settle_pending:=false
var main
# Stable physical source identity; guest replicas never enter main.powerups.
var lan_origin:=Vector3.ZERO
var lan_replica:=false
var _lan_goal:=Vector3.INF
var _lan_falling:=false
var _lan_event:=0
var _lan_eater:=""
var _lan_event_kind:=""
var _lan_event_at:=-INF

static var _icons := {}


func build(at: Vector3, main_, regional_kind := "") -> PowerUp:
	main = main_
	position = at
	spot = at
	lan_origin = at
	base_y = at.y
	fixed_kind = regional_kind
	if fixed_kind.is_empty():
		add_to_group("powerup")
	var col := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.6
	col.shape = s; col.position.y = 0.4
	add_child(col)
	orb = Node3D.new()
	add_child(orb)
	berry = JuiGrove.berry_model(0.42)
	berry.position.y = 0.05
	orb.add_child(berry)
	shimmer = CPUParticles3D.new()                                      # a bad one shimmers, just a little
	shimmer.amount = 10; shimmer.lifetime = 1.4
	shimmer.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; shimmer.emission_sphere_radius = 0.25
	shimmer.gravity = Vector3(0, 0.4, 0); shimmer.initial_velocity_max = 0.2
	var q := QuadMesh.new(); q.size = Vector2(0.06, 0.06)
	var qm := StandardMaterial3D.new(); qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; qm.albedo_color = Color(0.75, 0.35, 1.0)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q.material = qm
	shimmer.mesh = q
	shimmer.position.y = 0.2
	orb.add_child(shimmer)
	icon = Sprite3D.new()
	icon.visible = false
	add_child(icon)
	body_entered.connect(_on_body)
	_pick_kind()
	return self


func bad() -> bool:
	return kind != ""


func _pick_kind() -> void:
	kind = fixed_kind
	if kind.is_empty() and randf()<BAD_CHANCE:
		var choices := Powers.KINDS.size()
		var roll := randi_range(0,choices if SPICY.available(main) else choices-1)
		kind="spicy" if roll==choices else Powers.KINDS[roll]
	_look()


func _check_session() -> void:
	if lan_replica:return
	if kind=="spicy" and fixed_kind.is_empty() and not SPICY.available(main):
		kind=Powers.KINDS.pick_random()
		_look()


## Refresh both berry and sparks when a previous pickup respawns.
func _spark_color() -> void:
	shimmer.mesh.material.albedo_color=Color("ff922f") if kind=="spicy" else Color(.75,.35,1.)


## Timed powers shimmer purple. The aimed seed has a warm orange tell.
func _look() -> void:
	shimmer.emitting = bad()
	var tint := Color(0.55, 0.35, 0.75) if bad() else Color(1, 1, 1)
	_spark_color()
	_tint(berry, Color("ff522e") if kind=="spicy" else tint)


func _tint(n: Node, c: Color) -> void:
	if n is GeometryInstance3D:
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			for i in mi.get_surface_override_material_count():
				var m = mi.get_active_material(i)
				if m is BaseMaterial3D:
					var mm: BaseMaterial3D = m.duplicate() if mi.get_surface_override_material(i) == null else m
					mm.albedo_color = c
					mi.set_surface_override_material(i, mm)
	for ch in n.get_children():
		_tint(ch, c)


func _physics_process(_dt:float)->void:
	if not _settle_pending:return
	_settle_pending=false
	if lan_replica or (is_instance_valid(main) and main.guest) or not visible or falling<1.0:return
	_finish_landing()

func _process(dt: float) -> void:
	if lan_replica:
		if _lan_goal.is_finite():
			global_position=global_position.lerp(_lan_goal,minf(1.,dt*15.)) if _lan_falling else _lan_goal
		return
	if is_instance_valid(main) and main.guest:
		# Initial scene copies cannot respawn/eat while awaiting host rows.
		if monitoring:set_deferred("monitoring",false)
		visible=false
		return
	_check_session()
	t += dt
	if falling >= 0.0:
		if not _settle_pending:_tumble(dt)
		return
	if not visible:
		if t > gone_until:
			blow_in()
		return
	orb.rotation.y += dt * 0.3
	berry.position.y = 0.05 + absf(sin(t * 1.3)) * 0.0                # (it just lies there; it's a berry)
	if bad():
		berry.scale = berry.scale.lerp(Vector3.ONE * 0.42 * (1.0 + sin(t * 5.0) * 0.04), 0.5)


## Shaken off a bush (the one nearest, if there's one about) or blown in from up the mountain, and down it
## comes, tumbling on the wind, to [where] (or back where it lay before).
func blow_in(where = null) -> void:
	_settle_pending=false
	_pick_kind()
	if where != null:
		spot = where
	var grove = main.level.jui if main and main.level and "jui" in main.level else null
	var wind := Vector3(1, 0, 0.3).normalized()
	fall_from = spot + Vector3(0, 9.0, 0) - wind * 8.0
	if grove:
		wind = grove.wind_at(spot)
		if not grove_id.is_empty():grove_wind=Wind.at(spot)
		var nb: Array = grove.nearest(spot, grove_id if not grove_id.is_empty() else "legacy")
		if nb[0] != null and nb[1] < 14.0:
			fall_from = nb[0] + Vector3(0, JuiGrove.HEIGHT * 0.8, 0)
			grove.gust(nb[0])
		else:
			fall_from = spot + Vector3(0, 9.0, 0) - wind * 8.0
	falling = 0.0
	visible = true
	if not grove_id.is_empty():set_deferred("monitoring",false)
	global_position = fall_from


func _tumble(dt: float) -> void:
	falling += dt / FALL
	var k := minf(falling, 1.0)
	var arc := fall_from.lerp(spot, k)
	arc.y += sin(k * PI) * 1.5 * (1.0 - k)                                # lifted on the gust, then drops
	arc += Vector3(sin(k * 9.0), 0, cos(k * 7.0)) * 0.4 * (1.0 - k)
	if not grove_id.is_empty():arc+=grove_wind.limit_length(2.2)*sin(PI*k)*.35      # local gust flutter
	global_position = arc
	orb.rotation = Vector3(k * 11.0, k * 7.0, 0)
	if falling >= 1.0:
		if _threaded_landing and fixed_kind.is_empty() and grove_id.is_empty() and not Engine.is_in_physics_frame():
			# Keep the berry unavailable until its actual floor ray runs.
			_settle_pending=true
			return
		_finish_landing()

func _finish_landing()->void:
	falling = -1.0
	orb.rotation = Vector3.ZERO
	if fixed_kind.is_empty() and grove_id.is_empty():
		_settle()
	else:
		global_position = spot # Reuse measured shelf, never snap to a roof above it.
	set_deferred("monitoring", true)


## Down onto whatever's under it.
func _settle() -> void:
	var w := get_world_3d()
	if w:
		var q := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 4.0, spot + Vector3.DOWN * 6.0, 1)
		var hit := w.direct_space_state.intersect_ray(q)
		if hit:
			spot.y = hit.position.y
	global_position = spot
	base_y = spot.y


## For tests (and a start already lying about): here, now, no tumble.
func drop_here(at: Vector3, kind_ := "") -> void:
	_settle_pending=false
	spot = at
	falling = -1.0
	kind = kind_
	_look()
	visible = true
	global_position = at
	base_y = at.y
	set_deferred("monitoring", true)


func _on_body(b: Node) -> void:
	if falling >= 0.0:
		return
	if b is Pet or b is Npc:
		take(b)


## Officer Brock takes it off the ground (and eats it): it does nothing to him, and it's gone a while.
var confiscated := 0
func confiscate(who: Node3D) -> void:
	if lan_replica or (is_instance_valid(main) and main.guest):return
	if not grove_id.is_empty() and (not is_instance_valid(main) or main.guest or not main.is_playing()):return
	if not visible or falling >= 0.0:
		return
	if kind=="spicy":return
	confiscated += 1
	_record_lan_consume(who,"confiscate")
	if who is Npc and who.role == "cop":
		who.confiscated += 1
		who.play_act()
		who.say(Folk.pick(Folk.COP_BERRY))
		who.chew(true)
	visible = false
	set_deferred("monitoring", false)
	gone_until = t + RESPAWN


func take(who: Node3D) -> void:
	if lan_replica or (is_instance_valid(main) and main.guest) or not is_instance_valid(who):return
	if who is Pet and (who.puppet or who.roster_dormant or who.fainted or who.death_active):return
	if who is Npc and who.puppet:return
	if not grove_id.is_empty() and (not is_instance_valid(main) or main.guest or not main.is_playing()):return
	if not fixed_kind.is_empty() and (not who is Pet or not who.controlled or who.puppet):
		return
	if not visible or falling >= 0.0:
		return
	if bad() and who.has_node("SpicyJui"):return
	if who is Npc and (who.hidden_for_player or who.power != ""):
		return
	if who is Npc and who.role in ["cop", "yak"]:                   # (no powers for the Honey Patrol)
		if who.role == "cop":
			confiscate(who)
		return
	if who is Pet and who.power != "" and who.power == kind:
		return
	if who is Pet and not bad() and Game.wallet_owner(who)==0:return
	# A current anti-job can collect an actual plain regional berry as
	# cargo instead of eating it. The ordinary native pickup remains the
	# only path and no extra berry/power is minted.
	if who is Pet and not bad() and not grove_id.is_empty() and is_instance_valid(main) and is_instance_valid(main.get("quests")) and main.quests.anti.collect_berry(who,self):
		_mark_perimeter_pickup(who)
		taken+=1
		_record_lan_consume(who,"plain")
		visible=false;set_deferred("monitoring",false);gone_until=t+RESPAWN
		return
	# Store exactly one from the real consumed physical pickup, not an
	# extra drop nor the BAD/fixed wild power. Full pouch leaves it on the ground.
	if who is Pet and not bad():
		var slot:=Game.wallet_owner(who)
		if not Game.jui_conversions.store_berry(slot):return
		_mark_perimeter_pickup(who)
		taken+=1
		eaten_plain+=1 # historical native pickup counter retained for QA
		_record_lan_consume(who,"stored")
		visible=false;set_deferred("monitoring",false);gone_until=t+RESPAWN
		Sfx.play("pop",global_position,0.,.8,.3)
		Anime.emote(who,"hearts",1.)
		return
	# No remaining refusal after the owning view and actor accept the shot.
	if kind=="spicy" and (not who is Pet or not SPICY.start(who,main)):return
	_mark_perimeter_pickup(who)
	taken += 1
	_record_lan_consume(who,kind if bad() else "plain")
	visible = false
	set_deferred("monitoring", false)
	gone_until = t + RESPAWN
	if who is Pet:
		Sfx.play("pop", global_position, 0.0, 0.8, 0.3)
	if kind=="spicy":return
	who.chew(true)
	if bad():
		if who is Pet and who.speech:
			who.speech.say(["Ugh. BAD jui jui...", "That tasted... funny.", "Uh oh. Bad one."][randi() % 3])
		Powers.grant(who, kind, main)
		if who is Pet:
			if not Narrator.tell(self, "badjui", who):                 # (that, the first time; then a word on each power)
				Narrator.tell(self, "power_" + kind, who)
	else:
		eaten_plain += 1
		Anime.emote(who, "hearts", 1.0)
		if who is Pet and who.speech and randf() < 0.5:
			who.speech.say(["Mmm, jui jui!", "*munch* Just a berry.", "Juicy."][randi() % 3])


func _mark_perimeter_pickup(who:Node3D)->void:
	if who is Pet and who.has_meta("perimeter_drill_token"):who.set_meta("perimeter_drill_violation",true)


## The picture on the bauble: a honey drop, a boxing glove, or a big up-arrow, on a coloured disc.
static func icon_texture(k: String) -> Texture2D:
	if _icons.has(k):
		return _icons[k]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var bg: Color = Color("ff5522") if k=="spicy" else Powers.COLOR[k]
	for y in n:
		for x in n:
			var p := Vector2(x - 31.5, y - 31.5)
			var r := p.length()
			var c := Color(0, 0, 0, 0)
			if r < 31.0:
				c = bg.lerp(Color(1, 1, 1), clampf(1.0 - r / 31.0, 0.0, 1.0) * 0.5)          # a glowing disc
				c.a = 0.95
			if r >= 27.5 and r < 31.0:
				c = Color(1, 1, 1, 0.95)
			var ink := false
			match k:
				"spicy":
					ink = Vector2(p.x*.72,p.y).length()<9. or (absf(p.y)<2. and p.x<0. and p.x>-23.)
				"honey":                                       # a fat drop
					var q := Vector2(p.x, p.y - 4.0)
					ink = q.length() < 13.0 or (p.y < -4.0 and absf(p.x) < (p.y + 26.0) * 0.55)
				"gloves":                                      # a glove: a round fist and a cuff
					ink = Vector2(p.x + 2, p.y - 2).length() < 13.0 or (absf(p.x - 12.0) < 5.0 and absf(p.y + 1.0) < 7.0) \
						or (absf(p.x + 2.0) < 10.0 and p.y > 10.0 and p.y < 20.0)
				"giant":                                       # a big up-arrow
					ink = (absf(p.x) < 6.0 and p.y > -6.0 and p.y < 20.0) or (p.y <= -6.0 and p.y > -22.0 and absf(p.x) < (p.y + 22.0) * 1.0)
			if ink and r < 27.5:
				c = Color(0.18, 0.1, 0.05) if k != "gloves" else Color(0.98, 0.98, 0.98)
			img.set_pixel(x, y, c)
	_icons[k] = ImageTexture.create_from_image(img)
	return _icons[k]

func _record_lan_consume(who:Node3D,k:String)->void:
	if not (who is Pet or who is Npc):return
	_lan_event=Time.get_ticks_usec()
	_lan_eater=who.char_name
	_lan_event_kind=k
	_lan_event_at=t

func lan_key()->String:
	if not grove_id.is_empty():return "grove:"+grove_id
	if not fixed_kind.is_empty():return "fixed:"+String(name)
	return "legacy:%d:%d:%d"%[roundi(lan_origin.x*100.),roundi(lan_origin.y*100.),roundi(lan_origin.z*100.)]

func lan_row()->Array:
	_check_session()
	var recent:=_lan_event>0 and t-_lan_event_at<=1.0
	if not visible and not recent:return []
	return ["p",lan_key(),global_position,kind,fixed_kind,icon.visible,orb.rotation,berry.scale,visible,falling>=0.,
		_lan_event if recent else 0,_lan_eater if recent else "",_lan_event_kind if recent else ""]

# Original visual model and icon; remove every physics source, group and
# registration. The caller never inserts this presentation into main.powerups.
func make_lan_replica()->void:
	lan_replica=true
	monitoring=false;monitorable=false;collision_layer=0;collision_mask=0
	if is_in_group("powerup"):remove_from_group("powerup")
	for n in get_children():
		if n is CollisionShape3D:n.free()
	shimmer.emitting=false

func apply_lan_row(row:Array,first:bool)->void:
	if not lan_replica:return
	_lan_goal=row[2];_lan_falling=row[9]
	if first or not _lan_falling or global_position.distance_to(_lan_goal)>3.:global_position=_lan_goal
	if kind!=row[3]:kind=row[3];_look()
	fixed_kind=row[4]
	icon.visible=row[5]
	if icon.visible and not fixed_kind.is_empty() and icon.texture==null:
		icon.texture=icon_texture(fixed_kind);icon.pixel_size=.007;icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED;icon.position=Vector3.UP*.92
	orb.rotation=row[6];berry.scale=row[7];visible=row[8]
	shimmer.emitting=visible and bad()
