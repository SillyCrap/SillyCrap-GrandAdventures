extends Control
## Pure seat-local presentation. The authoritative award and save happen before
## this is called; this node never mutates inventory, time, input or a camera.
const DECK := preload("res://assets/ui/tarot/deck.gd")
const DROP := preload("res://scripts/visual/tarot_ascension.gd").REVEAL
const LIFE := DROP+4.65
const NODE_NAME := "TarotRewardPopup"
var card_id := -999
var card_title := ""
var face: Texture2D
var back: Texture2D
var elapsed := 0.0
var crown:Node3D
var replica:Node3D
var opening_uv:=Vector2.INF
var mist:GradientTexture2D

## Main.Player.view is the *logical* seat rectangle, not the shared world
## viewport. Remote seats' popups belong on their own device, not the host.
static func show_for(main: Node, slot: int, card: int, locator:Node3D=null) -> bool:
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
	panel.crown = locator
	# The private award can arrive before the replica's final pose. Keep
	# only that encounter, never a later fight or another player's view.
	if card==2 and locator==null and main.get("guest")==true:
		var net=main.get("net")
		if is_instance_valid(net) and net.has_method("tarot_replica"):
			panel.replica=net.tarot_replica()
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
	mist=_cloud_texture()

func _process(delta: float) -> void:
	if elapsed<DROP and elapsed+delta>=DROP-.62:
		_project_opening()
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
	draw_arc(center,r*.63,0.0,TAU,80,Color(.27,1.,.64,.45*strength),1.0,true)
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
		# At a corner the moving band can collapse to a line in a small seat.
		if Geometry2D.triangulate_polygon(uv).is_empty():continue
		draw_colored_polygon(uv,Color(1.0,.96,.78,alpha*(1.0-absf(float(i)-4.0)/5.0)))

func _caption(label: String, x: float, y: float, font_size: int, max_width: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	if width>max_width:font_size=maxi(6,int(font_size*max_width/width))
	width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var p := Vector2(x-width*.5,y)
	draw_string_outline(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,4,Color(.09,.035,.025,color.a*.96))
	draw_string(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

# Follow the crown with this seat's camera until it gives up the card.
# The viewport may be rendered at a different resolution than the HUD.
# Freeze a normalized point on release so turning the camera, freeing the
# boss, or resizing a split screen cannot pull the card back into the sky.
func _project_opening() -> void:
	if not is_instance_valid(crown) and is_instance_valid(replica):
		var ascent=replica.get_node_or_null("TarotAscension")
		if ascent!=null:crown=ascent.crest
	if not is_instance_valid(crown) or not crown.is_inside_tree():return
	var vp:=get_parent().get("viewport") as SubViewport
	if not is_instance_valid(vp) or not vp.is_inside_tree():return
	var camera:=vp.get_camera_3d()
	var extent:=Vector2(vp.size)
	if not is_instance_valid(camera) or extent.x<=1. or extent.y<=1.:return
	if camera.is_position_behind(crown.global_position):return
	var uv:=camera.unproject_position(crown.global_position)/extent
	if not uv.is_finite() or uv.x<0. or uv.x>1. or uv.y>.5:return
	# When the halo goes above the frame the rays still meet its bearing.
	opening_uv=uv.clamp(Vector2(.10,-.10),Vector2(.90,.26))

func _origin() -> Vector2:
	if opening_uv!=Vector2.INF:return size*opening_uv
	return Vector2(size.x*.5,-.17*minf(size.x,size.y))

func _cloud_texture() -> GradientTexture2D:
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.40,.68,.86,1.])
	g.colors=PackedColorArray([Color(1.,1.,1.,.82),Color(1.,1.,1.,.68),
		Color(1.,1.,1.,.40),Color(1.,1.,1.,.10),Color(1.,1.,1.,0.)])
	var tex:=GradientTexture2D.new()
	tex.gradient=g
	tex.width=128
	tex.height=128
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,.5)
	return tex

# Begin in the break between two clouds, then slow to a readable hover.
# Use the live seat rect at every frame, even during split-screen changes.
func _card_center(t:float) -> Vector2:
	var span:=minf(size.x,size.y)
	var descent:=smoothstep(0.,1.95,t)
	var drift:=sin(TAU*descent)*(1.-descent)*span*.076
	var float_y:=.009*span*sin((t-1.95)*2.35)*smoothstep(1.70,2.25,t)
	var hover:=Vector2(size.x*.5,size.y*.5-.042*span)
	return _origin().lerp(hover,descent)+Vector2(drift,float_y)

func _opening(t:float, span:float, alpha:float) -> void:
	var top:=_origin()
	if opening_uv==Vector2.INF:top.y=-.065*span
	var gap:=smoothstep(-.40,.66,t)
	# Narrow shafts stretch downward from the opening, in seat coordinates.
	for i in range(-5,6):
		var a:=top.angle_to_point(size*.5)+i*.12+.023*sin(1.9*t+.71*i)
		_gradient_wedge(top,a,.055,.028*span,size.y*.92,Color(.12,1.,.58,.17*alpha))
		_gradient_wedge(top,a+.009,.017,.028*span,size.y*.79,Color(1.,.95,.78,.23*alpha))
	_halo(top,.49*span,alpha)
	for side:float in [-1.,1.]:
		for i in 6:
			var x:=.05+.112*i+.16*gap
			var center:=top+Vector2(side*x,.044+.028*sin(i*1.7+t*.85+side))*span
			var radius:=span*(.10+.041*sin(i*2.3+side))
			var r:=Vector2(radius*1.61,radius*1.08)
			draw_texture_rect(mist,Rect2(center-r,r*2.),false,Color(.08,.72,.44,.80*alpha))
			center.y-=radius*.36
			draw_texture_rect(mist,Rect2(center-r,r*2.),false,Color(.89,1.,.89,alpha))
	for i in 18:
		var u:=fposmod(t*.4+.618*i,1.)
		var x:=sin(i*13.8+u*1.7)*span*(.18+.24*u)
		var point:=top.lerp(Vector2(size.x*.5,size.y*.81),u)+Vector2(x,0.)
		var h:=maxf(1.,span*.006)*sin(PI*u)
		draw_line(point-Vector2(0,h),point+Vector2(0,h),Color(1.,.97,.70,alpha*.75),1.4,true)

# Follow the leading lights all the way to the top corners. Hold the
# tail of each trail until it arrives, even after the final half-turn.
func _spark_tip(t:float, side:float, span:float, corner:Vector2) -> Vector2:
	var progress:=smoothstep(0.,1.95,t)
	var x:=sin(progress*TAU*1.5+.3)*.23
	var path:=_card_center(t)+Vector2(side*x,-.09)*span
	return path.lerp(corner,smoothstep(1.37,1.95,t))

func _catch_light(corner:Vector2, radius:float, energy:float) -> void:
	if energy<.001:return
	var r:=radius*energy
	var tint:=Color(1.,.97,.78,.95*energy)
	draw_line(corner-Vector2.UP*r,corner+Vector2.UP*r,tint,maxf(1.,radius*.07),true)
	draw_line(corner-Vector2.RIGHT*r*.61,corner+Vector2.RIGHT*r*.61,tint,maxf(1.,radius*.07),true)
	draw_circle(corner,r*.18,tint,true,-1.,true)

func _draw() -> void:
	if face == null or back == null or size.x<20.0 or size.y<20.0:return
	var t:=elapsed-DROP
	if t<-.62:return
	var min_dim:=minf(size.x,size.y)
	var glow:=smoothstep(-.62,.05,t)*(1.-smoothstep(1.33,2.64,t))
	if glow>0.:_opening(t,min_dim,glow)
	if t<=0.:return
	var reveal:=smoothstep(0.,.58,t)
	var opacity:=reveal*(1.-smoothstep(LIFE-.76,LIFE,elapsed))
	var settle:=smoothstep(.20,1.90,t)
	# The original back emerges first. One and a half turns reveal the face.
	var angle:=PI+TAU*1.5*settle
	if t>=1.90:angle+=sin((t-1.90)*2.4)*.055*(1.-smoothstep(3.15,4.1,t))
	var tilt:=(-.15+.15*settle)+sin(t*2.5)*.014
	var mid:=_card_center(t)
	var h:=min_dim*.59*(.49+.51*smoothstep(.0,1.94,t))
	var card_size := Vector2(h*float(face.get_width())/face.get_height(),h)
	var poly := _card_polygon(mid,card_size,angle,tilt)
	_halo(mid,min_dim*.425,opacity)
	if t<2.42:
		for i in 2:
			var side:=1. if i==0 else -1.
			var prev:=mid
			for j in 13:
				var u:=maxf(0.,t-.028*j)
				var tip:=_spark_tip(u,side,min_dim,poly[i])
				var shine:=opacity*smoothstep(.0,.36,u)*(1.-smoothstep(1.86,2.08,u))*(1.-j/13.)
				if j==0:
					draw_circle(tip,min_dim*.007,Color(1.,.98,.81,shine),true,-1.,true)
				else:
					draw_line(prev,tip,Color(.24,1.,.63,.94*shine),maxf(1.,min_dim*.004),true)
				prev=tip
	var shadow := PackedVector2Array()
	for p in poly:shadow.append(p+Vector2(0,min_dim*.015))
	draw_colored_polygon(shadow,Color(.08,.025,.015,.44*opacity))
	var texture := face if cos(angle)>=0.0 else back
	draw_polygon(poly,PackedColorArray([Color(1,1,1,opacity)]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),texture)
	var rim := poly.duplicate(); rim.append(poly[0])
	draw_polyline(rim,Color(1.0,.83,.42,.92*opacity),maxf(1.0,min_dim*.003),true)
	var catch:=smoothstep(1.80,1.95,t)*(1.-smoothstep(1.95,2.31,t))
	for i in 2:_catch_light(poly[i],min_dim*.061,catch*opacity)
	if t>=1.65:
		var sweep := -0.24+fposmod(t-1.65,1.85)/1.85*2.04
		_shine(poly,sweep,.32*opacity)
	var caption_alpha := opacity*smoothstep(1.5,2.03,t)
	_caption("TAROT  •  %02d  •  ACQUIRED" % card_id,mid.x,mid.y+h*.5+min_dim*.050,maxi(9,int(min_dim*.034)),min_dim*.81,Color(1.0,.84,.49,caption_alpha))
	_caption(card_title,mid.x,mid.y+h*.5+min_dim*.099,maxi(10,int(min_dim*.047)),min_dim*.81,Color(1.0,.96,.84,caption_alpha))
