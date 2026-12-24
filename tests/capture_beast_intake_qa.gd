extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
 print("PASS " if ok else "FAIL ", message)
 if not ok: failures += 1
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var args := OS.get_cmdline_user_args()
 if args.is_empty():
  check(false, "asset name required")
  quit(1)
  return
 var asset := args[0]
 var packed := load("res://assets/models/dimension_capture/beasts/" + asset + "/" + asset + ".gltf") as PackedScene
 check(packed != null, asset + " Godot PackedScene")
 if packed == null:
  quit(1)
  return
 var node := packed.instantiate()
 root.add_child(node)
 var meshes := node.find_children("*", "MeshInstance3D", true, false)
 check(meshes.size() == 1, asset + " one authentic sculpt")
 var faces := 0
 var bounds := AABB()
 var first := true
 for mesh_node in meshes:
  var mi := mesh_node as MeshInstance3D
  check(mi.mesh != null, "native mesh exists")
  var bb := mi.global_transform * mi.get_aabb()
  bounds = bb if first else bounds.merge(bb)
  first = false
  for i in mi.mesh.get_surface_count():
   var arr := mi.mesh.surface_get_arrays(i)
   faces += arr[Mesh.ARRAY_INDEX].size() / 3
   check(arr[Mesh.ARRAY_TEX_UV] != null, "UVs imported")
   var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
   check(mat != null and mat.albedo_texture != null, "original albedo material imported")
   if mat and mat.albedo_texture:
    print("TEXTURE ", mat.albedo_texture.get_width(), " x ", mat.albedo_texture.get_height(), "  ", mat.resource_name)
 check(faces >= 120000 and faces <= 190000, "high-detail native derivative: " + str(faces) + " faces")
 check(bounds.size.length() > 0.1, "finite nonzero bounds " + str(bounds))
 if args.size() > 1 and args[1] == "render":
  var env := WorldEnvironment.new()
  env.environment = Environment.new()
  env.environment.background_mode = Environment.BG_COLOR
  env.environment.background_color = Color("#293744")
  env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
  env.environment.ambient_light_color = Color.WHITE
  env.environment.ambient_light_energy = 0.5
  root.add_child(env)
  var sunlight := DirectionalLight3D.new()
  sunlight.rotation_degrees = Vector3(-35, -35, 0)
  sunlight.light_energy = 1.4
  root.add_child(sunlight)
  var camera := Camera3D.new()
  root.add_child(camera)
  var center := bounds.get_center()
  var radius := bounds.size.length()
  camera.position = center + Vector3(1.3,0.65,1.8).normalized() * radius * 1.65
  camera.projection = Camera3D.PROJECTION_ORTHOGONAL
  camera.size = radius * 1.12
  camera.look_at(center)
  camera.current = true
  await process_frame
  await process_frame
  await RenderingServer.frame_post_draw
  var img := root.get_texture().get_image()
  var result := img.save_png("res://" + asset + "-native.png")
  check(result == OK, "native render saved")
 print("CAPTURE_NATIVE_QA ", asset, " failures=", failures)
 quit(failures)
