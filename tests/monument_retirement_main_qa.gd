extends SceneTree
## Real Main / Level native complete map test, no graphical/render overrides.
var main
var good:=0
var bad:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func run()->void:
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);current_scene=main
	var end:=Time.get_ticks_msec()+240000
	while Time.get_ticks_msec()<end:
		if is_instance_valid(main.level) and main.level.is_inside_tree() and main.level.campfires.size()>20 and is_instance_valid(main.stiffles):break
		await process_frame
	if not is_instance_valid(main.level) or not main.level.is_inside_tree() or not is_instance_valid(main.stiffles):
		printerr("Actual Main did not finish assembling Level")
		quit(2);return
	main.start(0)
	for i in 10:await physics_frame
	var lv=main.level
	check(main.is_playing() and main.players.size()==1,"actual fresh Main start, native controlled seat")
	check(lv.town.is_inside_tree() and lv.town.statues.is_empty(),"actual mounted Lantern Town has no retired character monuments")
	check(lv.town.find_children("Statue_*","Node3D",true,false).is_empty(),"actual town has no monument-only trees")
	check(lv.town.made.size()==35 and lv.town.houses().size()==16 and lv.town.pots.size()==18,"all original authored town placement, 16 houses and 18 pots")
	check(is_instance_valid(lv.town.sky) and is_instance_valid(lv.town.flock) and is_instance_valid(lv.town.snowman),"actual sky, flock and snowman remain active")
	check(lv.find_children("GuruStatue","StaticBody3D",true,false).is_empty(),"duplicate terrace statue and collider absent globally")
	check(is_instance_valid(lv.goat_shrine) and is_instance_valid(lv.goat_shrine.statue) and lv.goat_shrine.statue.is_inside_tree(),"original Goat Shrine worshipper-facing altar anchor remains")
	var exact_gurus:Array=[]
	for n:Node3D in lv.find_children("*","Node3D",true,false):
		if n.scene_file_path=="res://assets/models/props/stiffles_guru.glb":exact_gurus.append(n)
	var keeper=lv.high.towns.meditation_guru
	check(is_instance_valid(keeper) and keeper.is_inside_tree(),"Frostbite Monastery sole meditation keeper present")
	check(exact_gurus.size()==1 and keeper.is_ancestor_of(exact_gurus[0]) if exact_gurus.size()==1 and is_instance_valid(keeper) else false,"exactly one authentic guru model in Frostbite Monastery")
	check(lv.goat_shrine.statue.get_node_or_null("OfferingAltarTray")!=null and lv.goat_shrine.statue.get_node_or_null("OfferingAltarCollision")!=null,"original shrine anchor now visible low altar, not statue volume")
	check(lv.goat_shrine.offerings.size()==3 and is_instance_valid(lv.goat_shrine.lift),"original honey offerings and lift remain")
	check(is_instance_valid(lv.hollow) and lv.hollow.statues.size()>=3,"Medusa petrified story victims untouched")
	print("MONUMENT RETIREMENT ACTUAL MAIN ",good,"/",good+bad)
	main.queue_free()
	await process_frame
	quit(int(bad>0))
