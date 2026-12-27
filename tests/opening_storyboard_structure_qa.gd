extends SceneTree
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1
	print("STORYBOARD ", "PASS " if ok else "FAIL ",label)
func index(rows:Array,kind:String)->int:
	for i in rows.size():
		if rows[i][4]==kind:return i
	return -1
func run():
	var director=load("res://scripts/story/opening_cinematics.gd")
	var bank=load("res://scripts/story/opening_voice_lines.gd")
	var queen:Array=director.BEATS["meet_queen"]
	var mayor:Array=director.BEATS["meet_mayor"]
	var cave:Array=director.BEATS["cave_reveal"]
	check(index(queen,"intro")<index(queen,"plea") and index(queen,"plea")<index(queen,"question") and index(queen,"question")<index(queen,"champion") and index(queen,"champion")<index(queen,"boxing") and index(queen,"boxing")<index(queen,"change") and index(queen,"change")<index(queen,"reaction"),"hook then Queen's inciting need → champion contrast → silent comic reaction")
	check(index(mayor,"mayor_nod")<index(mayor,"question") and index(mayor,"question")<index(mayor,"mayor_direction") and index(mayor,"mayor_direction")<index(mayor,"up_look") and index(mayor,"up_look")<index(mayor,"dad_deadpan") and index(mayor,"dad_deadpan")<index(mayor,"reaction"),"Mayor's destination gesture causes later hike reaction")
	check(index(cave,"reveal")<index(cave,"question") and index(cave,"question")<index(cave,"reaction") and index(cave,"question")<index(cave,"departure"),"actual cave observation/payoff before real departure")
	check(index(queen,"dad_wave")<index(queen,"intro") and index(queen,"story_light")<index(queen,"dad_deadpan") and index(queen,"dad_deadpan")<index(queen,"champion"),"genuine fourth-wall exchange leads into archive")
	check(cave[1][0]=="cave" and cave[1][1]>=3. and cave[1][2]=="" and cave[1][3]=="","quiet actual cave reveal before soft buzz")
	var roles:={"Narrator":"narrator","Narrator's daughter":"daughter"}
	var native_voice_count:=0
	for beat in director.BEATS:
		var shots:Array=director.BEATS[beat]
		var min_seconds:=0.
		var lens:={}
		for row in shots:
			lens[row[0]]=true
			var duration:=float(row[1]);var speaker:String=row[2];var words:String=row[3]
			if speaker in ["Queen Bee","Mayor Chuanshan"]:
				check(words.begins_with("[") and words.ends_with("]") and bank.key_for(speaker,words)=="",beat+" nonverbal animal caption only")
			elif roles.has(speaker):
				var id:String=bank.key_for(speaker,words)
				var path:="res://assets/voices/opening/"+id+".ogg"
				var clip:AudioStream=load(path) if ResourceLoader.exists(path) else null
				check(not id.is_empty() and is_instance_valid(clip) and bank.LINES[id][0]==roles[speaker],beat+" exact authored native voice "+id)
				if is_instance_valid(clip):duration=maxf(duration,clip.get_length()+.25);native_voice_count+=1
			min_seconds+=duration
		check(lens.size()>=(3 if beat=="precombat" else 4),beat+" distinct authored camera lenses, not single follow camera")
		print("SHOT BOARD ",beat," ",shots.size()," shots min seconds=",snappedf(min_seconds,.01))
	check(native_voice_count>=14,"recorded voice use bound to actual authored text")
	print("STORYBOARD QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
