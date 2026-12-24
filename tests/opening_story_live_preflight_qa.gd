extends SceneTree
## Whole-game test entry point. It does not certify a saved story, force
## a clear, move actors, edit terrain or change the normal encounter ledger.
func _initialize()->void:
 create_timer(900.).timeout.connect(quit.bind(2));run.call_deferred()
func run()->void:
 var main=load("res://scenes/main.tscn").instantiate();root.add_child(main);current_scene=main
 for i in 4000:
  await process_frame
  if is_instance_valid(main.level) and main.level.is_inside_tree() and main.level.campfires.size()>20 and is_instance_valid(main.get("stiffles")) and is_instance_valid(main.get("folk")) and is_instance_valid(main.get("dressing")):break
 if not is_instance_valid(main.level) or main.level.campfires.size()<=20:printerr("Actual world did not assemble");quit(2);return
 for i in 30:await physics_frame
 var producer=main.get_node_or_null("OpeningStoryAmbush")
 if producer==null:producer=load("res://scripts/opening_story_ambush.gd").new().configure(main);main.add_child(producer)
 var has_real_certificate:bool=producer.preflight_actual_world()
 print("ACTUAL OPENING WORLD PREFLIGHT ",has_real_certificate," ",producer.preflight_status)
 print("Actual candidate ",producer.site)
 print("Active pack (must be empty before story provider claims entry) ",producer.pack_for("opening_lowland_approach").size())
 quit(0 if has_real_certificate and producer.pack_for("opening_lowland_approach").is_empty() else 1)
