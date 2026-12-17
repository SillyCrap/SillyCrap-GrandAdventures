extends Control
class_name WantedPoster
## A cartoon WANTED poster for one of the cast: torn parchment, the character themselves turning about in
## the picture (their real 3D model), what they're wanted for, a silly reward, and a stamp that slams on.
## The whole thing sways gently on its nail.

## [name, model, header, crime, about, reward, stamp]
const CAST := [
	["Stiffles", "stiffles", "WANTED", "Head-butting a boulder. Twice. On purpose.",
		"Goat. Wears a bell so you can hear him coming, which doesn't help. Charges first, thinks never.", "500 gold nuggets", "DEAD OR ALIVE"],
	["Larry", "larry", "WANTED", "Indecent gliding (fart-powered).",
		"Llama. Fastest butt on the mountain: scoots under anything. Spits when cornered.", "450 gold nuggets", "FAST OR FASTER"],
	["Carl", "folk/carl", "WANTED", "Excessive winking.",
		"Cow. Moisturises daily. Only has time for Stiffles and Larry. Everyone else can talk to the tail.", "300 gold nuggets", "TOO FABULOUS"],
	["Belton", "folk/belton", "WANTED", "Assault with a friendly fist.",
		"Bull. Punches chicks off his friends, very politely. The only one in town who actually helps.", "Please don't. He's nice.", "GOOD BOY"],
	["Alf", "folk/alf", "WANTED", "Playing guitar upside down in a public place.",
		"Llama. Whistles everywhere. Found some 'herbs' on the farm. When he plays, the whole town stops to listen.", "420 gold nuggets", "FAR OUT"],
	["Casey", "folk/casey", "WANTED", "Drunk in charge of hooves.",
		"Horse. Always after a drink. Says it's the mountain that's wobbly. *hic*", "One (1) drink", "HIC OR ALIVE"],
	["Cheeks", "folk/cheeks", "WANTED", "Running an illegal chick racket.",
		"Lead chicken. Shouts orders through a megaphone. On his word, ten chicks will peck your ankles.", "999 gold nuggets", "MOST WANTED"],
	["Gomez", "folk/gomez", "WANTED", "Loitering near a barrel fire.",
		"Hobo pup in a trench coat. Used to be a sled dog. Don't ask. Spare a nugget?", "3 gold nuggets (he'll take 2)", "SPARE CHANGE?"],
	["Walter", "folk/walter", "WANTED", "Flying without a licence.",
		"Penguin. Insists he can fly. He can, actually. Leads a waddle of penguins round the plaza.", "200 gold nuggets", "GROUNDED"],
	["Granny Ram", "folk/ram", "WANTED", "Absolutely nothing. Ever. She's lovely.",
		"Elderly ram. Walks very slowly. Listens to her wind chime. The snow used to be deeper, you know.", "A nice cup of tea", "BLESS HER"],
	["Rusty", "folk/rat", "WANTED", "Unauthorised cheese breaks.",
		"Rat. Carries crates up and down all day. Union rep. Break's in five. Five hours.", "75 gold nuggets", "ON STRIKE"],
	["Pip", "folk/ratkid", "WANTED", "Tag. You're it.",
		"Rat kid. Jump-rope champion. Will run up, tag you and vanish giggling. Can't be caught.", "A lollipop", "CAN'T CATCH ME"],
	["Asshole Ralph", "folk/ralph", "WANTED", "Rude gestures. Constantly.",
		"Frog. Flips everybody off and laughs about it. Will come over specially to do it to you.", "666 gold nuggets", "HEH HEH HEH"],
	["Medusa", "folk/medusa", "WANTED", "Selling weather without a permit.",
		"Snake lady. Stays indoors in her shrine on the terrace. Give her three gold and she'll change the sky.", "Paid in gold, darling", "DON'T LOOK"],
	["The Bear", "folk/bear", "WANTED", "Stealing ALL the honey.",
		"Boss bear. Bare knuckles. Currently asleep in his cave. Do NOT poke the bear.", "10,000 gold nuggets", "ASLEEP OR AWAKE"],
	["Queen Bee", "folk/queenbee", "MISSING", "Her honey. All of it.",
		"Tiny. Royal. Very upset. Get her honey back from the bear and she'll be ever so happy.", "Her eternal gratitude", "PLEASE HELP"],
]

var index := 0
var t := 0.0
var paper: Panel
var portrait: SubViewport
var portrait_view: SubViewportContainer
var turntable: Node3D
var stamp: Label
var labels := {}

var _sheet_tween: Tween
var _stamp_tween: Tween
var _fold: Polygon2D
var _transitioning := false
var _departing := false

static var _paper_tex: Texture2D


func build(i: int) -> WantedPoster:
	index = i
	var e: Array = CAST[i]
	custom_minimum_size = Vector2(440, 620)
	size = custom_minimum_size
	pivot_offset = Vector2(220, 0)                                # it hangs from a nail at the top
	paper = Panel.new()
	var sb := StyleBoxTexture.new(); sb.texture = paper_texture()
	paper.add_theme_stylebox_override("panel", sb)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 34; col.offset_right = -34; col.offset_top = 22; col.offset_bottom = -26
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	labels.header = _text(e[2], 72, Color(0.35, 0.12, 0.06), col)
	labels.header.add_theme_constant_override("outline_size", 4)
	labels.header.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.05))
	# the picture: their real model, turning about, in its own little world
	portrait_view = SubViewportContainer.new()
	portrait_view.stretch = true
	portrait_view.custom_minimum_size = Vector2(0, 220)
	col.add_child(portrait_view)
	portrait = SubViewport.new()
	portrait.own_world_3d = true
	portrait.transparent_bg = true
	portrait_view.add_child(portrait)
	_stage(e[1])
	labels.name = _text(e[0].to_upper(), 40, Color(0.18, 0.09, 0.04), col)
	labels.crime = _text("for: " + e[3], 21, Color(0.4, 0.1, 0.05), col)
	labels.about = _text(e[4], 18, Color(0.22, 0.14, 0.08), col)
	labels.about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	labels.crime.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new(); gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	labels.reward = _text("REWARD:  " + e[5], 24, Color(0.35, 0.12, 0.06), col)
	labels.reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stamp = Label.new()
	stamp.text = e[6]
	stamp.add_theme_font_size_override("font_size", 34)
	stamp.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1, 0.85))
	stamp.add_theme_color_override("font_outline_color", Color(0.8, 0.1, 0.1, 0.85))
	stamp.add_theme_constant_override("outline_size", 2)
	stamp.position = Vector2(70, 196)
	stamp.rotation = -0.2
	add_child(stamp)
	_fold = Polygon2D.new()
	_fold.color = Color(1.0, 0.88, 0.63, 0.0)
	add_child(_fold)
	return self


func _text(s: String, px: int, c: Color, into: Control) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	into.add_child(l)
	return l


## The character on a little turntable with a key light, a rim light and a camera.
func _stage(model: String) -> void:
	turntable = Node3D.new()
	portrait.add_child(turntable)
	var path := "res://assets/models/%s.glb" % model
	if ResourceLoader.exists(path):
		var m: Node3D = (load(path) as PackedScene).instantiate()
		Anime.toonify(m)
		turntable.add_child(m)
		var bb := _bounds(m, Transform3D())                            # fit them to 1 m, feet at 0
		var h := maxf(bb.size.y, 0.01)
		m.scale = Vector3.ONE / h
		m.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) / h
		var ap := _find_anim(m)                                       # Stiffles and Larry: idling
		if ap:
			for a in ["idle", "Idle", "stand"]:
				if ap.has_animation(a):
					ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
					ap.play(a); break
	var cam := Camera3D.new()
	cam.fov = 30
	portrait.add_child(cam)
	var at := Vector3(0, 0.62, 2.35)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.5, 0) - at), at)   # (not in the tree yet: no look_at)
	var key := DirectionalLight3D.new(); key.rotation = Vector3(-0.6, 0.5, 0); key.light_energy = 1.4
	portrait.add_child(key)
	var rim := DirectionalLight3D.new(); rim.rotation = Vector3(-0.3, PI * 0.9, 0); rim.light_energy = 0.8
	rim.light_color = Color(1.0, 0.85, 0.6)
	portrait.add_child(rim)
	var env := Environment.new(); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.72, 0.6); env.ambient_light_energy = 0.7
	env.background_mode = Environment.BG_CLEAR_COLOR
	var we := WorldEnvironment.new(); we.environment = env
	portrait.add_child(we)


func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[n, xf]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var node: Node = it[0]; var x: Transform3D = it[1]
		if node is Node3D:
			x = x * (node as Node3D).transform if node != n else x
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var b: AABB = x * (node as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for c in node.get_children():
			stack.append([c, x])
	return out


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


## A sheet pinned to the board, or a page turned from the left/right.
func animate_in(direction: int, settled: Vector2) -> void:
	if _departing:
		return
	_cancel_motion()
	var side := float(signi(direction))
	var unfolding := direction == 0
	_transitioning = true
	t = 0.0
	pivot_offset = Vector2(size.x * 0.5, 0.0 if unfolding else size.y * 0.44)
	position = settled + Vector2(side * 48.0, -19.0 if unfolding else 8.0)
	rotation = -0.07 if unfolding else side * 0.12
	scale = Vector2(0.98, 0.65) if unfolding else Vector2(0.62, 0.97)
	modulate.a = 0.0
	_pose_fold(1.0, side if not unfolding else 1.0)
	_sheet_tween = create_tween()
	_sheet_tween.set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sheet_tween.tween_property(self, "position", settled, 0.24)
	_sheet_tween.tween_property(self, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_BACK)
	_sheet_tween.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK)
	_sheet_tween.tween_property(self, "modulate:a", 1.0, 0.11)
	_sheet_tween.tween_method(_pose_fold.bind(side if not unfolding else 1.0), 1.0, 0.0, 0.22)
	_sheet_tween.chain().tween_callback(func():
		pivot_offset = Vector2(size.x * 0.5, 0.0)
		t = 0.0
		_transitioning = false
	)
	show_up()


## Hold no more than the current portrait and one outgoing paper.
func animate_out(direction: int) -> void:
	if _departing:
		return
	for sibling in get_parent().get_children():
		var old := sibling as WantedPoster
		if old != null and old != self and old._departing:
			old.hide()
			old.queue_free()
	_cancel_motion()
	_departing = true
	_transitioning = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(portrait):
		portrait.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var side := float(signi(direction)) if direction != 0 else 1.0
	_sheet_tween = create_tween()
	_sheet_tween.set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_sheet_tween.tween_property(self, "position", position + Vector2(-side * 62.0, 17.0), 0.19)
	_sheet_tween.tween_property(self, "rotation", -side * 0.16, 0.19)
	_sheet_tween.tween_property(self, "scale", Vector2(0.53, 0.92), 0.19)
	_sheet_tween.tween_property(self, "modulate:a", 0.0, 0.19)
	_sheet_tween.tween_method(_pose_fold.bind(-side), 0.0, 1.0, 0.16)
	_sheet_tween.chain().tween_callback(queue_free)


func _cancel_motion() -> void:
	if _sheet_tween:
		_sheet_tween.kill()
	if _stamp_tween:
		_stamp_tween.kill()


## A warm flash on the turned-up corner, hidden once the sheet lies flat.
func _pose_fold(amount: float, side: float) -> void:
	var edge := size.x - 9.0 if side > 0.0 else 9.0
	var tip := Vector2(edge, size.y - 10.0)
	_fold.polygon = PackedVector2Array([
		tip + Vector2(-side * 62.0, 0.0) * amount,
		tip + Vector2(-side * 20.0, -12.0) * amount,
		tip + Vector2(0.0, -48.0) * amount,
		tip,
	])
	_fold.color.a = amount * 0.56


## Up on the board: the stamp slams on, the picture comes to life.
func show_up() -> void:
	if _stamp_tween:
		_stamp_tween.kill()
	stamp.scale = Vector2(2.4, 2.4)
	stamp.modulate.a = 0.0
	stamp.pivot_offset = stamp.size * 0.5
	_stamp_tween = create_tween()
	_stamp_tween.tween_interval(0.14)
	_stamp_tween.tween_property(stamp, "modulate:a", 1.0, 0.045)
	_stamp_tween.parallel().tween_property(stamp, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var menu: Node = get_parent()
	while menu and not menu.has_method("_ui_sound"):
		menu = menu.get_parent()
	if menu:
		_stamp_tween.tween_callback(func(): menu._ui_sound("thud", -6.0, 1.3))


func _process(dt: float) -> void:
	t += dt
	if not _transitioning:
		rotation = sin(t * 1.3) * 0.025                            # swaying on its nail
	if turntable:
		turntable.rotation.y = sin(t * 0.7) * 0.9                    # turning to show off their good side
		turntable.position.y = absf(sin(t * 2.2)) * 0.03            # a little bounce
	if labels.has("header"):
		labels.header.scale = Vector2.ONE * (1.0 + sin(t * 3.0) * 0.015)
		labels.header.pivot_offset = labels.header.size * 0.5


## Old parchment: warm, blotchy, darker at the edges.
static func paper_texture() -> Texture2D:
	if _paper_tex == null:
		var w := 220; var h := 310
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new(); noise.frequency = 0.03
		var fine := FastNoiseLite.new(); fine.frequency = 0.25
		for y in h:
			for x in w:
				var edge := minf(minf(x, w - 1 - x), minf(y, h - 1 - y)) / 22.0
				var torn := (noise.get_noise_2d(x * 3.0, y * 3.0) * 0.5 + 0.5) * 5.0
				if minf(minf(x, w - 1 - x), minf(y, h - 1 - y)) < torn:
					img.set_pixel(x, y, Color(0, 0, 0, 0)); continue
				var blot := noise.get_noise_2d(x, y) * 0.5 + 0.5
				var c := Color(0.93, 0.82, 0.6).lerp(Color(0.78, 0.6, 0.38), blot * 0.5 + (1.0 - clampf(edge, 0.0, 1.0)) * 0.45)
				c = c.darkened(fine.get_noise_2d(x, y) * 0.06)
				img.set_pixel(x, y, c)
		_paper_tex = ImageTexture.create_from_image(img)
	return _paper_tex
