extends Node3D
class_name GoatShrine
## The secret hillside shrine is now beyond an old bridge, well into the
## mountain. Its original lowland pillar remains part of that baked geology;
## the lift and pavilion do not. The same three offering IDs and kettle site
## follow the original altar's purpose, not a second duplicate shrine.
const SITE:=preload("res://scripts/world/goat_shrine_route.gd")
const RUIN:=preload("res://scripts/world/goat_temple_ruin.gd")
const TOP:=Vector3(-137.045124,137.54235,-700.415835)
const OLD_TOP:=Vector3(-31.,30.,-32.)
const R:=6.0
const KNEEL:=[Vector2(4.,1.28),Vector2(3.63,2.72),Vector2(2.97,4.08)]
# Compatibility for the original unchanged lower terrain bake and scatter clearance.
const BASE:=Vector3(-31.,1.,-19.5)
const BASE_R:=3.6
var statue:Node3D
var offerings:Array=[]
var crossing:Node3D
var temple:Node3D
var high

## Keep original geological pillar and apron in the exact lower bake. There
## is no longer a lift or building there, and no duplicate interaction/checkpoint.
static func shape(x:float,z:float,h:float)->float:
	var p:=Vector2(x,z)
	var d:=p.distance_to(Vector2(OLD_TOP.x,OLD_TOP.z))
	if d<R*1.25:h=lerpf(OLD_TOP.y,h,smoothstep(R,R*1.25,d))
	var db:=p.distance_to(Vector2(BASE.x,BASE.z))
	if db<BASE_R*1.6:h=lerpf(BASE.y,h,smoothstep(BASE_R,BASE_R*1.6,db))
	return h

static func clear(x:float,z:float)->bool:
	var p:=Vector2(x,z)
	return p.distance_to(Vector2(OLD_TOP.x,OLD_TOP.z))<R+1. or p.distance_to(Vector2(BASE.x,BASE.z))<BASE_R

## Court positions follow actual terrain and the ruin orientation. The
## six worshippers, mats, offerings and arrival use this one coordinate seam.
func court_point(local:Vector3)->Vector3:
	return SITE.foot(high,SITE.offset(Vector3(local.x,0.,local.z)))+Vector3.UP*local.y

func arrival()->Vector3:
	return court_point(Vector3(0.,0.,5.25))

func build(level)->GoatShrine:
	name="GoatShrine"
	high=level.high
	if high==null:push_error("Goat Shrine requires the actual later mountain terrain");return self
	temple=RUIN.build(SITE.ALTAR,high.land_face_y,SITE.YAW,.67)
	if temple==null:push_error("Goat Shrine terrain no longer fits the surveyed ruin");return self
	add_child(temple)
	crossing=SITE.build(high);add_child(crossing)
	# Statue remains the historically named worshipper-facing anchor. It is
	# a shallow stone offering altar, not another meditating figure.
	statue=Node3D.new();statue.name="Statue";statue.position=court_point(Vector3.ZERO);statue.rotation.y=SITE.YAW;add_child(statue)
	var plinth := MeshInstance3D.new(); var pl := CylinderMesh.new(); pl.top_radius = 1.4; pl.bottom_radius = 1.6; pl.height = 0.8
	pl.material = Mats.stone(); plinth.mesh = pl; plinth.position.y = 0.4; statue.add_child(plinth)
	# The sole meditating Stiffles model has moved to Frostbite Monastery.
	# Keep the shrine's historical pedestal profile and the exact
	# anchor used by worshippers/checkpoint layout. It is now an offering
	# altar: a shallow dark stone tray with a gilt lip, not a new pickup.
	var tray:=MeshInstance3D.new();tray.name="OfferingAltarTray"
	var dish:=CylinderMesh.new();dish.top_radius=1.04;dish.bottom_radius=.94;dish.height=.16
	dish.material=Mats.stone();tray.mesh=dish;tray.position.y=.88;statue.add_child(tray)
	var rim:=MeshInstance3D.new();rim.name="OfferingAltarRim"
	var edge:=TorusMesh.new();edge.inner_radius=.91;edge.outer_radius=1.048
	edge.material=Mats.gold();rim.mesh=edge;rim.position.y=.96;statue.add_child(rim)
	# Collision is precisely the existing visible frustum plus the shallow
	# tray, no four-metre invisible statue volume over the empty altar.
	var body:=StaticBody3D.new();body.name="OfferingAltarCollision";statue.add_child(body)
	var base_shape:=CollisionShape3D.new();base_shape.shape=pl.create_convex_shape(true,true);base_shape.position.y=plinth.position.y;body.add_child(base_shape)
	var dish_shape:=CollisionShape3D.new();var cap:=CylinderShape3D.new();cap.radius=1.048;cap.height=.23
	dish_shape.shape=cap;dish_shape.position.y=.915;body.add_child(dish_shape)
	for k in 9:
		var a:=PI*.15+k*PI*.7/8.
		_candle(court_point(Vector3(cos(a)*2.,0.,sin(a)*2.)))
	for k in 3:
		var hp:=HoneyPot.new().build(court_point(Vector3(-1.2+k*1.2,.5,1.9)),SITE.LEGACY_HONEY[k])
		add_child(hp);offerings.append(hp)
	add_child(Smoke.new().build(court_point(Vector3(1.9,.3,1.4)),"incense"))
	add_child(Smoke.new().build(court_point(Vector3(-1.9,.3,1.4)),"incense"))
	# Only extant eaves hold prayer flags. The ruined southeastern bay has
	# no imaginary anchor; the grounded outer stakes and mats are intact.
	var art=preload("res://scripts/dock_harbor_art.gd").new();art.name="PrayerCourt";add_child(art)
	var gold:=Mats.gold();var vermilion:=Mats.lacquer();var wood:=Mats.dark_wood()
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var stake:=court_point(Vector3(x*4.08,0.,1.6+z*3.84))
			art.box(stake+Vector3.UP*1.52,Vector3(.13,3.14,.13),vermilion)
			art.round_piece(stake+Vector3.UP*.14,.24,.35,Mats.stone(),.72)
			art.round_piece(stake+Vector3.UP*3.15,.15,.21,gold,.15)
			var anchor:Variant=temple.flag_anchor(x,z)
			if anchor is Vector3:Decor.flags(self,anchor,stake+Vector3.UP*2.99)
			if z>0.:
				var arm:=stake+SITE.offset(Vector3(-.43*x,2.82,0.))-SITE.ALTAR
				art.strut(arm,stake+SITE.offset(Vector3(.16*x,2.82,0.))-SITE.ALTAR,Vector2(.1,.1),wood)
				add_child(HangingLantern.new().build(arm,.36))
		for seat:Vector2 in KNEEL:
			var mat:=court_point(Vector3(seat.x*x,.015,seat.y))
			art.round_piece(mat,.49,.041,gold)
			art.round_piece(mat+Vector3.UP*.022,.447,.033,vermilion)
	art.flush("PrayerMatsAndFinials")
	var glow:=OmniLight3D.new();glow.light_color=Color(1.,.8,.4);glow.light_energy=1.4;glow.omni_range=8.
	glow.position=court_point(Vector3(0.,3.,2.));add_child(glow)
	return self


func _candle(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.06; cm.bottom_radius = 0.07; cm.height = 0.3
	var wax := StandardMaterial3D.new(); wax.albedo_color = Color(0.95, 0.9, 0.8); cm.material = wax
	m.mesh = cm; m.position = at + Vector3(0, 0.15, 0); add_child(m)
	var f := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.04; fm.height = 0.1
	var fl := StandardMaterial3D.new(); fl.albedo_color = Color(1.0, 0.8, 0.3); fl.emission_enabled = true; fl.emission = Color(1.0, 0.7, 0.2)
	fl.emission_energy_multiplier = 3.0; fl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.material = fl; f.mesh = fm; f.position = at + Vector3(0, 0.34, 0); add_child(f)


