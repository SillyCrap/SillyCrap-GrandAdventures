extends RefCounted
## Across the Cloud Dock ravine. These are scenery, not two more transit stops.
const HARBOR_ART := preload("res://scripts/dock_harbor_art.gd")
const SKY := preload("res://scripts/bear_summit_sky.gd")
const WEST := Vector3(92.0, 63.1, -119.5)
const EAST := Vector3(131.5, 79.4, -120.4)


static func attach(parent: Node3D, surface: Terrain = null) -> Node3D:
	var background := Node3D.new()
	background.name = "FarCliffViewingDocks"
	parent.add_child(background)
	var rock := HARBOR_ART._finish(Color(0.26,0.29,0.31),0.94)
	var wood := HARBOR_ART._finish(Color(0.32,0.21,0.17),0.98)
	var trim := HARBOR_ART._finish(Color(0.49,0.20,0.13),0.83)
	var roof := HARBOR_ART._finish(Color(0.18,0.29,0.31),0.89)
	var glow := HARBOR_ART._finish(Color(1.0,0.53,0.17),0.81)
	glow.emission_enabled = true
	glow.emission = Color(0.72,0.28,0.072)
	glow.emission_energy_multiplier = 0.78
	var sampled := surface != null and not surface.heights.is_empty()
	var vertices := surface.visual_surface_vertices() if sampled else PackedVector3Array()
	var sh := Shader.new()
	sh.code = SKY.DOLPHIN_SKIN
	var dolphin_skin := ShaderMaterial.new()
	dolphin_skin.shader = sh
	_wharf(background,surface,vertices,WEST,6.45,false,[rock,wood,trim,roof,glow],dolphin_skin)
	_wharf(background,surface,vertices,EAST,5.35,true,[rock,wood,trim,roof,glow],dolphin_skin)
	return background


static func _wharf(root: Node3D, ground: Terrain, vertices: PackedVector3Array, o: Vector3,
		w: float, twin: bool, mat: Array, dolphin_skin: Material) -> void:
	var art := HARBOR_ART.new()
	art.name = "HighSignalDock" if twin else "LowFreightPerch"
	# The back of the deck meets the rock; the visible baskets and roof stay
	# forward of the shoulder. Use the visual triangles if the game supplied them.
	if ground != null and not ground.heights.is_empty():
		for at: float in [-w+1.1,0,w-1.1]:
			o.y = maxf(o.y,ground.visual_surface_y(o.x+at,o.z-2.05,vertices)+0.83)
	art.position = o
	root.add_child(art)
	art.set_process(false)
	var rock: Material = mat[0]
	var wood: Material = mat[1]
	var trim: Material = mat[2]
	var roof: Material = mat[3]
	var glow: Material = mat[4]
	art.box(Vector3(0,-0.28,0.64),Vector3(w*2,0.56,7.0),wood)
	art.box(Vector3(0,-0.75,3.86),Vector3(w*2.08,0.40,0.48),trim)
	art.strut(Vector3(-w+0.12,1.14,3.84),Vector3(w-0.12,1.14,3.84),Vector2(0.15,0.18),wood)
	for i in 5:
		var x := lerpf(-w+0.18,w-0.18,float(i)*0.25)
		art.box(Vector3(x,0.62,3.84),Vector3(0.27,1.27,0.27),wood)
		if i%2 == 1:
			art.box(Vector3(x,1.45,3.84),Vector3(0.38,0.39,0.38),glow)
	for x: float in [-w*0.77,0,w*0.77]:
		var seat := Vector3(x,-6.1,-2.25)
		if ground != null and not ground.heights.is_empty():
			seat.y = minf(-2.45,ground.visual_surface_y(o.x+x,o.z+seat.z,vertices)-o.y-0.91)
		art.box(seat+Vector3.UP*0.29,Vector3(1.34,1.02,1.23),rock)
		art.strut(seat,Vector3(x,-0.53,3.62),Vector2(0.49,0.52),wood)
		art.strut(seat.lerp(Vector3(x,-0.53,3.62),0.42),Vector3(x,-0.61,0.35),Vector2(0.30,0.37),wood)
		art.strut(Vector3(x,-0.53,-2.73),Vector3(x,-0.53,3.82),Vector2(0.39,0.41),trim)
	var hall := Vector3(-1.25 if twin else -2.03,0,1.52)
	for x: float in [-2.35,2.35]:
		for z: float in [-1.48,1.58]:
			art.box(hall+Vector3(x,1.78,z),Vector3(0.38,3.56,0.43),trim)
			art.strut(hall+Vector3(x,2.81,z),hall+Vector3(x*0.77,3.13,z),
				Vector2(0.18,0.18),wood)
	art.box(hall+Vector3(0,1.81,-1.43),Vector3(4.63,3.57,0.24),wood)
	art.working_roof(hall+Vector3.UP*3.46,
		[Vector2(-3.04,0.35),Vector2(-2.56,0.1),Vector2(-1.38,0.67),Vector2(0,1.52),
		Vector2(1.38,0.67),Vector2(2.56,0.1),Vector2(3.04,0.35)],2.05,roof,trim,0)
	if twin:
		art.working_roof(hall+Vector3.UP*4.97,
			[Vector2(-1.63,0.17),Vector2(-1.20,0.06),Vector2(0,0.82),Vector2(1.2,0.06),
			Vector2(1.63,0.17)],1.29,roof,trim,0)
		art.box(hall+Vector3(0,4.5,0.94),Vector3(1.05,0.38,0.13),glow)
	for x in [-1.66,1.66]:
		art.box(hall+Vector3(x,2.62,1.70),Vector3(0.33,0.39,0.32),glow)
	var crane := Vector3(w-1.16,0,1.15)
	art.box(crane+Vector3.UP*0.25,Vector3(1.37,0.50,1.43),rock)
	art.strut(crane+Vector3.UP*0.30,crane+Vector3.UP*(6.5 if twin else 5.3),Vector2(0.42,0.46),wood)
	var hook := crane+Vector3(-0.24,6.02 if twin else 4.97,5.3)
	art.strut(crane+Vector3.UP*4.40,hook,Vector2(0.32,0.39),trim)
	art.strut(crane+Vector3.UP*2.83,hook.lerp(crane+Vector3.UP*4.40,0.36),Vector2(0.21,0.22),wood)
	art.strut(hook+Vector3.DOWN*0.13,hook+Vector3.DOWN*(2.2 if twin else 1.65),Vector2(0.08,0.08),wood)
	art.box(hook+Vector3.DOWN*(2.35 if twin else 1.80),Vector3(0.32,0.35,0.32),trim)
	var dolphin_site := Vector3(10.0 if twin else -8.7,-0.75,15.25 if twin else 13.25)
	var flight := ScenicFlight.new()
	flight.name = "FarHarborFlight"
	flight.berth = dolphin_site
	flight.east = twin
	art.add_child(flight)
	var dolphin := MeshInstance3D.new()
	dolphin.name = "MooredSkyDolphinSilhouette"
	dolphin.mesh = SKY._dolphin_lod()
	dolphin.material_override = dolphin_skin
	dolphin.position = Vector3.ZERO
	dolphin.scale = Vector3.ONE*(11.2 if twin else 12.8)
	dolphin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flight.add_child(dolphin)
	var saddle := dolphin_site+Vector3.UP*2.0
	var basket := HARBOR_ART.new()
	flight.add_child(basket)
	basket.set_process(false)
	basket.box(Vector3.UP*2.0,Vector3(2.25,0.44,2.35),wood)
	basket.box(Vector3(-0.65,2.4,0),Vector3(0.94,0.55,1.4),trim)
	basket.flush("DistantFerryHarness")
	(basket.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tethers := HARBOR_ART.new()
	tethers.name = "TiedOnlyAtBerth"
	art.add_child(tethers)
	tethers.set_process(false)
	var rope := HARBOR_ART._finish(Color(0.48,0.34,0.23),0.99)
	for i: float in [-1.0,1.0]:
		var origin := Vector3((w-0.98)*(1.0 if twin else -1.0)+i*0.58,0.90,3.69)
		var eye := saddle+Vector3(i*0.74,-0.16,-0.42).rotated(Vector3.UP,-1.28 if twin else 1.86)
		var slack := origin.lerp(eye,0.51)-Vector3.UP*0.68
		tethers.strut(origin,slack,Vector2(0.10,0.10),rope)
		tethers.strut(slack,eye,Vector2(0.10,0.10),rope)
	tethers.flush("CatenaryMooringLines")
	(tethers.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flight.tethers = tethers
	flight.update_pose(31.0 if twin else 0.0)
	if ground != null and not ground.heights.is_empty():
		_cliff_trail(art,ground,vertices,o,w,twin,rock,wood)
	art.flush("ShadowlessDistantArchitecture")
	for node in art.get_children():
		var silhouette := node as MeshInstance3D
		if silhouette:
			silhouette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A narrow track skirts the left/right endpoint, then recedes behind its
## own shoulder. No branch leads toward the playable dock across the gorge.
static func _cliff_trail(art, ground: Terrain, verts: PackedVector3Array, o: Vector3,
		w: float, twin: bool, rock: Material, wood: Material) -> void:
	var side := 1.0 if twin else -1.0
	var marks := PackedVector2Array([Vector2(side*(w-1.06),-1.88), Vector2(side*(w+2.5),-2.7),
		Vector2(side*(w+5.4),-4.1),Vector2(side*(w+7.7),-6.4),
		Vector2(side*(w+10.75),-9.1),Vector2(side*(w+12.0),-12.65)])
	var trail := SurfaceTool.new()
	trail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clay := HARBOR_ART._finish(Color(0.52,0.41,0.29),1.0)
	clay.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail.set_material(clay)
	for i in marks.size()-1:
		var a := marks[i]
		var b := marks[i+1]
		var along := b-a
		var cross := Vector2(-along.y,along.x).normalized()
		var count := ceili(along.length()/0.46)
		for j in count:
			var corners: Array[Vector3] = []
			for f: float in [float(j)/count,float(j+1)/count]:
				var p := a.lerp(b,f)
				var width := 0.79 if i<marks.size()-2 else lerpf(0.79,0.09,f)
				for edge: float in [-1.0,1.0]:
					var q := p+cross*width*edge
					var y := ground.visual_surface_y(o.x+q.x,o.z+q.y,verts) - o.y + 0.11
					if i==marks.size()-2:
						y-=smoothstep(0.54,1.0,f)*0.29
					corners.append(Vector3(q.x,y,q.y))
			for q: int in [0,2,1,1,2,3]:
				trail.add_vertex(corners[q])
		if i in [1,2,3]:
			var q := a+Vector2(0,0.96)
			var y := ground.visual_surface_y(o.x+q.x,o.z+q.y,verts)-o.y
			art.box(Vector3(q.x,y+0.24,q.y),Vector3(0.64,0.8,0.62),rock)
			art.box(Vector3(q.x,y+0.69,q.y),Vector3(0.19,0.92,0.21),wood)
	trail.generate_normals()
	var path := MeshInstance3D.new()
	path.name = "TrackBehindTheRidge"
	path.mesh = trail.commit()
	art.add_child(path)

## Fixed scenic choreography, not ferry/game state. The near ships have
## separate navigation and are never touched by these high, outer loops.
class ScenicFlight extends Node3D:
	const PERIOD := 86.0
	const MOORED := 17.0
	const TIMES := [0.0, 12.0, 28.0, 44.0, 59.0, 69.0]
	var berth := Vector3.ZERO
	var east := false
	var tethers: Node3D
	var elapsed := 0.0

	func _process(dt: float) -> void:
		elapsed = fposmod(elapsed+dt,PERIOD)
		update_pose(elapsed+(31.0 if east else 0.0))

	func path(time: float) -> Vector3:
		var t := fposmod(time,PERIOD)
		if t <= MOORED:
			return berth
		var side := 1.0 if east else -1.0
		var points: Array[Vector3] = [
			Vector3.ZERO,Vector3(side*9.8,5.2,11.4),Vector3(side*24.0,10.4,27.2),
			Vector3(side*13.0,7.8,36.0),Vector3(side*-3.45,3.45,18.05),Vector3.ZERO]
		# Zero arrival/departure tangents ease into the berth without a snap.
		var tangents: Array[Vector3] = [Vector3.ZERO,Vector3(side*1.29,0.45,1.15),
			Vector3(side*0.03,0.04,0.91),Vector3(side*-1.34,-0.32,-0.31),
			Vector3(side*-0.13,-0.39,-1.76),Vector3.ZERO]
		var f := t-MOORED
		for i in TIMES.size()-1:
			if f > TIMES[i+1]:
				continue
			var step: float = TIMES[i+1]-TIMES[i]
			var u: float = clampf((f-TIMES[i])/step,0,1)
			var u2: float = u*u
			var u3: float = u2*u
			return berth+points[i]*(2*u3-3*u2+1)+tangents[i]*step*(u3-2*u2+u) 				+points[i+1]*(-2*u3+3*u2)+tangents[i+1]*step*(u3-u2)
		return berth

	func update_pose(time: float) -> void:
		var t := fposmod(time,PERIOD)
		var dock_yaw := -1.28 if east else 1.86
		position = path(t)
		if tethers:
			tethers.visible = t <= MOORED
		if t <= MOORED:
			rotation = Vector3(0,dock_yaw,0)
			return
		var tangent := path(t+0.07)-path(t-0.07)
		var moving_yaw := atan2(tangent.x,tangent.z)
		var yaw_weight := smoothstep(MOORED,MOORED+6.0,t)*(1.0-smoothstep(PERIOD-7.5,PERIOD,t))
		var path_yaw := lerp_angle(dock_yaw,moving_yaw,yaw_weight)
		var toward := path(t+1.3)-path(t)
		var bend := 0.0
		if toward.length_squared()>0.00001 and tangent.length_squared()>0.00001:
			bend = wrapf(atan2(toward.x,toward.z)-moving_yaw,-PI,PI)
		var pitch := -atan2(tangent.y,maxf(0.005,tangent.slide(Vector3.UP).length()))
		rotation = Vector3(clampf(pitch,-0.24,0.24)*yaw_weight,path_yaw,
			clampf(bend*0.80,-0.20,0.20)*yaw_weight)
