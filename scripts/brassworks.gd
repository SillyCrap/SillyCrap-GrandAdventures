extends RefCounted
## Belton's freight-side workshop. Coordinates use the existing ore crane
## and pier frame, with the bearing surface at MountGloomWharf.DECK_Y.
const GALLERY := preload("res://scripts/visual/closed_room.gd")
const BATCH := preload("res://scripts/dock_harbor_art.gd")
const KILN := Vector3(-17.62,.84,40.46)
const DOOR := Vector3(-23.,.84,37.38)
const BUCKET := preload("res://assets/shared/world_detail/wooden_bucket_02.glb")
const CRATE := preload("res://assets/shared/world_detail/wooden_crate_02.glb")
var pier
var body: StaticBody3D
var art := BATCH.new()
var brick: Material
var fired: Material
var trim: Material
var glow: Material
var slate: Material


func install(wharf,station:StaticBody3D) -> void:
	pier = wharf
	body = station
	brick = pier._finish(Color("#785341"),.92,0.)
	fired = pier._finish(Color("#aa7146"),.84,0.)
	trim = Mats.lacquer()
	glow = pier._fireglass
	slate = pier._ash_roof("grey")
	art.name="BeltonsBrassworks"
	art.timber=pier._wood
	art.dark_timber=pier._seared
	body.add_child(art)
	_apron()
	_workshop()
	_furnace()
	_smithy()
	art.flush("BrassworksMasonryAndTimber")


func _solid(at:Vector3,size:Vector3,mat:Material) -> void:
	art.box(at,size,mat)
	pier._collision(body,at,size)


func _apron() -> void:
	# One continuous freight floor. The opening lines up with the aisle
	# between the weighing room and the front guard, across from the ferry.
	pier._collision(body,Vector3(-19.96,.68,37.96),Vector3(12.72,.32,10.86))
	for k in 27:
		art.box(Vector3(-19.96,.76,32.735+.402*k),Vector3(12.72,.16,.392),
				pier._seared if k%6==0 else pier._wood)
	for z:float in [32.75,37.14,43.12]:
		var shoe:=Vector3(-25.72,.34,z)
		art.strut(shoe,Vector3(-13.22,.34,z),Vector2(.56,.60),pier._seared)
		for x:float in [-25.2,-20.1,-15.6]:
			var top := Vector3(x,.20,z)
			var foot:Vector3=pier._foot(top)
			art.strut(top,foot,Vector2(.55,.55),pier._seared)
			art.strut(top+Vector3(3.,0,0),foot.lerp(top,.62),Vector2(.34,.34),pier._wood)
			pier._wharf_socket(art,top,foot,.57)
	for z:float in [32.63,43.26]:
		var a:=Vector3(-26.18,.84,z)
		var b:=Vector3(-13.62,.84,z)
		pier._collision(body,(a+b)*.5+Vector3.UP*.49,Vector3(12.56,1.0,.14))
		for i in 8:
			var post:=a.lerp(b,i/7.)
			art.box(post+Vector3.UP*.57,Vector3(.21,1.14,.21),pier._seared)
			art.box(post+Vector3.UP*1.12,Vector3(.25,.09,.25),pier._gold)
			if i==7: break
			var other:=a.lerp(b,(i+1)/7.)
			for h in [.52,.93]:
				var mid:Vector3=(post+other)*.5+Vector3.UP*(h-.16)
				for end:Vector3 in [post,other]:
					art.strut(end+Vector3.UP*h,mid,Vector2(.068,.068),pier._rope)
	pier._guard(body,Vector3(-26.18,.84,32.63),Vector3(-26.18,.84,43.26))
	# Close the two little steps between the old rail and new edge.
	pier._guard(body,Vector3(-13.60,.84,32.63),Vector3(-13.60,.84,33.02))
	pier._guard(body,Vector3(-13.60,.84,36.52),Vector3(-13.60,.84,43.26))
	art.box(Vector3(-20.15,1.24,32.41),Vector3(3.96,1.20,.17),pier._wood)
	var sign_ := Label3D.new()
	sign_.text="BELTON’S\nBRASSWORKS"
	sign_.position=Vector3(-20.15,1.24,32.29)
	sign_.rotation.y=PI
	sign_.font_size=51
	sign_.pixel_size=.008
	sign_.modulate=Color("#ffe0a1")
	art.add_child(sign_)


func _workshop() -> void:
	var p := DOOR
	_solid(p+Vector3(0,1.61,4.42),Vector3(5.50,3.22,.22),pier._wood)
	for s:float in [-1.,1.]:
		_solid(p+Vector3(s*2.65,1.61,2.21),Vector3(.20,3.22,4.42),pier._wood)
		_solid(p+Vector3(s*1.93,1.61,0),Vector3(1.62,3.22,.20),pier._seared)
		for z:float in [.0,4.38]:
			art.box(p+Vector3(s*2.64,1.86,z),Vector3(.30,3.72,.30),trim)
		var frame:=p+Vector3(s*1.95,1.88,-.14)
		art.box(frame,Vector3(.95,1.06,.07),glow)
		for k in 4:
			art.box(frame+Vector3(.29*k-.435,0,-.058),Vector3(.07,1.16,.07),pier._seared)
		art.box(frame+Vector3(0,0,-.06),Vector3(1.06,.07,.07),pier._seared)
		art.box(p+Vector3(s*1.15,1.4,-.09),Vector3(.16,2.8,.26),trim)
		for j in 2:
			var bench:=p+Vector3(s*1.96,.42,1.07+j*1.86)
			_solid(bench,Vector3(.94,.84,1.52),pier._seared)
			for i in 3:
				art.box(bench+Vector3(0,.52,i*.36-.36),Vector3(.53,.20,.24),pier._gold)
	_solid(p+Vector3(0,2.97,0),Vector3(2.28,.50,.22),pier._seared)
	_solid(p+Vector3(0,3.32,2.18),Vector3(5.68,.21,4.66),pier._wood)
	# Stepped tile courses with upswept ends and a lamp-lit loft.
	for tier in 2:
		var roof:=p+Vector3(0,3.40+2.12*tier,2.16)
		var radius:=3.44-.40*tier
		art.working_roof(roof,[Vector2(-radius,.36),Vector2(.29-radius,.15),
				Vector2(.91-radius,.25),Vector2(0,1.50),Vector2(radius-.91,.25),
				Vector2(radius-.29,.15),Vector2(radius,.36)],2.92-.3*tier,slate,pier._seared,6)
		if tier>0: break
		_loft(roof)
		art.box(roof+Vector3(0,1.09,-1.92),Vector3(4.96,.15,.55),trim)
	for s:float in [-1.,1.]:
		art.round_piece(p+Vector3(s*2.71,2.97,-.38),.20,.48,glow)
		art.round_piece(p+Vector3(s*2.71,3.28,-.38),.23,.12,trim)


func _loft(roof:Vector3)->void:
	# One non-enterable loft. The real workshop and its open lower entry
	# are untouched; all twelve small bays look at the same inventory room.
	var turn:=Basis(Vector3.UP,PI)
	var room_node:=Node3D.new()
	room_node.name="BrassworksClosedLoft"
	room_node.basis=turn
	art.add_child(room_node)
	var room:=GALLERY.new()
	var mid:=turn.inverse()*(roof+Vector3.UP*1.37)
	var size:=Vector3(4.66,1.66,3.61)
	var holes:Array[Rect2]=[]
	for i in 12:
		var p:=roof+Vector3(-2.08+.378*i,1.60,-1.77)
		var at:=turn.inverse()*p
		holes.append(GALLERY.aperture(at,.26,.71))
		room.pane(at,.26,.71)
		art.box(p+Vector3(0,0,-.071),Vector3(.043,.74,.059),pier._seared)
		for side:float in [-1.,1.]:
			art.box(p+Vector3(side*.143,0,-.045),Vector3(.042,.79,.091),pier._seared)
	for part:AABB in GALLERY.shell(mid,size,holes):
		art.box(turn*part.get_center(),part.size,pier._wood,turn)
	room.furnish(mid,size,2)
	room.install(room_node)


func _furnace() -> void:
	# Stagger the tapered brick courses. The iron bands and the pipe are
	# batched with the yard. Only the arched firebox faces the sorting lane.
	var p := KILN
	pier._collision(body,p+Vector3.UP*1.67,Vector3(3.9,3.34,4.02))
	pier._collision(body,p+Vector3.UP*5.48,Vector3(2.13,4.34,2.13))
	art.round_piece(p+Vector3.UP*.22,2.33,.44,pier._stone)
	for row in 18:
		var y := .64+.394*row
		var radius := lerpf(1.82,.87,smoothstep(2.8,4.3,y))
		var count := 16 if row<10 else 12
		art.round_piece(p+Vector3.UP*y,radius,.41,pier._stone)
		for i in count:
			var angle := TAU*(i+.5*(row%2))/count
			var axes := Basis(Vector3.UP,angle)
			var center := p+Vector3.UP*y+axes.z*radius
			var tint: Material = fired if (3*row+i)%5==0 else brick
			art.box(center,Vector3((radius+.13)*TAU/count-.026,.372,.33),tint,axes)
	for band in [Vector2(3.11,2.05),Vector2(4.66,1.16),Vector2(6.54,1.13),Vector2(7.64,1.22)]:
		art.round_piece(p+Vector3.UP*band.x,band.y,.21,pier._iron)
	var mouth:=p+Vector3(0,1.46,-2.10)
	var heat:=ShaderMaterial.new()
	heat.shader=Shader.new()
	heat.shader.code=EMBERS
	art.box(mouth-Vector3.UP*.42,Vector3(1.84,1.19,.12),heat)
	art.round_piece(mouth,.91,.11,heat,1.,Basis(Vector3.RIGHT,PI*.5))
	for i in 11:
		var a := PI*(i+.5)/11.
		var spot := mouth+Vector3(cos(a)*1.13,sin(a)*1.13,-.08)
		art.box(spot,Vector3(.48,.33,.47),fired if i==5 else pier._stone,Basis(Vector3.BACK,a))
	for s:float in [-1.,1.]:
		art.box(mouth+Vector3(s*1.13,-.59,-.08),Vector3(.47,1.18,.47),pier._stone)
	for i in 7:
		art.box(mouth+Vector3((i-3)*.262,-.72,-.17),Vector3(.060,.52,.08),pier._iron)
	_solid(p+Vector3(0,.22,-2.14),Vector3(3.32,.44,1.14),pier._stone)
	for i in 6:
		art.round_piece(p+Vector3(1.7,.73+i*.65,.6),.29,.74,pier._gold)
		art.round_piece(p+Vector3(1.7,.95+i*.65,.6),.36,.13,pier._iron)
	art.strut(p+Vector3(1.7,4.26,.60),p+Vector3(.65,4.86,.60),Vector2(.46,.46),pier._gold)
	var plume := Smoke.new().build(p+Vector3.UP*7.62,"kiln")
	plume.name="KilnPlume"
	art.add_child(plume)

# A single close-range copy of each prop from the shared kit. The anvil
# sits on the rear sill, leaving both sides of the grate accessible.
func _smithy() -> void:
	var block := Vector3(-22.98,.84,41.2)
	_solid(block+Vector3.UP*.29,Vector3(1.44,.58,.78),pier._seared)
	art.box(block+Vector3.UP*.64,Vector3(.78,.12,.44),pier._iron)
	art.box(block+Vector3.UP*.80,Vector3(.46,.25,.32),pier._iron)
	art.box(block+Vector3.UP*.99,Vector3(.96,.16,.40),pier._iron)
	art.round_piece(block+Vector3(.68,.947,0),.16,.41,pier._iron,.16,Basis(Vector3.BACK,-PI*.5))
	var cargo := Vector3(-24.86,.84,36.56)
	var quench := Vector3(-21.1,.84,36.72)
	for spec in [[CRATE,"Shipment",cargo,1.12],[BUCKET,"QuenchPail",quench,1.31]]:
		var prop:Node3D=spec[0].instantiate()
		prop.name=spec[1]
		prop.position=spec[2]
		prop.scale=Vector3.ONE*spec[3]
		if spec[0]==CRATE:
			prop.rotation.y=PI*.5
		for piece:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			piece.visibility_range_end=32.
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		art.add_child(prop)
	pier._collision(body,cargo+Vector3.UP*.255,Vector3(1.30,.51,.58))
	pier._collision(body,quench+Vector3.UP*.225,Vector3(.75,.45,.75))
	art.round_piece(quench+Vector3.UP*.36,.31,.018,pier._iron)

# The grate and the curved lintel share one local, opaque shader. No global
# time callback or extra light per viewport.
const EMBERS := """
shader_type spatial;
render_mode unshaded;
varying vec2 stove;
void vertex(){
	stove=vec2(VERTEX.x+17.62,VERTEX.y-1.28);
}
void fragment(){
	float x=stove.x;
	float y=stove.y;
	float t=TIME*3.5;
	float flicker=sin(t-y*5.2+x*9.0)*.18 + sin(t*1.4-y*4.0+x*18.0)*.10;
	float draft=1.-smoothstep(.16,1.86, y+.74*x*x+flicker);
	vec3 bed=mix(vec3(.18,.025,.015),vec3(1.,.29,.035),smoothstep(.04,.58,draft));
	ALBEDO=bed+vec3(.60,.64,.28)*smoothstep(.60,.98,draft);
}
"""
