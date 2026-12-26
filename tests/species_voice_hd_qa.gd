extends SceneTree
## Imported actual WAVs, species selection, existing contextual Pet/NPC cues.
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:fails+=1;push_error("FAIL "+message)
	else:print("PASS "+message)
func correct(stream:AudioStream,bank:String)->bool:
	if not is_instance_valid(stream):return false
	var p:=stream.resource_path
	# A bull shares cattle breath but has its own bellow.
	return p.begins_with("res://assets/sfx/species/"+bank+"_") or (bank=="bull" and p.begins_with("res://assets/sfx/species/cow_huff"))
func run():
	var spec=load("res://scripts/species_voices.gd")
	var chars=load("res://scripts/characters.gd")
	var speech_script=load("res://scripts/speech.gd")
	var pet_script=load("res://scripts/pet.gd")
	var npc_script=load("res://scripts/npc.gd")
	var scene:=Node3D.new();root.add_child(scene);current_scene=scene
	var seen:Dictionary={}
	for bank in spec.BANKS:
		for cue in spec.BANKS[bank]:
			for clip in spec.choices(bank,cue):
				if seen.has(clip.resource_path):continue
				seen[clip.resource_path]=true
				check(clip is AudioStreamWAV and clip.mix_rate>=44100 and not clip.stereo and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.get_length()>0.1,"Native recorded mono-rate nonlooping "+clip.resource_path.get_file())
	check(seen.size()==33,"all 33 mapped actual recorded assets imported")
	var expected={"stiffles":"goat","larry":"llama","alf":"alpaca","carl":"cow","belton":"bull","casey":"horse","cheeks":"chick","walter":"penguin","ram":"sheep","ralph":"frog","gomez":"wolf","cat_frantic":"cat"}
	for def in chars.STARTERS:
		var bank:String=spec.bank_for(def.model)
		check(bank==expected[def.model] and correct(spec.choose(bank,"talk",true),bank),"Starter "+def.name+" gets matching animal dialogue")
		var sp=speech_script.new().setup(1.0,null,1.)
		sp.species_bank=bank;scene.add_child(sp);sp.set_process(false)
		var beats:Array=[];sp.voice_beat.connect(func(n:float,single:bool):beats.append([n,single]))
		sp.say("Whoa! What was that?")
		check(correct(sp.voice.stream,bank) and sp.syllables==0 and beats.size()==1 and beats[0][1] and sp.voice.bus=="Voice" and sp.voice.volume_db==-5.0 and sp.voice.max_distance==26.0,"Actual typed speech routes one species call, no babble: "+def.name)
		sp.say("Ah!")
		check(beats.size()==1,"Dialogue cooldown prevents repeated sample spam: "+def.name)
		sp.queue_free()
	check(spec.choose("wolf","surprise")==null,"Wolf howl is not an impact cue")
	check(spec.choose("llama","greet")==null and correct(spec.choose("llama","effort"),"llama"),"Actual llama burst reserved for expressive cues, no fabricated greeting")
	check(spec.choose("cat","rest").resource_path.ends_with("cat_snore.wav"),"Cat rest uses authentic snoring cue")
	check(spec.choose("bull","grumble").resource_path.ends_with("bull_bellow.wav"),"Belton uses genuine bull bellow")
	for name_ in ["yak","medusa","super_slug","marty","professor_chan","narrator_daughter","narrator_son","narrator","rat","queenbee","bear"]:
		check(spec.bank_for(name_)=="","Unchanged/unavailable or separate voice: "+name_)
	check(spec.bank_for("cat_frantic","dimension_guide")=="","Doc/Marty role excluded even if a placeholder model is ordinary")
	# Real logical NPC creation, no heavy model load.
	for def in [{"name":"Brock","role":"cop","model":"badger","voice":"gomez"},{"name":"Alf","role":"farm_alf","model":"alf","voice":"alf"},{"name":"Mittens","role":"keeper","model":"cat_honey","voice":"rat"}]:
		def.merge({"height":1.0,"at":Vector3.ZERO,"stream_visual":true})
		var n=npc_script.new().setup(def,null);n.stream_visual=false;n.process_mode=Node.PROCESS_MODE_DISABLED;scene.add_child(n)
		n.say("Whoa!")
		check(n.speech.species_bank==spec.bank_for(def.model) and correct(n.speech.voice.stream,n.speech.species_bank),"Actual NPC setup and speech ignore mismatched legacy definition: "+def.name)
		var sfx=root.get_node("Sfx")
		var i:int=sfx.next
		n._yelp(.8)
		check(sfx.next!=i and correct(sfx.pool[i].stream,n.species_bank) and sfx.pool[i].bus=="Voice" and sfx.pool[i].volume_db==-6.0 and sfx.pool[i].max_distance==22.0,"Actual NPC yelp: "+def.name)
		n.queue_free();await process_frame
	# Use exact real hero Pet setup for default pair (no concurrent actors).
	for n in ["Stiffles","Larry"]:
		var def:Dictionary=chars.named(n)
		var p=pet_script.new();p.setup(def,"p1_");p.process_mode=Node.PROCESS_MODE_DISABLED;scene.add_child(p)
		check(p.speech.species_bank==spec.bank_for(def.model) and p.speech.streams.is_empty(),"Actual hero speech bank avoids loading old signature babble: "+n)
		p.speech.say("Oh no!")
		check(correct(p.speech.voice.stream,p.species_bank),"Actual hero dialogue: "+n)
		var sfx=root.get_node("Sfx");var i:int=sfx.next
		p.play_sound("hey")
		check(sfx.next!=i and correct(sfx.pool[i].stream,p.species_bank) and sfx.pool[i].bus=="Voice" and sfx.pool[i].volume_db==-7.0 and sfx.pool[i].max_distance==22.0,"Actual existing player action cue selects animal reaction: "+n)
		var next:int=sfx.next;p.play_sound("hey")
		check(sfx.next==next,"300ms per-player contextual anti-spam: "+n)
		p.queue_free();await process_frame
	print("SPECIES VOICE BANK QA ",checks-fails,"/",checks)
	scene.queue_free();await process_frame
	quit(0 if fails==0 else 1)
