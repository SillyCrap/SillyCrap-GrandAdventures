extends Node3D
## Walls and crown use the same triangles as the visible rock lining.
## The actual mountain roof, air cut and paved floor are owned separately.
const SOUTH_WET:=preload("res://scripts/high_lake_south_wet_plan.gd")
const BORE:=preload("res://scripts/jade_bores.gd")
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const HALF_WIDTH:=2.17
const SPRINGING:=1.64
const RISE:=1.94
const SEGMENTS:=14
var _rows:=PackedVector3Array()
var _sides:=PackedVector3Array()
var _shoulder_faces:=PackedVector3Array()

func build(terrain) -> Node3D:
	name="HighLakeSouthWetPassage"
	_rows=BORE.line(SOUTH_WET.KNOTS)
	if _rows.size()<4:return self
	var shell:=PAINT.new()
	var thresholds:=PAINT.new()
	var hardware:=PAINT.new()
	var old:=PackedVector3Array()
	var trough:=SurfaceTool.new()
	trough.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walked:=0.0
	var first_point:=_rows[0]
	var final_point:=_rows[-1]
	var water_fx:=WaterFx.dripper(self,"water")
	var lamp_marks:=[1,3,5,8,10,12]
	for i in _rows.size():
		var p:=_rows[i]
		var tangent:=(_rows[mini(i+1,_rows.size()-1)]-_rows[maxi(i-1,0)]).slide(Vector3.UP).normalized()
		var side:=tangent.cross(Vector3.UP)
		_sides.append(side)
		if i>0:walked+=p.distance_to(_rows[i-1])
		var span:=1.0-smoothstep(0.,2.7,minf(p.distance_to(first_point),p.distance_to(final_point)))
		var ring:=_ring(p,side,walked,span)
		if not old.is_empty():
			for j in ring.size()-1:
				var middle:Vector3=(old[j]+ring[j]+ring[j+1]+old[j+1])*.25
				var inside:=(_rows[i-1]+p)*.5+Vector3.UP*1.19-middle
				var tint:=Color("#687278").lightened(.066*sin(i*1.9+j*.69))
				_face(shell,old[j],ring[j],ring[j+1],old[j+1],inside,tint)
		if i==0 or i==_rows.size()-1:
			var outward:=tangent*(-1.0 if i==0 else 1.0)
			_jamb(thresholds,terrain,p,side,ring,outward)
		if i in lamp_marks:
			var order:=lamp_marks.find(i)
			_install_lantern(hardware,p,side,tangent,order)
		old=ring
	var vault:=shell.install(self,"BrokenWetSchistVault",_vault_finish(),false)
	# The authored strip only joins successive open rings. It has no
	# floor or portal caps, so the existing sloped sidewalk stays sole
	# footing; two-sided rock prevents entry from adjacent terrain voids.
	var body:=StaticBody3D.new()
	body.name="VaultWallAndCeiling"
	var shape:=vault.mesh.create_trimesh_shape()
	shape.backface_collision=true
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	body.add_child(hit)
	add_child(body)
	_rock_subfloor(terrain)
	var spots:=[[2,-1.0,1.52,.38,.73],[4,1.0,1.48,.44,.92],[6,-1.0,1.51,.45,.98],
		[8,1.0,1.41,.48,1.05],[10,-1.0,1.52,.42,.94],[12,1.0,1.51,.38,.80]]
	for n in spots.size():
		_edge_puddle(water_fx,trough,spots[n],n,n in [1,3,4])
	set_meta("puddle_count",spots.size())
	set_meta("hanging_lantern_count",lamp_marks.size())
	thresholds.install(self,"BeddedNaturalStoneJambs",Mats.jade_watergate_stone("arch"),true)
	hardware.install(self,"IronLanternBrackets",null,false)
	var puddles:=MeshInstance3D.new()
	puddles.name="ThinPavementSeepage"
	trough.generate_normals()
	puddles.mesh=trough.commit()
	puddles.material_override=_wet_finish()
	puddles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puddles)
	set_meta("clear_walk_width",3.40)
	set_meta("crown_clearance",SPRINGING+RISE)
	set_meta("vault_sections",_rows.size())
	set_meta("route_length_m",walked)
	set_meta("drip_count",water_fx.drips.size())
	return self

# One continuous floor spans the vault, including both wet shoulders.
# The approach meets it at the first ring; the old overlapping paving
# collider is intentionally removed from the tunnel.
func _rock_subfloor(terrain)->void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:=PackedVector3Array()
	var edges:=PackedVector3Array()
	for i in _rows.size():
		var p:=_rows[i]
		for sign_:float in [-1.,1.]:
			var q:=p+_sides[i]*sign_*2.06
			var authored:=SOUTH_WET.profile(Vector2(q.x,q.z)).y
			# At both portals meet the adjoining paving, not a second raised
			# collision surface. Ease down to the damp shoulder datum.
			var inset:=smoothstep(0.,2.4,minf(p.distance_to(_rows[0]),p.distance_to(_rows[-1])))
			q.y=lerpf(p.y,minf(p.y,authored)-.095,inset)
			edges.append(q)
	# Continue the same collision surface beyond the last open ring.
	# The terrain's carved cells may end a fraction beyond the mouth.
	# An extended, tapered rock apron closes that actual walking gap.
	var exit_curve:=MARKET.rounded_join(MARKET.SOUTH_JOIN[0].slice(5))
	var traveled:=0.0
	var prev:Vector3=_rows[-1]
	for i in range(1,exit_curve.size()):
		var p:Vector3=exit_curve[i]
		traveled+=p.distance_to(prev)
		prev=p
		var axis:Vector3=(exit_curve[mini(i+1,exit_curve.size()-1)]-exit_curve[i-1]).slide(Vector3.UP).normalized()
		var across:=axis.cross(Vector3.UP)
		var blend:=smoothstep(2.3,5.2,traveled)
		var upper:=smoothstep(6.3,9.0,traveled)
		for sign_:float in [-1.,1.]:
			var q:=p+across*sign_*lerpf(2.06,1.33,blend)
			# A single gently climbing apron reaches the exact market
			# paving datum before crossing its edge, rather than ending
			# on rough ground a few metres short of the raised walkway.
			q.y=lerpf(p.y,MARKET.DECK_Y+.014,upper)
			edges.append(q)
	for i in int(edges.size()/2)-1:
		var a:=i*2
		var quad:Array[Vector3]=[edges[a],edges[a+1],edges[a+3],edges[a+2]]
		if (quad[2]-quad[0]).cross(quad[1]-quad[0]).dot(Vector3.UP)<0.:
			quad=[quad[0],quad[3],quad[2],quad[1]]
		for k:int in [0,1,2,0,2,3]:
			var at:=quad[k]
			faces.append(at)
			mesh.set_uv(Vector2(at.x,at.z)*.54)
			mesh.add_vertex(at)
	mesh.generate_normals()
	var view:=MeshInstance3D.new()
	view.name="WetTunnelPaving"
	view.mesh=mesh.commit()
	view.material_override=Mats.jade_watergate_stone("wet")
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	var floor:=StaticBody3D.new()
	floor.name="ContinuousWetTunnelFloor"
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=false
	shape.set_faces(faces)
	_shoulder_faces=faces
	var collider:=CollisionShape3D.new()
	collider.shape=shape
	floor.add_child(collider)
	add_child(floor)

func _ring(p:Vector3,side:Vector3,s:float,flare:float) -> PackedVector3Array:
	var ring:=PackedVector3Array()
	var span:=HALF_WIDTH+.25*flare
	ring.append(p+side*span-Vector3.UP*.36)
	for j in SEGMENTS+1:
		var a:=PI*float(j)/SEGMENTS
		var grain:=sin(s*.91+j*2.13)*.044+sin(s*.46-j*.77)*.067
		var width:=span+.06*pow(sin(a),2.)+grain
		var y:=SPRINGING+pow(sin(a),.77)*(RISE+.20*flare)+grain*.28
		ring.append(p+side*width*cos(a)+Vector3.UP*y)
	ring.append(p-side*span-Vector3.UP*.36)
	return ring

func _jamb(mesh,terrain,p:Vector3,side:Vector3,inner:PackedVector3Array,out:Vector3) -> void:
	var first:=PackedVector3Array()
	var middle:=PackedVector3Array()
	var last:=PackedVector3Array()
	for j in inner.size():
		var unit:=inner[j]-p
		var radial:=Vector3(unit.x,maxf(unit.y,0.)*.76,unit.z).normalized()
		var near:=inner[j]+radial*(.30+.10*sin(j*4.1))-out*.15
		var broad:=inner[j]+radial*(.76+.10*cos(j*2.4))-out*.48
		var skirt:=inner[j]+radial*(1.03+.24*sin(j*1.36))-out*1.08
		var h:float=terrain.land_face_y(skirt.x,skirt.z)
		# A thin apron merges into the real mouth's surrounding rock, not
		# a wall across the path or a detached arch sitting on top of snow.
		skirt.y=minf(skirt.y,h-.14)
		if j==0 or j==inner.size()-1:
			near.y=minf(near.y,p.y-.22)
			broad.y=minf(broad.y,h-.09)
		first.append(near)
		middle.append(broad)
		last.append(skirt)
	for j in inner.size()-1:
		var tint:=Color("#87847b").lightened(.077*sin(j*2.23))
		_face(mesh,inner[j],first[j],first[j+1],inner[j+1],out,tint)
		_face(mesh,first[j],middle[j],middle[j+1],first[j+1],out,tint.darkened(.09))
		_face(mesh,middle[j],last[j],last[j+1],middle[j+1],out,tint.darkened(.16))

func _face(mesh,a:Vector3,b:Vector3,c:Vector3,d:Vector3,front:Vector3,tint:Color)->void:
	if (c-a).cross(b-a).dot(front)>=0.:mesh.quad(a,b,c,d,tint)
	else:mesh.quad(a,d,c,b,tint)

func _install_lantern(hardware,p:Vector3,across:Vector3,tangent:Vector3,order:int)->void:
	var side:=across*(1.0 if order%2==0 else -1.0)
	var hook:=p+side*1.98+Vector3.UP*(2.36+.11*sin(float(order)*1.71))
	var anchor:=hook+side*.45-Vector3.UP*.03
	hardware.box(anchor,Vector3(.27,.36,.24),Color("#554331"),Basis.looking_at(tangent))
	hardware.beam(anchor,hook,.087,.093,Color("#695431"))
	hardware.beam(anchor-Vector3.UP*.19,hook+side*.10,.060,.074,Color("#574438"))
	var lit:=order in [1,3,5]
	var hanging:=HangingLantern.new().build(hook,.39+.05*cos(float(order)*1.8),lit)
	hanging.name="HangingWetPassageLantern%d"%order
	hanging.scale=Vector3.ONE*.80
	for part in hanging.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lit:
		hanging.lamp.shadow_enabled=false
		hanging.lamp.omni_range=5.3
		hanging.lamp.omni_attenuation=1.13
		hanging.lamp.light_color=Color("#ffc784")
	add_child(hanging)

# Get the same three vertices as the real shoulder collider, including its
# bends and crossfall. A film never floats across a low point or clips into
# the visible rock. The original paving can occlude its uphill edge.
func _shoulder_at(at:Vector3)->float:
	for i in range(0,_shoulder_faces.size(),3):
		var a:=_shoulder_faces[i]
		var b:=_shoulder_faces[i+1]-a
		var c:=_shoulder_faces[i+2]-a
		var d:=at-a
		var area:=b.x*c.z-b.z*c.x
		if absf(area)<.0001:continue
		var u:=(d.x*c.z-d.z*c.x)/area
		var v:=(b.x*d.z-b.z*d.x)/area
		if minf(u,v)>=-.001 and u+v<=1.001:return a.y+b.y*u+c.y*v
	return INF

func _edge_puddle(fx:WaterFx,patch:SurfaceTool,spot:Array,seed_:int,drip:bool)->void:
	var i:int=spot[0]
	var side:=_sides[i]*float(spot[1])
	var path:=(_rows[i+1]-_rows[i-1]).slide(Vector3.UP).normalized()
	var center:=_rows[i]+side*float(spot[2])
	var bed:=_shoulder_at(center)
	if not is_finite(bed):return
	center.y=bed+.018
	if drip:fx.add_drip(center+Vector3.UP*2.44,center.y,3.5+float(seed_%3)*.8)
	const SIDES:=22
	var rim:=PackedVector2Array()
	var map:=PackedVector3Array()
	for j in SIDES:
		var a:=TAU*float(j)/SIDES
		var lobes:=1.0+.11*sin(a*3.+seed_)+.065*cos(a*5.-seed_)
		var q:=Vector2(cos(a),sin(a))*lobes
		var at:=center+side*q.x*float(spot[3])+path*q.y*float(spot[4])
		var h:=_shoulder_at(at)
		for k in 5:
			if is_finite(h):break
			q*=.82
			at=center+side*q.x*float(spot[3])+path*q.y*float(spot[4])
			h=_shoulder_at(at)
		at.y=(h if is_finite(h) else bed)+.018
		rim.append(q)
		map.append(at)
	for j in SIDES:
		for k in [-1,j,(j+1)%SIDES]:
			patch.set_uv(Vector2.ZERO if k<0 else rim[k])
			patch.set_color(Color(.77 if drip else .18,float(seed_)*.14,0.,1.))
			patch.set_normal(Vector3.UP)
			patch.add_vertex(center if k<0 else map[k])

static func _vault_finish()->ShaderMaterial:
	var source:=Mats.jade_watergate_stone("wet")
	var f:=source.duplicate() as ShaderMaterial
	# Only this covered lining gets a winter-dry ceiling and vertical
	# wet seams; the shared rock finish stays untouched outdoors.
	var shader:=Shader.new()
	shader.code=source.shader.code.replace("METALLIC = metal * (1.0 - cover);", """
		float seep_wave=vn_s(vec2(wpos.x*4.7+wpos.z*3.8,wpos.y*.24));
		float mineral=vn_s(vec2(wpos.x*.72, wpos.z*.82+wpos.y*.46));
		float wet_streak=smoothstep(.51,.81,seep_wave)*(.40+.60*mineral);
		ALBEDO*=mix(vec3(.96,1.0,1.02),vec3(.66,.79,.83),wet_streak*.63);
		ROUGHNESS=mix(ROUGHNESS,.27,wet_streak*.78);
		SPECULAR=mix(.28,.53,wet_streak);
		METALLIC = metal * (1.0 - cover);""")
	f.shader=shader
	for entry in source.shader.get_shader_uniform_list():
		var parameter:StringName=entry.name
		var value=source.get_shader_parameter(parameter)
		if value!=null:f.set_shader_parameter(parameter,value)
	f.set_shader_parameter("snow",0.)
	f.set_shader_parameter("roughness",.49)
	f.set_shader_parameter("river_slate",false)
	return f

static func _wet_finish()->ShaderMaterial:
	var s:=Shader.new()
	s.code="""
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
void fragment() {
	float r=length(UV);
	float soft=1.-smoothstep(.56,1.10,r);
	float graze=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.);
	float phase=fract(TIME*.60+COLOR.g);
	float wake=exp(-pow((r-phase*.92)*23.,2.))*(1.-phase)*COLOR.r;
	float sway=sin(UV.y*16.+UV.x*8.-TIME*2.0+COLOR.g*14.);
	float filament=exp(-pow((UV.x+.13*sway+sin(COLOR.g*9.)*.25)*10.,2.))*smoothstep(-.7,.38,UV.y);
	vec3 water=mix(vec3(.035,.067,.073),vec3(.35,.48,.51),graze*.79);
	vec3 amber=vec3(.91,.47,.17)*filament*(.23+graze*.43);
	ALBEDO=mix(water,vec3(.63,.78,.79),wake*.68)+amber*.55;
	EMISSION=amber*.32+vec3(.23,.38,.39)*wake*.15;
	ROUGHNESS=.16;
	SPECULAR=.52;
	ALPHA=soft*(.61+.28*graze+.09*wake);
}
"""
	var f:=ShaderMaterial.new()
	f.shader=s
	f.render_priority=2
	return f
