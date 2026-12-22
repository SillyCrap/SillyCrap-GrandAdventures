extends SceneTree
## Real clock-driven proximity, music, imported dancers and upper-hall paths,
## no manual pose injection. The room stays walkable throughout every beat.
class Cliff extends Node:
	func land_face_y(_x: float, _z: float) -> float: return 54.15
class Hero extends Node3D:
	var controlled := true
	var puppet := false
	var roster_dormant := false
class Host extends Node:
	var players: Array = []
	var guest := false
	var net = null
	func is_playing() -> bool: return true

func _initialize() -> void: run.call_deferred()
func run() -> void:
	var level:=Node3D.new()
	root.add_child(level)
	var host:=Host.new()
	root.add_child(host)
	host.add_to_group(&"stiffles_graphics_host")
	var cliff:=Cliff.new()
	level.add_child(cliff)
	var club:Node3D=load("res://scripts/boots_pants_club.gd").install(level,cliff)
	var music=club.get_node("DeckMusic")
	var art=club.get_node("StretchingUpperHall")
	var party=club.get_node("DeckReel")
	var hero:=Hero.new()
	root.add_child(hero)
	host.players=[{"pet":hero,"remote":false,"leaving":false}]
	var fixed:Dictionary={}
	for body:StaticBody3D in club.find_children("*","StaticBody3D",true,false):
		fixed[body]=body.global_transform
	# Outside the old auditory range: visible club still dances.
	hero.position=club.to_global(Vector3(7.,1.,42.))
	var peak:=0.
	for i in range(130):
		await process_frame
		peak=maxf(peak,art.transform.basis.y.y)
	assert(not music.playing and peak>1.055,"Silent approach did not animate roof: %s"%peak)
	hero.position=club.to_global(Vector3(45.,.1,15.))
	var max_height:=0.
	var max_puff:=0.
	var min_height:=2.
	var moves:Dictionary={}
	var previous:Dictionary={}
	var clips:Dictionary={}
	for i in range(420):
		await process_frame
		max_height=maxf(max_height,art.transform.basis.y.y)
		min_height=minf(min_height,art.transform.basis.y.y)
		max_puff=maxf(max_puff,art._snow_puff)
		for c:Node3D in party.get_children():
			var player:AnimationPlayer=c.find_children("*","AnimationPlayer",true,false)[0]
			if not moves.has(c): 
				moves[c]=0.
				previous[c]=c.position
				clips[c]={}
			moves[c]=maxf(moves[c],c.position.distance_to(previous[c]))
			clips[c][player.assigned_animation]=true
	assert(music.playing and is_equal_approx(music._filter.cutoff_hz,105.),"Outside bass failed")
	assert(max_height>1.095 and min_height<1.02 and max_puff>.55,"Actual beat lacks movement")
	assert(moves.size()==20)
	for c in moves:
		assert(moves[c]>.40 and clips[c].has(&"walk") and clips[c].has(&"act"), "MOVE %s CLIPS %s CLOCK %s" % [moves[c],clips[c],music.beat_seconds])
	for body in fixed:
		assert(body.global_transform==fixed[body])
	hero.position=club.to_global(Vector3(15.,.2,-2.))
	for i in range(60): await process_frame
	assert(music.playing and is_equal_approx(music._filter.cutoff_hz,19000.))
	hero.position=club.to_global(Vector3(7.,0.,100.))
	for i in range(95): await process_frame
	assert(not music.playing and party.get_child_count()==0)
	assert(absf(art.transform.basis.y.y-1.)<.001)
	print("CLUB LIVE BEAT PASS silent approach peak=",peak," audible range=",min_height,"..",max_height," snow peak=",max_puff," twenty active dancer rigs; fixed bodies; outdoor bass, indoor full mix; away sleeps")
	level.free()
	quit()
