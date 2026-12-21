extends StaticBody3D
## The Glacier River's original west-bank anchor and Kit collision envelope.
## Local X follows the current. Only the wooden drum turns, never the bearings.
const Art := preload("res://scripts/dock_harbor_art.gd")
const SIZE := Vector3(3.2,3.318305,1.998509)
const AXLE := Vector3(0,1.81,-.40)
const RADIUS := 1.48
const BLADES := 20
var rotor := Art.new()
var angular_speed := .0
var spray: CPUParticles3D


func build(at: Vector3, downstream: Vector2, flow: float) -> StaticBody3D:
	name = "Kit_water_wheel"
	position = at
	rotation.y = atan2(-downstream.y,downstream.x)
	var bounds := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	bounds.position.y = SIZE.y*.5
	bounds.shape = box
	add_child(bounds)
	var frame := Art.new()
	add_child(frame)
	rotor.name = "PaddleDrum"
	rotor.position = AXLE
	add_child(rotor)
	var beam := Mats.dark_wood()
	var oak := Mats.wood()
	var red := Mats.lacquer()
	var bronze := Art._finish(Color("d4974f"),.42,.44)
	var iron := Art._finish(Color("394045"),.56,.42)
	var snow := Art._finish(Color("ebf6fc"),.96)
	var parallel := Basis(Vector3.RIGHT,PI*.5)
	for sign_ in [-1.,1.]:
		var depth: float = AXLE.z+sign_*.52
		var journal := Vector3(0,AXLE.y,depth)
		for side in [-1.,1.]:
			var foot := Vector3(side*.98,-.62,depth)
			frame.strut(foot,journal,Vector2(.18,.23),beam)
			frame.box(foot+Vector3.UP*.72,Vector3(.42,1.46,.31),beam)
			frame.box(foot+Vector3.UP*1.24,Vector3(.45,.13,.33),iron)
		frame.box(Vector3(0,.64,depth),Vector3(2.61,.22,.2),oak)
		frame.box(journal,Vector3(.69,.46,.20),beam)
		frame.round_piece(journal,.247,.26,bronze,1.,parallel)
		frame.round_piece(journal,.147,.313,iron,1.,parallel)
		frame.box(journal+Vector3.UP*.291,Vector3(.72,.079,.24),snow)
	# A short lantern arm over the bank-side bearing. Keep the delivery
	# deck and both player approaches outside this module.
	frame.box(Vector3(-1.24,1.68,.59),Vector3(.2,4.78,.23),beam)
	frame.box(Vector3(-1.24,3.99,-.055),Vector3(.25,.18,1.74),red)
	frame.box(Vector3(-1.24,4.10,-.055),Vector3(.28,.092,1.67),snow)
	frame.strut(Vector3(-1.24,3.21,.6),Vector3(-1.24,3.97,-.05),Vector2(.115,.115),oak)
	for y in [2.95,3.84]:
		frame.box(Vector3(-1.24,y,.59),Vector3(.255,.096,.27),bronze)
	add_child(HangingLantern.new().build(Vector3(-1.24,3.91,-.78),.32))
	frame.flush("TrestlesAndBearings")
	rotor.round_piece(Vector3.ZERO,.20,1.04,oak,1.,parallel)
	for i in BLADES:
		var angle := TAU*i/BLADES
		var axes := Basis(Vector3.BACK,angle)
		var tip := axes.x*1.335
		var next := tip.rotated(Vector3.BACK,TAU/BLADES)
		for side in [-1.,1.]:
			var z: Vector3 = Vector3.BACK*.306*side
			rotor.strut(tip+z,next+z,Vector2(.125,.161),beam)
			if i%2==0:
				rotor.strut(z,tip+z,Vector2(.126,.106),oak)
				rotor.round_piece(tip+z*1.23,.054,.058,bronze,1.,parallel)
		rotor.box(axes.x*(RADIUS-.115),Vector3(.23,.065,.76),oak,axes)
		rotor.box(axes.x*(RADIUS-.022),Vector3(.046,.076,.79),iron,axes)
	rotor.flush("WheelAndRivets")
	angular_speed = clampf(.42*flow/RADIUS,.38,1.22)
	# Paddles emerge where the rim cuts the surveyed water level.
	var wet_depth := AXLE.y-.9
	var outlet := sqrt(RADIUS*RADIUS-wet_depth*wet_depth)
	spray = WaterFx.current_spray(self,Vector3(outlet,.94,AXLE.z),.48,Vector3.RIGHT,2.7)
	spray.emission_box_extents.z = .12
	spray.amount = 10
	spray.lifetime = .36
	spray.visibility_range_end = 52.
	return self


func _process(delta: float) -> void:
	rotor.rotate_z(delta*angular_speed)
