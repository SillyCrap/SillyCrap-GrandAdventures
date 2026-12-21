extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var cargo:=load("res://assets/models/kit/cliff_house.glb").instantiate() as Node3D
	root.add_child(cargo)
	var mesh:=cargo.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var original:=mesh.mesh
	var atlas:Texture2D=(mesh.get_active_material(0) as StandardMaterial3D).albedo_texture
	load("res://scripts/visual/cargo_shed_interior.gd").install(cargo)
	assert(mesh.mesh==original and mesh.get_active_material(0).get_shader_parameter("original_color")==atlas)
	var glass:=cargo.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==18*6)
	assert(cargo.has_node("SharedClosedInterior"))
	for row:Array in [["house_sunny",false,4],["house_sunny_tall",true,11]]:
		var shell:Node3D=load("res://scripts/kit.gd").place(root,row[0],Vector3.ZERO,-PI*.5,7.,"box")
		var child:=shell.get_child(0) as Node3D
		var collider:=shell.get_child(1) as CollisionShape3D
		var before:Vector3=(collider.shape as BoxShape3D).size
		load("res://scripts/visual/jade_sunny_interiors.gd").install(child,row[1])
		var panes:=child.get_node("RecessedClosedGlass") as MeshInstance3D
		assert(panes.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==row[2]*6)
		assert(child.has_node("SharedClosedInterior"))
		assert((collider.shape as BoxShape3D).size==before)
		shell.free()
	var gloom:=load("res://scripts/mount_gloom.gd").new() as Node3D
	root.add_child(gloom)
	gloom._tower(Vector3.ZERO)
	var tower:=gloom.get_node("ScorchedWatchtower")
	assert(tower.has_node("SharedClosedInterior"))
	var band:=tower.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(band.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==72)
	var cylinder:=tower.get_child(0).get_child(0).shape as CylinderShape3D
	assert(is_equal_approx(cylinder.radius,3.) and is_equal_approx(cylinder.height,30.))
	gloom.free()
	var city:=load("res://scripts/bee_latis_arrival.gd").new() as Node3D
	root.add_child(city)
	var city_glass:=city.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(city_glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==((28+22)*6+7*2)*6)
	assert(city.has_node("SharedClosedInterior") and city.has_node("ArrivalSpan"))
	print("PATCHED WINDOWS PASS: 18 panes preserve the cargo mesh/texture, Jade imported homes keep exact colliders, the live Bee-latis district installs its shared rooms, and the Eye retains the original collider with twelve panes")
	quit()
