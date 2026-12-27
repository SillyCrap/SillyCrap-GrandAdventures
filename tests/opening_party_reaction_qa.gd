extends SceneTree
var count:=0
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	count+=1
	if not ok:errors+=1
	print("OPENING REACTION ","PASS " if ok else "FAIL ",what)
func run():
	var floor:=StaticBody3D.new();root.add_child(floor)
	var box:=BoxShape3D.new();box.size=Vector3(25.,1.,25.)
	var collider:=CollisionShape3D.new();collider.shape=box;collider.position.y=-.5;floor.add_child(collider)
	var pet_script=load("res://scripts/pet.gd")
	var goat=pet_script.new();goat.setup("stiffles","p1_");goat.position=Vector3(-2.,.08,0.);root.add_child(goat)
	var llama=pet_script.new();llama.setup("larry","p2_");llama.position=Vector3(2.,.08,0.);root.add_child(llama)
	for p in [goat,llama]:
		p.controlled=true;p.dozing=false;p.frozen=false;p.forced={"move":Vector3.ZERO}
	for i in 30:await physics_frame
	check(goat.is_on_floor() and llama.is_on_floor(),"actual canonical Pet bodies grounded")
	goat.set_physics_process(false);llama.set_physics_process(false)
	llama.controlled=false;llama.forced={}
	var director=load("res://scripts/story/opening_cinematics.gd").new();root.add_child(director)
	director.hero=goat;director.beat="meet_queen";director.token=71
	director.scene_companions.append(llama);director._hold_companions()
	check(llama.frozen and llama.get_meta("opening_companion_token",0)==71,"genuine autonomous buddy scene lease")
	var sfx=root.get_node("Sfx")
	llama._last_species_cue_ms=-100000
	var next:int=sfx.next
	director.companion_reaction_pending=true;director.shot_time=.39;director._tick_companion_reaction()
	check(director.companion_reaction_count==0 and sfx.next==next,"silent until the lead animal's reaction beat breathes")
	director.shot_time=.40;director._tick_companion_reaction()
	check(director.companion_reaction_count==1 and sfx.next!=next and sfx.pool[next].stream!=null and "llama_burst" in sfx.pool[next].stream.resource_path,"actual delayed original llama cue, not missing happy or substitute")
	director._tick_companion_reaction()
	check(director.companion_reaction_count==1,"reaction fires once, never per-frame spam")
	llama.controlled=true
	director.companion_reaction_pending=true;director.shot_time=.6;director._tick_companion_reaction()
	check(director.companion_reaction_count==1,"never drive another controlled player's gesture/audio")
	llama.controlled=false
	director.companion_reaction_pending=true;director._restore()
	check(not director.companion_reaction_pending and not llama.frozen and not llama.has_meta("opening_companion_token"),"abort releases cue and actual autonomous lease")
	director.queue_free();goat.queue_free();llama.queue_free();floor.queue_free();await process_frame
	print("OPENING PARTY REACTION ",count-errors,"/",count)
	quit(1 if errors else 0)
