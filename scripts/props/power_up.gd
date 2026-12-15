extends Area3D
class_name PowerUp
## A power-up: a glowing bauble with a picture of what it does, spinning over the snow. Whoever touches it
## (a player or anyone in town) gets the power; a new one turns up here a while later.

const RESPAWN := 25.0
var kind := "honey"
var orb: Node3D
var icon: Sprite3D
var t := 0.0
var base_y := 0.0
var gone_until := 0.0
var taken := 0
var main

static var _icons := {}


func build(at: Vector3, main_) -> PowerUp:
	main = main_
	position = at
	base_y = at.y
	add_to_group("powerup")
	var col := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.6
	col.shape = s; col.position.y = 0.7
	add_child(col)
	orb = Node3D.new()
	add_child(orb)
	icon = Sprite3D.new()
	icon.pixel_size = 0.012
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.shaded = false
	icon.position.y = 0.7
	orb.add_child(icon)
	body_entered.connect(_on_body)
	_pick_kind()
	return self


func _pick_kind() -> void:
	kind = Powers.KINDS[randi() % Powers.KINDS.size()]
	icon.texture = icon_texture(kind)
	icon.modulate = Color(1, 1, 1)


func _process(dt: float) -> void:
	t += dt
	if not visible:
		if t > gone_until:
			_pick_kind()
			visible = true
			set_deferred("monitoring", true)
		return
	orb.position.y = sin(t * 2.4) * 0.15
	icon.scale = Vector3.ONE * (1.0 + sin(t * 6.0) * 0.06)


func _on_body(b: Node) -> void:
	if b is Pet or b is Npc:
		take(b)


func take(who: Node3D) -> void:
	if not visible:
		return
	if who is Npc and (who.hidden_for_player or who.power != ""):
		return
	if who is Pet and who.power != "" and who.power == kind:
		return
	taken += 1
	visible = false
	set_deferred("monitoring", false)
	gone_until = t + RESPAWN
	if who is Pet:
		Sfx.play("pop", global_position, 0.0, 0.8, 0.3)
	Powers.grant(who, kind, main)


## The picture on the bauble: a honey drop, a boxing glove, or a big up-arrow, on a coloured disc.
static func icon_texture(k: String) -> Texture2D:
	if _icons.has(k):
		return _icons[k]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var bg: Color = Powers.COLOR[k]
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
