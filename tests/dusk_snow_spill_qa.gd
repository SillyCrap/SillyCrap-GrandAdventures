extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var spill=load("res://scripts/visual/dusk_spill.gd")
	var town=load("res://scripts/town_ext.gd")
	var house: Node3D=town.market_house(6.0,"Cookshop",false)
	root.add_child(house)
	var window:=house.get_node("WindowLightOnSnow") as SpotLight3D
	assert(window!=null and window.is_in_group(spill.GROUP))
	assert((-window.basis.z).y<-.5 and (-window.basis.z).z>.75)
	var lantern=load("res://scripts/props/lantern.gd").new().build(Vector3(0,5.6,0),.6,true)
	var indoors:=OmniLight3D.new()
	indoors.light_energy=.83
	root.add_child(indoors)
	spill.tag(lantern.lamp,.94,2.6,6.65)
	lantern.set_process(false)
	root.add_child(lantern)
	var main=load("res://scripts/main.gd").new()
	main._environment()
	var hud:=CanvasLayer.new()
	var day=load("res://scripts/day_cycle.gd").new().setup(main,hud)
	main.day=day
	day.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(day)
	day.t=0.0
	day._apply()
	assert(absf(window.light_energy-.62)<.001 and absf(lantern.lamp.omni_range-4.6)<.01)
	day.t=.50
	day._apply()
	assert(absf(day.elevation()-3.)<.01 and absf(window.light_energy-2.45)<.01)
	assert(lantern.lamp.omni_range>6.6 and lantern.lamp.light_energy>2.55)
	lantern._process(.05)
	assert(lantern.lamp.light_energy>2.40,"Lantern flicker must not erase dusk light.")
	assert(is_equal_approx(indoors.light_energy,.83),"Don't change untagged lights.")
	day.t=.75
	day._apply()
	assert(absf(window.light_energy-.62)<.01 and absf(lantern.lamp.omni_range-4.6)<.01)
	assert(not window.shadow_enabled and window.distance_fade_enabled)
	print("DUSK SPILL PASS: 3-degree low sun, window beam and hanging lamp, fade on return, untagged lights unchanged.")
	day.free()
	hud.free()
	main.free()
	quit()
