extends Node3D
class_name MountGloom
## Mount Gloom: where the jadeite mine comes out, high on the far side of the mountain. Black rock and ash, rivers
## of lava (step in one and you'll know about it), a smoking volcano behind, and a dark tower crowned with a great
## flaming Eye of Honey that turns to watch you. One does not simply walk to the Bear: a sky dolphin waits at the
## edge to fly you up to the Bear's Peak.

const PAD := "gloom"
const GALLERIES := preload("res://scripts/visual/closed_room.gd")
const WATCH_MESH := preload("res://scripts/visual/painted_mesh.gd")
const GEO := preload("res://scripts/gloom_caldera_art.gd")
const HOT := 9.0                     # how hard the lava bounces you out

var c := Vector3.ZERO                # the plateau's middle
var r := 0.0
var arrive := Vector3.ZERO           # where you come out of the mine
var facing := Vector3.ZERO
var tunnel_end := Vector3.ZERO
var eye: Node3D
var ferry: DolphinFerry
var lava_pools: Array = []           # [centre, radius]
var scorched := 0                    # (tests)
var _ow := {}                        # pet -> when it last got burned


func build(level, arrival_saddle := HighMountain.PEAK + Vector3(0, 18.0, 6.0),
		arrival_land := HighMountain.PEAK + Vector3(4.0, 0, 4.0), circuit := false, legacy_ferry:=true) -> MountGloom:
	name = "MountGloom"
	var pd: Array = HighMountain.PADS[PAD]
	c = Vector3(pd[0], pd[2], pd[1]); r = pd[3]
	var peak: Vector3 = HighMountain.PEAK
	var to_peak := Vector3(peak.x - c.x, 0, peak.z - c.z).normalized()
	# Keep the original walkable high-mountain pad. Give its visible
	# shoulder fracture lines and layered, ash-coated basalt footings.
	GEO.plateau(self,c,r,to_peak)
	# the mine's way out, in the back of the plateau (away from the peak)
	var back := c - to_peak * (r * 0.8)
	facing = to_peak
	_mine_door(back, to_peak, level)
	arrive = tunnel_end + to_peak * 2.6                                # On the caldera side of the arch.
	# lava: a river across the plateau and pools
	for p in [[c + Vector3(-to_peak.z, 0, to_peak.x) * 9.0, 3.4], [c - Vector3(-to_peak.z, 0, to_peak.x) * 11.0 + to_peak * 4.0, 2.6],
			[c - to_peak * 6.0 + Vector3(-to_peak.z, 0, to_peak.x) * 3.0, 2.0]]:
		_lava_pool(p[0], p[1])
	_lava_river(c + Vector3(-to_peak.z, 0, to_peak.x) * r * 0.9, c - Vector3(-to_peak.z, 0, to_peak.x) * r * 0.9 + to_peak * 6.0)
	_honey_beacons(to_peak)
	# the volcano behind, smoking
	add_child(Volcano.new().build(c - to_peak * (r + 40.0) + Vector3(0, -25.0, 0), 90.0, 60.0, 10.0))
	# the dark tower and its Eye
	_tower(c + Vector3(-to_peak.z, 0, to_peak.x) * -(r * 0.55) - to_peak * 6.0)
	# ash falling, embers rising, a red glow over everything
	add_child(preload("res://scripts/gloom_ash_canopy.gd").new().build(c,r))
	add_child(_ash())
	add_child(_embers())
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.35, 0.12); glow.light_energy = 2.5; glow.omni_range = r * 1.4
	glow.position = c + Vector3(0, 6.0, 0); add_child(glow)
	var sign := Label3D.new(); sign.text = "MOUNT GLOOM\\none does not simply walk to the Bear"; sign.font_size = 64; sign.pixel_size = 0.01
	sign.modulate = Color(1.0, 0.55, 0.3); sign.outline_size = 12; sign.outline_modulate = Color(0.1, 0.02, 0.0)
	sign.position = arrive + to_peak * 6.0 + Vector3(0, 3.2, 0); sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; sign.pixel_size = 0.007
	add_child(sign)
	# The wharf extends over the east gorge. Start the same trip from the open side of the saddle.
	var top: Vector3 = arrival_saddle
	var wharf := MountGloomWharf.new()
	var berth := wharf.build(c, top, lava_material(), circuit)
	add_child(wharf)
	if legacy_ferry:
		ferry = DolphinFerry.new().build(null, berth, top, c + to_peak * 26.0 + Vector3.UP * 0.84, arrival_land)
		ferry.beat_name = "gloom_ride"; ferry.cutscene = 9.0
		ferry.boarding_reach = 3.35         # the raised gangway slightly overlaps the saddle
		add_child(ferry)
	return self


static var _lava: ShaderMaterial
static func lava_material() -> ShaderMaterial:
	if _lava == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz * 0.35 + vec2(TIME * 0.15, TIME * 0.07);
	float n = vn(p) * 0.6 + vn(p * 2.7 - TIME * 0.1) * 0.4;
	float crust = smoothstep(0.47, 0.72, n);
	vec3 hot = mix(vec3(0.98,0.43,0.09),vec3(0.98,0.77,0.28),1.0-smoothstep(0.25,0.55,n));
	float seams=(1.0-smoothstep(0.026,0.083,abs(n-0.55)))*0.45;
	ALBEDO = mix(hot * (0.96+seams), vec3(0.13,0.062,0.043), crust * 0.93);
	EMISSION = hot * (1.0-crust) * 0.37;
}
"""
		_lava = ShaderMaterial.new(); _lava.shader = sh
	return _lava


func _lava_pool(at: Vector3, rad: float) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = rad; cm.bottom_radius = rad; cm.height = 0.1; cm.radial_segments = 24
	m.mesh = cm; m.material_override = lava_material(); m.position = at + Vector3(0, 0.08, 0)
	add_child(m)
	lava_pools.append([at, rad])
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.45, 0.1); l.light_energy = 2.0; l.omni_range = rad * 3.0
	l.position = at + Vector3(0, 1.2, 0); add_child(l)
	var sm := Smoke.new().build(at + Vector3(0, 0.2, 0), "embers")
	add_child(sm)


func _lava_river(a: Vector3, b: Vector3) -> void:
	var points := PackedVector3Array()
	var side := Vector3((b-a).z,0,-(b-a).x).normalized()
	for i in 46:
		var t:=float(i)/45.0
		var offset:=3.0*sin(t*6.0)+0.19*sin(t*36.0)*sin(t*PI)
		var p:=a.lerp(b,t)+side*offset
		points.append(p+Vector3.UP*0.17)
		# More tightly follow the visible channel, instead of large gaps
		# between old lava stamps. The dry approaches stay where they were.
		if i%2==1:
			lava_pools.append([p,0.98])
	GEO.run(self,c,points,lava_material())


func _honey_beacons(toward:Vector3)->void:
	var side:=toward.cross(Vector3.UP)
	var gaps: Array[Vector2]=[Vector2(-14.5,-5.0),Vector2(-6.2,6.4),Vector2(5.8,9.1),Vector2(15.0,6.0)]
	for i in gaps.size():
		var mark:=c+toward*gaps[i].x+side*gaps[i].y
		var cool:=true
		for pool: Array in lava_pools:
			var at:Vector3=pool[0]
			if Vector2(mark.x-at.x,mark.z-at.z).length()<pool[1]+1.1:
				cool=false
				break
		if not cool:continue
		var torch:=Node3D.new()
		torch.name="HoneyTrailBeacon%d"%i
		torch.position=mark
		add_child(torch)
		var post:=MeshInstance3D.new()
		var block:=BoxMesh.new()
		block.size=Vector3(0.19,2.03,0.19)
		post.mesh=block
		post.position.y=1.01
		post.material_override=Mats.dark_wood()
		torch.add_child(post)
		torch.add_child(HangingLantern.new().build(Vector3(0,1.83,0),0.41,false))
		var spill:=OmniLight3D.new()
		spill.position=Vector3(0,1.54,0)
		spill.light_color=Color(1.0,0.64,0.22)
		spill.light_energy=1.43
		spill.omni_range=5.2
		spill.omni_attenuation=1.18
		torch.add_child(spill)


## A volcanic watchtower built into the same fractured stone as the pad.
## Its original obstacle footprint and active pupil pivot do not move.
func _tower(at: Vector3) -> void:
	var tower := Node3D.new()
	tower.name="ScorchedWatchtower"
	tower.position=at
	add_child(tower)
	var obsidian := GEO.rock(at,false)
	var cedar := Mats.dark_wood()
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.28,0.18,0.12)
	bronze.metallic=0.58
	bronze.roughness=0.59
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var collider := CylinderShape3D.new()
	collider.radius=3.0
	collider.height=30.0
	cs.shape=collider
	cs.position.y=15.0
	body.add_child(cs)
	tower.add_child(body)
	for i in 8:
		var a:=float(i)*TAU/8.0
		var dr:=Vector3(cos(a),0,sin(a))
		var root:=dr*(3.43+0.15*sin(i*7.1))
		var top:=dr*2.73+Vector3.UP*(6.2+0.61*cos(i*4.2))
		_watch_strut(tower,root-Vector3.UP*0.38,top,1.72+0.29*sin(i*2.7),1.12,obsidian)
	_watch_course(tower,Vector3(0,3.05,0),3.19,3.03,6.10,obsidian,0.0)
	var rooms:=GALLERIES.new()
	_watch_course(tower,Vector3(0,9.05,0),2.95,2.47,6.15,obsidian,0.0)
	_watch_gallery_course(tower,rooms,16.2,2.42,2.02,8.05,13.58,obsidian)
	_watch_gallery_course(tower,rooms,24.55,1.94,1.53,8.73,21.88,obsidian)
	# The old top slits floated between the last eave and bronze ring.
	# Tuck a narrow lantern loft inside that existing ring footprint.
	_watch_gallery_course(tower,rooms,30.48,1.68,1.59,2.10,30.58,obsidian)
	for i in 3:
		var y:float=[11.9,20.2,28.9][i]
		var r:float=[2.71,2.17,1.69][i]
		# Thin eaves and octagonal work galleries, with small knee braces.
		_watch_course(tower,Vector3(0,y,0),r+0.63,r+0.56,0.34,cedar,0.0)
		_watch_course(tower,Vector3(0,y+0.38,0),r+0.83,r+0.14,0.64,bronze,0.0)
		for j in 8:
			var a:float=float(j)*TAU/8.0+PI/8.0
			var p:=Vector3(cos(a),0,sin(a))
			_watch_strut(tower,p*r*0.91+Vector3.UP*(y-0.95),p*(r+0.50)+Vector3.UP*(y-0.04),0.27,0.17,obsidian)
	rooms.install(tower)
	_watch_course(tower,Vector3(0,32.22,0),1.68,1.85,1.4,bronze,0.0)
	for q in [-1.0,1.0]:
		var s:=float(q)
		var claw: Array[Vector3]=[Vector3(s*1.24,32.45,0),Vector3(s*2.05,34.52,0.20),
			Vector3(s*2.33,36.88,-0.08),Vector3(s*2.03,38.48,-0.16)]
		for j in 3:
			_watch_strut(tower,claw[j],claw[j+1],0.69-float(j)*0.19,0.52-float(j)*0.19,obsidian)
		_watch_course(tower,Vector3(s*1.22,33.08,0),0.75,0.65,0.21,bronze,0.0)
	eye=Node3D.new()
	eye.name="EyeOfHoney"
	eye.position=Vector3(0,35.60,0)
	tower.add_child(eye)
	var ball:=MeshInstance3D.new()
	var globe:=SphereMesh.new()
	globe.radius=1.59
	globe.height=2.08
	globe.radial_segments=24
	globe.rings=12
	ball.mesh=globe
	ball.scale=Vector3(1.0,0.76,0.57)
	var lens := Shader.new()
	lens.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
	vec2 p=(UV-vec2(.5,.5))*vec2(2.,1.);
	float turn=atan(p.y,p.x);
	float rim=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),2.3);
	float veins=.5+.5*sin(19.*turn+TIME*.72+3.*sin(turn*9.+TIME*.23));
	float fil=.42+.38*sin(length(p)*18.-TIME*.88);
	vec3 core=mix(vec3(.70,.16,.018),vec3(1.,.66,.18),clamp(.36+veins*.24+fil*.20+rim*.18,0.,1.));
	ALBEDO=core;
	EMISSION=core*(.19+rim*.34);
}
"""
	var lens_mat:=ShaderMaterial.new()
	lens_mat.shader=lens
	ball.material_override=lens_mat
	eye.add_child(ball)
	var pupil:=MeshInstance3D.new()
	var lens_dark:=SphereMesh.new()
	lens_dark.radius=0.35
	lens_dark.height=0.97
	lens_dark.rings=7
	lens_dark.radial_segments=13
	pupil.mesh=lens_dark
	pupil.scale=Vector3(0.58,1.17,0.38)
	pupil.position.z=0.89
	pupil.material_override=_ember_material(Color(0.09,0.027,0.014),0.0)
	eye.add_child(pupil)
	var flame:=Smoke.new().build(Vector3(0,0.57,0),"embers")
	eye.add_child(flame)
	var light:=OmniLight3D.new()
	light.light_color=Color(1.0,0.5,0.13)
	light.light_energy=2.6
	light.omni_range=21.0
	eye.add_child(light)


## Replace only the masonry where the four original slit silhouettes sat.
## The vertex radii, taper and eight faces match the original cylinders;
## a short splayed reveal lets each slit see into the same enclosed floor.
func _watch_gallery_course(host:Node3D,rooms,cy:float,bottom:float,top:float,
		h:float,slit_y:float,stone:Material)->void:
	const HALF_SLIT:=.17
	const HALF_HEIGHT:=.71
	var low:=cy-h*.5
	var high:=cy+h*.5
	var sill:=slit_y-HALF_HEIGHT
	var head:=slit_y+HALF_HEIGHT
	var outer:=WATCH_MESH.new()
	var tint:=Color.WHITE
	var radii:=PackedFloat32Array([bottom,lerpf(bottom,top,(sill-low)/h),lerpf(bottom,top,(head-low)/h),top])
	var edges:=PackedVector3Array()
	for n in 8:
		edges.append(Basis(Vector3.UP,float(n)*PI*.25).z)
	for n in 8:
		var v:=edges[n]
		var w:=edges[(n+1)%8]
		var a:=v*bottom+Vector3.UP*low
		var b:=w*bottom+Vector3.UP*low
		var c:=w*top+Vector3.UP*high
		var d:=v*top+Vector3.UP*high
		var sl:=v*radii[1]+Vector3.UP*sill
		var sr:=w*radii[1]+Vector3.UP*sill
		var hl:=v*radii[2]+Vector3.UP*head
		var hr:=w*radii[2]+Vector3.UP*head
		var clip_s:=HALF_SLIT/(radii[1]*sin(PI*.25))
		var clip_h:=HALF_SLIT/(radii[2]*sin(PI*.25))
		var bevel:=n%2==0
		var inner_s:=sl.lerp(sr,clip_s if bevel else 1.-clip_s)
		var inner_h:=hl.lerp(hr,clip_h if bevel else 1.-clip_h)
		outer.quad(a,sl,sr,b,tint)
		outer.quad(hl,d,c,hr,tint)
		if bevel:
			outer.quad(inner_s,inner_h,hr,sr,tint)
		else:
			outer.quad(sl,hl,inner_h,inner_s,tint)
		outer.tri(Vector3.UP*high,c,d,tint)
		outer.tri(Vector3.UP*low,a,b,tint)
	var glass_r:=radii[2]-.19
	for cardinal in 4:
		var n:=cardinal*2
		var v:=edges[n]
		var prev:=edges[(n+7)%8]
		var next:=edges[(n+1)%8]
		var turn:=Basis(Vector3.UP,float(cardinal)*PI*.5)
		var lower_centre:=v*radii[1]+Vector3.UP*sill
		var upper_centre:=v*radii[2]+Vector3.UP*head
		var lower_left:=lower_centre.lerp(prev*radii[1]+Vector3.UP*sill,HALF_SLIT/(radii[1]*sin(PI*.25)))
		var lower_right:=lower_centre.lerp(next*radii[1]+Vector3.UP*sill,HALF_SLIT/(radii[1]*sin(PI*.25)))
		var upper_left:=upper_centre.lerp(prev*radii[2]+Vector3.UP*head,HALF_SLIT/(radii[2]*sin(PI*.25)))
		var upper_right:=upper_centre.lerp(next*radii[2]+Vector3.UP*head,HALF_SLIT/(radii[2]*sin(PI*.25)))
		var inner_ll:=v*glass_r-turn.x*HALF_SLIT+Vector3.UP*sill
		var inner_lr:=v*glass_r+turn.x*HALF_SLIT+Vector3.UP*sill
		var inner_ul:=v*glass_r-turn.x*HALF_SLIT+Vector3.UP*head
		var inner_ur:=v*glass_r+turn.x*HALF_SLIT+Vector3.UP*head
		outer.quad(lower_left,inner_ll,inner_ul,upper_left,tint)
		outer.quad(lower_right,upper_right,inner_ur,inner_lr,tint)
		outer.quad(lower_left,lower_centre,inner_lr,inner_ll,tint)
		outer.tri(lower_centre,lower_right,inner_lr,tint)
		outer.quad(upper_left,inner_ul,inner_ur,upper_centre,tint)
		outer.tri(upper_centre,inner_ur,upper_right,tint)
		rooms.pane(v*(glass_r-.014)+Vector3.UP*slit_y,HALF_SLIT*2.,HALF_HEIGHT*2.,false,turn)
	outer.install(host,"PerforatedObsidianCourse",stone,true)
	_watch_furnish(rooms,edges,glass_r,slit_y)


func _watch_furnish(rooms,edges:PackedVector3Array,size:float,slit_y:float)->void:
	# Actual shared timber floor/ceiling, one keeper's stand and instrument
	# table. Face-specific fake rooms would repeat the stand in each slit.
	var wood:=Color("#80563e")
	var floor_y:=slit_y-1.36
	var roof_y:=slit_y+.79
	var pad:=size*.94
	for i in 8:
		var a:=edges[i]*pad
		var b:=edges[(i+1)%8]*pad
		rooms.furniture.tri(Vector3.UP*floor_y,b+Vector3.UP*floor_y,a+Vector3.UP*floor_y,wood)
		rooms.furniture.tri(Vector3.UP*roof_y,a+Vector3.UP*roof_y,b+Vector3.UP*roof_y,wood.darkened(.24))
	# Central instrument shaft blocks a through-view of the bright sky in the
	# opposing slit, while each approach still sees the same room furnishings.
	rooms.furniture.box(Vector3(0.,(roof_y+floor_y)*.5,0.),Vector3(.50,roof_y-floor_y,.50),Color("#4e3b32"))
	var stand:=Vector3(size*.34,floor_y+.63,-size*.15)
	var desk:=Vector3(-size*.26,floor_y+.78,size*.21)
	rooms.furniture.box(stand,Vector3(.42,1.26,.42),wood.darkened(.23))
	rooms.furniture.box(stand+Vector3.UP*.71,Vector3(.58,.16,.58),Color("#c28b51"))
	rooms.furniture.box(desk,Vector3(.89,.11,.62),wood)
	for x:float in [-.38,.38]:
		for z:float in [-.24,.24]:
			rooms.furniture.box(desk+Vector3(x,-.39,z),Vector3(.08,.78,.08),wood.darkened(.3))
	rooms.furniture.box(desk+Vector3(-.14,.11,.03),Vector3(.34,.094,.44),Color("#a79879"))
	rooms.furniture.box(desk+Vector3(.25,.22,-.08),Vector3(.23,.35,.25),Color("#c79354"))


func _watch_course(p: Node3D, at: Vector3, bottom: float, top: float, h: float,
		mat: Material, skew: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments=8
	mesh.rings=2
	mesh.bottom_radius=bottom
	mesh.top_radius=top
	mesh.height=h
	m.mesh=mesh
	m.material_override=mat
	m.position=at
	m.rotation.y=skew
	p.add_child(m)
	return m


func _watch_strut(p: Node3D, a: Vector3, b: Vector3, old: float, next: float, mat: Material) -> void:
	var run:=b-a
	var member:=_watch_course(p,(a+b)*0.5,old,next,run.length()+0.025,mat,0.0)
	member.basis=Basis(Quaternion(Vector3.UP,run.normalized()))


func _ember_material(c: Color,e:float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=0.73
	m.emission_enabled=e>0.0
	m.emission=c
	m.emission_energy_multiplier=e
	return m


func _mine_door(at: Vector3, out: Vector3, level) -> void:
	var yaw := atan2(out.x, out.z)
	for p in [[Vector3(-3.6, 0, -0.5), "rocks_b", 6.0], [Vector3(3.6, 0, -0.5), "rocks_c", 6.0], [Vector3(0, 4.4, -1.2), "rocks_a", 9.0]]:
		var offset: Vector3 = p[0]
		var rock := Kit.place(self, p[1], at + offset.rotated(Vector3.UP, yaw), yaw, p[2], "box")
		# Full kit bounds run into the air inside the arch. Clip the inner
		# edge back to the tunnel wall, preserving the outer solid flanks.
		if rock and offset.x != 0.0:
			_clear_portal_lane(rock, offset.x)
	tunnel_end = preload("res://scripts/jade_bores.gd").GLOOM[-1]
	var green := OmniLight3D.new(); green.light_color = Color(0.3, 1.0, 0.45); green.light_energy = 1.6; green.omni_range = 7.0
	green.position = at + out * 0.8 + Vector3(0, 2.0, 0); add_child(green)


func _clear_portal_lane(rock: Node3D, offset_x: float) -> void:
	var side := signf(offset_x)
	var inner := side * 2.25 # the Passage sidewalls are at +/- 2.2
	for child in rock.get_children():
		if not child is CollisionShape3D or not child.shape is BoxShape3D:
			continue
		var size: Vector3 = child.shape.size
		var outer: float = offset_x + child.position.x + side * size.x * .5
		if (outer - inner) * side <= 0.0:
			child.disabled = true
			continue
		size.x = absf(outer - inner)
		child.position.x = (outer + inner) * .5 - offset_x
		child.shape.size = size


func _ash() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name="LooseAshFlakes"
	p.position=c+Vector3(0,14.8,0)
	p.amount=188
	p.lifetime=8.9
	p.preprocess=8.7
	p.randomness=0.68
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(r*1.05,4.0,r*1.08)
	p.direction=Vector3(0.75,-0.50,0.42).normalized()
	p.spread=34.0
	p.initial_velocity_min=0.73
	p.initial_velocity_max=2.2
	p.gravity=Vector3(0.46,-0.53,0.21)
	p.scale_amount_min=0.34
	p.scale_amount_max=1.39
	p.angle_min=-160.0
	p.angle_max=160.0
	p.angular_velocity_min=-70.0
	p.angular_velocity_max=72.0
	var fade:=Gradient.new()
	fade.set_color(0,Color(0.41,0.35,0.33,0.0))
	fade.add_point(0.27,Color(0.56,0.49,0.44,0.75))
	fade.add_point(0.63,Color(0.39,0.33,0.28,0.58))
	fade.set_color(3,Color(0.38,0.35,0.33,0.0))
	p.color_ramp=fade
	var q:=QuadMesh.new()
	q.size=Vector2(0.15,0.103)
	var m:=StandardMaterial3D.new()
	m.albedo_texture=_ash_skin()
	m.vertex_color_use_as_albedo=true
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	q.material=m
	p.mesh=q
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static var _flake_skin: Texture2D
static func _ash_skin() -> Texture2D:
	if _flake_skin:
		return _flake_skin
	const SIDE:=24
	var im:=Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var p:=Vector2((float(x)+0.5)/SIDE,(float(y)+0.5)/SIDE)*2.0-Vector2.ONE
			var angle:=p.angle()
			var limit:=0.69+0.12*sin(angle*3.0+0.72)+0.087*cos(angle*8.0-0.9)
			var edge:=1.0-smoothstep(limit-0.15,limit+0.045,(p*Vector2(0.86,1.16)).length())
			var shade:=0.83+0.12*sin(x*1.28+y*1.63)
			im.set_pixel(x,y,Color(shade,shade,shade,edge))
	_flake_skin=ImageTexture.create_from_image(im)
	return _flake_skin


func _embers() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.name = "Embers"
	p.position = c; p.amount = 82; p.lifetime = 4.0
	var q := QuadMesh.new(); q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.55, 0.15); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(r * 0.8, 0.5, r * 0.8)
	p.direction = Vector3.UP; p.spread = 25.0; p.initial_velocity_min = 1.0; p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, 0.4, 0)
	return p


func _process(dt: float) -> void:
	var m = get_tree().root.get_node_or_null("Main")
	if m == null or not m.has_method("all_pets"):
		return
	var near: Node3D = null; var nd := INF
	for p in m.all_pets():
		if not is_instance_valid(p):
			continue
		var d: float = p.global_position.distance_to(c)
		if d < nd:
			nd = d; near = p
		for pool in lava_pools:                                          # step in the lava: OW, up you go
			var q: Vector3 = pool[0]
			if Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() < pool[1] and p.global_position.y < c.y + 0.6:
				var t := Time.get_ticks_msec() / 1000.0
				if t - _ow.get(p, -9.0) > 0.6:
					_ow[p] = t
					scorched += 1
					p.velocity.y = HOT
					var out := Vector3(p.global_position.x - q.x, 0, p.global_position.z - q.z).normalized()
					p.velocity.x = out.x * 5.0; p.velocity.z = out.z * 5.0
					if p.speech:
						p.speech.say(["HOT HOT HOT!", "OW OW OW!", "My hooves!", "*sizzle*"][randi() % 4])
	if eye and near and nd < r * 3.0:                                     # the Eye turns to watch the nearest of you
		var want := near.global_position - eye.global_position
		var yaw := atan2(want.x, want.z)
		eye.rotation.y = lerp_angle(eye.rotation.y, yaw, minf(1.0, dt * 1.5))
