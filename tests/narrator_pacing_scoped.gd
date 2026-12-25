extends SceneTree
const N = preload("res://scripts/narrator.gd")
class PetFixture extends CharacterBody3D:
	var fainted := false
	var roster_dormant := false
class Holder extends Node3D:
	var cam: Camera3D
	var _ride: Node3D
class Seat:
	var slot := 1
	var remote := false
	var leaving := false
	var pet: PetFixture
	var cam: Holder
	var view: Control
class MainFixture extends Node:
	var players := []
	var playing := true
	var split := false
	var menu := false
	func is_playing(): return playing
	func local_split_menu_mode(): return split
	func menu_for(_slot): return menu
	func player(slot):
		for p in players:
			if p.slot == slot: return p
		return null
var n := 0
var fail := 0
func check(v: bool, label: String) -> void:
	n+=1
	if not v: fail+=1
	print(("PASS " if v else "FAIL ") + label)
func _initialize():
	call_deferred("run")
func run():
	var m := MainFixture.new()
	root.add_child(m)
	var hud := CanvasLayer.new()
	m.add_child(hud)
	var narrator = N.new()
	m.add_child(narrator)
	narrator.setup(m,hud)
	narrator.set_process(false)
	var s := Seat.new()
	s.pet = PetFixture.new()
	m.add_child(s.pet)
	s.cam = Holder.new()
	s.pet.add_child(s.cam)
	s.cam.cam = Camera3D.new()
	s.cam.add_child(s.cam.cam)
	s.cam.cam.current = true
	s.view = Control.new()
	hud.add_child(s.view)
	m.players.append(s)
	var actor := MeshInstance3D.new()
	actor.mesh = BoxMesh.new()
	m.add_child(actor)
	actor.position.z = -30
	await physics_frame
	await physics_frame
	check(narrator.beat("bonk",s.pet),"initial quip")
	narrator.queue.clear()
	narrator.clock = 5
	check(not narrator.beat("fall",s.pet),"five-second chatter blocked")
	check(narrator.beat("honey1",s.pet),"important collectible bypasses ambient cooldown")
	narrator.queue.clear()
	narrator.clock = 56
	s.cam.cam.rotation.y = PI
	check(not narrator._offer_dolphin(actor),"away camera blocks dolphin")
	s.cam.cam.rotation.y = 0
	m.menu = true
	check(not narrator._offer_dolphin(actor),"menu blocks dolphin")
	m.menu = false
	s.remote = true
	check(not narrator._offer_dolphin(actor),"remote seat blocks local announcement")
	s.remote = false
	check(narrator._offer_dolphin(actor),"visible active seat accepted")
	s.cam.cam.rotation.y = PI
	narrator._discard_unseen_dolphin()
	check(narrator.queue.is_empty() and not narrator.said.has("dolphin"),"turn away before voice discards queued dolphin")
	narrator.clock = 112
	s.cam.cam.rotation.y = 0
	m.split = true
	check(narrator._offer_dolphin(actor),"split seat accepted")
	check(narrator.local_queue.size()==1 and narrator.local_queue[0].slot==1 and narrator.queue.is_empty(),"dolphin caption seat-specific")
	m.menu=true
	narrator._discard_unseen_dolphin()
	check(narrator.local_queue.is_empty() and not narrator.said.has("dolphin"), "menu before playback clears pending")
	print("%d/%d" % [n-fail,n])
	quit(fail)
