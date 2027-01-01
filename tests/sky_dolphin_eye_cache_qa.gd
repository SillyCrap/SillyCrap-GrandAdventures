extends SceneTree
## Actual imported ambient dolphin bodies acquire through the real active
## camera/frustum polling and release completely outside all rendered views.
## Original source skin geometry and independent material state are preserved.
class Host extends Node3D:
 var players: Array = []
 var level = null
var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
 if ok: passed += 1
 else: failed += 1
 print("SKY EYE CACHE ", "PASS " if ok else "FAIL ", label)
func digest(mesh: ArrayMesh) -> String:
 var hash := HashingContext.new()
 hash.start(HashingContext.HASH_SHA256)
 hash.update(var_to_bytes(mesh.surface_get_arrays(0)))
 return hash.finish().hex_encode()
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var host := Host.new(); host.name = "Main"; root.add_child(host)
 var camera := Camera3D.new(); camera.far = 1000.; camera.fov = 62.; host.add_child(camera); camera.current = true
 var hero := Node3D.new(); host.add_child(hero); host.players = [{"pet":hero,"vp":root}]
 var sky = load("res://scripts/sky_dolphins.gd").new().build(); host.add_child(sky); sky.set_process(false)
 var expr = load("res://scripts/props/dolphin_expression.gd")
 var entries: Array = sky.whales + sky.far
 check(entries.size() == 8, "two original dolphins and six far pod flyers")
 for e: Dictionary in entries: e.node.position = Vector3(0,90,-180)
 camera.look_at(Vector3(0,90,180)); await process_frame
 var digests := {}; var patches := {}; var previous := {}; var old_source_ids := {}; var samples: Array[int] = []
 for k in 10:
  camera.look_at(Vector3(0,90,-180))
  var t0 := Time.get_ticks_usec(); sky._visual_tick(); samples.append(Time.get_ticks_usec()-t0)
  var finite := true; var separate := {}; var same := true; var reloaded := true
  for e: Dictionary in entries:
   if not is_instance_valid(e.body) or not is_instance_valid(e.face) or not is_instance_valid(e.face.lids):
    finite = false; continue
   var mi: MeshInstance3D = expr._skin(e.body)
   var key: String = mi.mesh.resource_path
   if not digests.has(key):
    var is_angel := String(mi.name).to_lower().contains("angelwing")
    var eye := Vector4(.436,.454,.431,.457) if is_angel else Vector4(.439,.453,.440,.453)
    var fresh: ArrayMesh = expr._eye_mesh(mi.mesh,eye)
    digests[key] = digest(fresh)
    patches[key] = e.face.lids.mesh.get_instance_id()
   same = same and digest(e.face.lids.mesh) == digests[key] and e.face.lids.mesh.get_instance_id() == patches[key]
   finite = finite and e.face.lids.skin == mi.skin and e.face.lids.get_node_or_null(e.face.lids.skeleton) is Skeleton3D and e.face.active and e.anim.has_animation("fly") and e.anim.current_animation == "fly" and is_equal_approx(e.anim.speed_scale,.55)
   separate[e.face.lid_material.get_instance_id()] = true
   if previous.has(e.node.name): reloaded = reloaded and previous[e.node.name] != mi.mesh.get_instance_id()
   old_source_ids[e.node.name] = mi.mesh.get_instance_id()
  check(finite and separate.size() == entries.size(), "cycle %d original rigs and independent eyelid animation/material" % k)
  check(same and patches.size() == 2 and expr._eye_patches.size() == 2, "cycle %d same two immutable byte-exact patches" % k)
  if k > 0: check(reloaded, "cycle %d actual original source mesh IDs changed" % k)
  var old_bodies: Array = []
  for e: Dictionary in entries: old_bodies.append(weakref(e.body))
  await process_frame
  camera.look_at(Vector3(0,90,180)); sky._visual_tick()
  check(entries.all(func(e): return e.body == null and e.anim == null and e.face == null) and old_bodies.all(func(w):return w.get_ref()==null), "cycle %d offscreen original models fully freed" % k)
  previous = old_source_ids.duplicate(); old_source_ids.clear()
  await process_frame
 # Anonymous runtime-only arrays still use original identity semantics and
 # cannot retain stale derived entries after the source mesh dies.
 var transient := ArrayMesh.new(); var transient_id: int = expr._eye_cache_key(hero,transient)
 expr._eye_patches[transient_id] = null
 var another := ArrayMesh.new(); var another_id: int = expr._eye_cache_key(hero,another)
 check(transient_id != another_id and expr._eye_patches.has(transient_id), "anonymous live mesh identities remain distinct")
 transient = null
 expr._eye_cache_key(hero,another)
 check(not expr._eye_patches.has(transient_id) and not expr._transient_sources.has(transient_id), "released anonymous source cannot accumulate stale cache")
 check(expr._eye_patches.size() == 2 and digests.size() == 2, "bounded authored cache despite 80 real acquisitions")
 print("SKY EYE CACHE TIMES us=", samples)
 print("SKY EYE CACHE SUMMARY ",passed,"/",passed+failed)
 host.free(); await process_frame; quit(1 if failed else 0)
