extends Control
## Pure seat-local presentation. The authoritative award and save happen before
## this is called; this node never mutates inventory, time, input or a camera.
const DECK := preload("res://assets/ui/tarot/deck.gd")
const LIFE := 4.35
const NODE_NAME := "TarotRewardPopup"
var card_id := -999
var card_title := ""
var face: Texture2D
var back: Texture2D
var elapsed := 0.0

## Main.Player.view is the *logical* seat rectangle, not the shared world
## viewport. Remote seats' popups belong on their own device, not the host.
static func show_for(main: Node, slot: int, card: int) -> bool:
	if not is_instance_valid(main) or slot < 1 or not main.has_method("player"):return false
	var pl = main.player(slot)
	if pl == null or pl.remote or pl.leaving or not is_instance_valid(pl.view):return false
	var view: Control = pl.view
	if not view.is_inside_tree() or view.is_queued_for_deletion() or not view.is_visible_in_tree():return false
	if view.get_node_or_null(NODE_NAME) != null:return false
	var def: Dictionary = {}
	for entry in DECK.CARDS:
		if entry.id == card:
			def = entry
			break
	if def.is_empty():return false
	var face_tex := load(def.face) as Texture2D
	var back_tex := load(DECK.BACK_PATH) as Texture2D
	if face_tex == null or back_tex == null:return false
	var panel = load("res://scripts/tarot_reward_popup.gd").new()
	panel.name = NODE_NAME
	panel.card_id = card
	panel.card_title = def.title
	panel.face = face_tex
	panel.back = back_tex
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.focus_mode = Control.FOCUS_NONE
	panel.clip_contents = true
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	view.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return true

func _ready() -> void:
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= LIFE:
		queue_free()
		return
	queue_redraw()

func _gradient_wedge(center: Vector2, angle: float, width: float, ri: float, ro: float, color: Color) -> void:
	var a := Vector2.from_angle(angle-width)
	var b := Vector2.from_angle(angle+width)
	var fade := Color(color,0.0)
	draw_polygon(PackedVector2Array([center+a*ri,center+b*ri,center+b*ro,center+a*ro]),
		PackedColorArray([color,color,fade,fade]))

func _halo(center: Vector2, r: float, strength: float) -> void:
	# Soft concentric diffuse bloom, independent of world glow/postprocessing.
	for i in range(24,0,-1):
		var s := float(i)/24.0
		draw_circle(center,r*s,Color(0.99,0.66,0.25,0.013*strength*(1.0-s)+0.002*strength),true,-1.0,true)
	for i in range(16):
		var a := TAU*float(i)/16.0+elapsed*.11
		var flicker := .75+.25*sin(elapsed*2.4+i*2.1)
		_gradient_wedge(center,a,.075+r*.00003,r*.19,r*(.93+.07*cos(i*2.8)),
			Color(1.0,.73,.30,.21*strength*flicker))
		_gradient_wedge(center,a,.018,r*.21,r*.92,Color(1.0,.92,.61,.32*strength*flicker))
	draw_arc(center,r*.68,0.0,TAU,80,Color(.99,.74,.38,.42*strength),1.2,true)
	draw_arc(center,r*.63,0.0,TAU,80,Color(.99,.80,.48,.19*strength),1.0,true)
	for i in range(12):
		var a := TAU*float(i)/12.0-elapsed*.135
		var p := center + Vector2.from_angle(a)*r*(.77+.07*sin(i*5.3))
		var sz := maxf(1.0,r*.021)*(.55+.45*pow(.5+.5*sin(elapsed*4.0+i*1.7),2))
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-sz),p+Vector2(sz*.4,0),
			p+Vector2(0,sz),p+Vector2(-sz*.4,0)]),Color(1.0,.94,.69,.75*strength))

func _card_polygon(mid: Vector2, rect: Vector2, angle: float, tilt: float) -> PackedVector2Array:
	# Perspective foreshortening around the vertical axis; positive screen
	# winding for both sides prevents mirrored lettering after each flip.
	var w := rect.x*.5*maxf(.022,absf(cos(angle)))
	var h := rect.y*.5
	var skew := sin(angle)*.12
	var points := PackedVector2Array([Vector2(-w,-h*(1.0-skew)),Vector2(w,-h*(1.0+skew)),
		Vector2(w,h*(1.0+skew)),Vector2(-w,h*(1.0-skew))])
	for i in range(4):points[i]=mid+points[i].rotated(tilt)
	return points

func _uv_to_card(quad: PackedVector2Array, uv: Vector2) -> Vector2:
	return quad[0].lerp(quad[1],uv.x).lerp(quad[3].lerp(quad[2],uv.x),uv.y)

## Clip a diagonal moving band to UV card bounds rather than spill onto scene.
func _clip_band(points: PackedVector2Array, threshold: float, keep_above: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i+1)%points.size()]
		var da := a.x+a.y*.50-threshold
		var db := b.x+b.y*.50-threshold
		var ia := da>=0.0 if keep_above else da<=0.0
		var ib := db>=0.0 if keep_above else db<=0.0
		if ia:out.append(a)
		if ia != ib:out.append(a.lerp(b,da/(da-db)))
	return out

func _shine(quad: PackedVector2Array, location: float, alpha: float) -> void:
	var bounds := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	for i in range(9):
		var offset := (float(i)-4.0)*.026
		var uv := _clip_band(_clip_band(bounds,location+offset-.013,true),location+offset+.013,false)
		if uv.size()<3:continue
		for k in range(uv.size()):uv[k]=_uv_to_card(quad,uv[k])
		draw_colored_polygon(uv,Color(1.0,.96,.78,alpha*(1.0-absf(float(i)-4.0)/5.0)))

func _caption(label: String, x: float, y: float, font_size: int, max_width: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	if width>max_width:font_size=maxi(6,int(font_size*max_width/width))
	width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var p := Vector2(x-width*.5,y)
	draw_string_outline(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color(.09,.035,.025,color.a*.96))
	draw_string(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _draw() -> void:
	if face == null or back == null or size.x<20.0 or size.y<20.0:return
	var min_dim := minf(size.x,size.y)
	var reveal := smoothstep(0.0,.42,elapsed)
	var fade := 1.0-smoothstep(3.65,LIFE,elapsed)
	var opacity := reveal*fade
	var settle := smoothstep(.23,1.37,elapsed)
	var angle := PI+TAU*1.5*settle
	# Start on back, make one and a half rotations, settle facing front.
	var angle_final := TAU*2.0
	if elapsed>=1.37:angle=angle_final+sin((elapsed-1.37)*2.4)*.055*(1.0-smoothstep(2.9,3.75,elapsed))
	var tilt := (-.15+.15*settle)+sin(elapsed*2.5)*.014
	var mid := size*.5+Vector2(0.0,-min_dim*.042 + (1.0-reveal)*min_dim*.08+sin(elapsed*2.3)*min_dim*.009)
	var r := min_dim*.425
	_halo(mid,r,opacity)
	var h := min_dim*.59*(.74+.26*reveal)
	var card_size := Vector2(h*float(face.get_width())/face.get_height(),h)
	var poly := _card_polygon(mid,card_size,angle,tilt)
	var shadow := PackedVector2Array()
	for p in poly:shadow.append(p+Vector2(0,min_dim*.015))
	draw_colored_polygon(shadow,Color(.08,.025,.015,.44*opacity))
	var texture := face if cos(angle)>=0.0 else back
	draw_polygon(poly,PackedColorArray([Color(1,1,1,opacity)]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),texture)
	var rim := poly.duplicate(); rim.append(poly[0])
	draw_polyline(rim,Color(1.0,.83,.42,.92*opacity),maxf(1.0,min_dim*.003),true)
	if elapsed>=1.18:
		var sweep := -0.24+fposmod(elapsed-1.18,1.85)/1.85*2.04
		_shine(poly,sweep,.32*opacity)
	var caption_alpha := opacity*smoothstep(.70,1.45,elapsed)
	_caption("TAROT  •  %02d  •  ACQUIRED" % card_id,mid.x,mid.y+h*.5+min_dim*.050,maxi(9,int(min_dim*.034)),min_dim*.81,Color(1.0,.84,.49,caption_alpha))
	_caption(card_title,mid.x,mid.y+h*.5+min_dim*.099,maxi(10,int(min_dim*.047)),min_dim*.81,Color(1.0,.96,.84,caption_alpha))
