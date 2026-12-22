extends Node3D
## Upper cascade rendering only. The original FLOW, contact samples, and
## channel under the crossing still belong to HighLakeAdventure.
const LAND := preload("res://scripts/high_lake_landform.gd")
const WATER := preload("res://shaders/high_lake_water.gdshader")
const WIDTH := [0.90, 2.65, 9.35, 10.55, 9.40, 5.90, 4.05]
const BRIDGE_FACING := Vector3(.986,0,.168)
const ROWS := 18
const COLS := 31

func build(terrain) -> Node3D:
	name = "GrandMeltwaterFace"
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := PackedVector3Array()
	var widths := PackedFloat32Array()
	for span in 6:
		var a: Vector3 = LAND.FLOW[span]
		var b: Vector3 = LAND.FLOW[span+1]
		var corner_a: Vector3 = LAND.FLOW[maxi(0,span-1)]
		var corner_b: Vector3 = LAND.FLOW[mini(6,span+2)]
		var start_tangent := (b-corner_a)*0.46
		var end_tangent := (corner_b-a)*0.46
		for j in ROWS:
			var t := float(j)/ROWS
			var at := a.bezier_interpolate(a+start_tangent/3.0,b-end_tangent/3.0,b,t)
			at.y = lerpf(a.y,b.y,t) # no uphill spline overshoot
			rows.append(at)
			widths.append(lerpf(WIDTH[span],WIDTH[span+1],smoothstep(0.,1.,t)))
	rows.append(LAND.FLOW[6])
	widths.append(WIDTH[6])
	var distance := 0.0
	var wetted_rows := 0
	for i in rows.size():
		var at := rows[i]
		var prev := rows[maxi(0,i-1)]
		var heading := rows[mini(rows.size()-1,i+1)]-prev
		var crossflow := Vector3(-heading.z,0.,heading.x).normalized()
		var steep := smoothstep(.27,.63,-heading.normalized().y)
		var p := float(i)/ROWS
		var full_face := smoothstep(1.50,2.16,p)*(1.-smoothstep(4.4,5.16,p))
		var right := crossflow.lerp(BRIDGE_FACING.cross(Vector3.UP)*-1.0,full_face).normalized()
		distance += at.distance_to(prev)
		var body := smoothstep(.35,1.93,p)*(1.0-smoothstep(4.88,6.0,p))
		var count := 0
		for j in COLS:
			var u := float(j)/(COLS-1)
			var x := u*2.0-1.0
			var edge := 1.0-smoothstep(.71,1.0,absf(x))
			var w := widths[i]*(1.0+.067*sin(distance*.43)+.04*cos(distance*.82))
			var q := at + right*x*w
			# Convex water bulges forward on the drop. Displacement fades
			# into the stock head/tail rather than doubling all the water.
			var bulge:=body*steep*(.82+edge*1.36+2.45*sin(PI*clampf((p-1.78)/3.6,0.,1.)))
			q += BRIDGE_FACING*bulge
			q.z += full_face*2.35
			q.y += body*(.14+.49*steep)+sin(distance*.54+x*13.)*.08*steep
			var bed: float = terrain.land_face_y(q.x,q.z)
			var grounded := smoothstep(-.08,.49,q.y-bed)
			var curtain := smoothstep(.51,.84,sin(x*8.0+sin(distance*.23)*.27)*.5+.5)
			var cover := edge*body*grounded*(.92-.21*curtain*absf(x))
			if cover>.25: count+=1
			mesh.set_uv(Vector2(u,distance*.84))
			mesh.set_color(Color(.22,1.,steep,cover))
			mesh.add_vertex(q)
		if count > 14:
			wetted_rows += 1
	for i in rows.size()-1:
		for j in COLS-1:
			var a := i*COLS+j
			for k in [a,a+1,a+COLS,a+1,a+COLS+1,a+COLS]:
				mesh.add_index(k)
	mesh.generate_normals()
	var finish := ShaderMaterial.new()
	finish.shader = WATER
	finish.set_shader_parameter("whitewater_gain", 2.58)
	finish.set_shader_parameter("meltwater_curtain", .94)
	finish.set_shader_parameter("upwell", LAND.TOE)
	finish.render_priority=1
	var sheet := MeshInstance3D.new()
	sheet.name="LuminousSnowmeltCurtain"
	sheet.mesh=mesh.commit()
	sheet.material_override=finish
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	set_meta("wetted_rows",wetted_rows)
	set_meta("front_toward_bridge",BRIDGE_FACING)
	add_child(preload("res://scripts/high_lake_escarpment.gd").new().build(terrain))
	_impact()
	return self

func _impact() -> void:
	var at:Vector3=LAND.FLOW[5]+Vector3(0.76,.18,.25)
	var wake:=WaterFx.splash(self,at,8.15,"water",Vector3(.84,0,.55),false)
	var drops:=wake.get_node_or_null("Droplets") as CPUParticles3D
	if drops:
		drops.amount=27
		drops.emission_box_extents=Vector3(2.85,.12,1.2)
	var mist:=wake.get_node_or_null("Mist") as CPUParticles3D
	if mist:
		mist.amount=16
		mist.emission_box_extents=Vector3(3.0,.14,1.8)
		mist.initial_velocity_min=.78
		mist.initial_velocity_max=1.48
	# The feeder was raised eight metres. Attach the drifting mist above
	# the new water surface rather than under the channel.
	var drift:=WaterFx.splash(self,Vector3(-88.,LAND.TOE_Y+.30,-817.0),5.6,"water",BRIDGE_FACING,false)
	drift.name="BridgewardMist"
	# The drifting plume is a visual and audio cue, not a water collider.
	for child:Node in drift.get_children():
		if child.name!="Mist": child.queue_free()
	var spray:=drift.get_node("Mist") as CPUParticles3D
	spray.amount=23
	spray.lifetime=5.4
	spray.preprocess=5.4
	var billow:=spray.mesh.duplicate() as QuadMesh
	var haze:=billow.material.duplicate() as ShaderMaterial
	haze.set_shader_parameter("mist_density",.32)
	billow.material=haze
	spray.mesh=billow
	spray.direction=Vector3(.91,.40,.11).normalized()
	spray.spread=16.0
	spray.gravity=Vector3(0.,.09,0.)
	spray.initial_velocity_min=3.3
	spray.initial_velocity_max=4.9
	spray.scale_amount_min=2.5
	spray.scale_amount_max=5.5
	spray.emission_box_extents=Vector3(2.3,.52,5.0)
	var opacity:=Gradient.new()
	opacity.set_color(0,Color(1.,1.,1.,.47))
	opacity.add_point(.45,Color(1.,1.,1.,.63))
	opacity.add_point(.80,Color(1.,1.,1.,.39))
	opacity.set_color(opacity.get_point_count()-1,Color(1.,1.,1.,0.))
	spray.color_ramp=opacity
	for slot in ["Ring0","Ring1","Ring2"]:
		var foam:=wake.get_node_or_null(slot) as Node3D
		if foam: foam.hide() # do not stack a second landing ring on the stock wave
