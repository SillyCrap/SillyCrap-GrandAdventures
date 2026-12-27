extends SceneTree
const LAYOUT=preload("res://scripts/story/opening_caption_layout.gd")
var sizes=[Vector2(1920,1080),Vector2(1280,720),Vector2(640,720),Vector2(640,360),Vector2(426,360),Vector2(400,300),Vector2(320,180),Vector2(360,256),Vector2(240,180),Vector2(240,135)]
var lines=[["Narrator","They'd driven the creatures out of the snow. In Jade Valley, the Queen Bee had a much stickier problem."],["Narrator","The Queen sent them to Jade Valley's mayor. He wanted a word about the missing honey."],["Narrator","They followed the Queen through the mountains. Finally, the cave where her honey had been kept."],["Narrator","That's my daughter. Somebody has to do the talking."],["Narrator's daughter","Hi! I'm his daughter. Stiffles is my favorite. I'll translate."],["Queen Bee","The bear stole my Honey Pots! I want them back. Will you help?"],["Narrator's daughter","He says yes. I know you don't get subtitles for goat."],["Queen Bee","Right. Such enthusiasm. Meet the Mayor, then follow me to the cave."],["Mayor Chuanshan","Mayor Chuanshan. First the snow creatures, now stolen honey. Wonderful."],["Narrator's daughter","We'll walk there. No dramatic shortcuts."],["Narrator's daughter","That sniff means yes. Llama subtitles are mostly guessing."],["Narrator's daughter","Come on, Stiffles. Walking isn't a fatal condition."],["Narrator's daughter","Larry can get there. The trouble is slowing him down."],["Mayor Chuanshan","The Queen's cave is where the pots were kept. Follow us. And don't make a mess."],["Narrator's daughter","For once, we arrived in one piece."],["Queen Bee","The honey still flows here. But look. My Honey Pots are gone."],["Narrator","The hunt for the Honey Pots had begun. Stiffles had been hoping for something involving less walking."],["","To be continued..."],["",""]]
func _initialize():call_deferred("run")
func run():
	# Every actual production beat, including longer new Bella questions,
	# father archive recordings and nonverbal animal stage direction.
	var director=load("res://scripts/story/opening_cinematics.gd")
	for beat in director.BEATS.values():
		for row in beat:
			var caption_row:Array=[row[2],row[3]]
			if not lines.has(caption_row):lines.append(caption_row)
	var voice_lines=load("res://scripts/story/opening_voice_lines.gd").LINES
	for key in ["daughter_queen_reply_stiffles","daughter_queen_reply_larry","daughter_mayor_stiffles","daughter_mayor_larry"]:
		var row:Array=["Narrator's daughter",voice_lines[key][1]]
		if not lines.has(row):lines.append(row)
	var overlay=Control.new();root.add_child(overlay)
	for name_ in ["Top","Bottom"]:
		var n=ColorRect.new();n.name=name_;overlay.add_child(n)
	var caption=Label.new()
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	overlay.add_child(caption)
	var hint=Label.new();hint.text="Interact to skip";hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;overlay.add_child(hint)
	var passes:=0;var fails:=0
	for size in sizes:
		for with_five in [false,true]:
			# P1 top-left quadrant, P5 actual central 0.56*screen-height square.
			var blockers:Array[Rect2]=[]
			if with_five:
				var screen=size*2.0+Vector2(8,8)
				var d=screen.y*.56
				blockers.append(Rect2(screen*.5-Vector2(d,d)*.5-Vector2(2,2),Vector2(d,d)))
			for row in lines:
				overlay.size=size
				LAYOUT.apply(overlay,caption,hint,row[0],row[1],blockers)
				await process_frame
				var bottom:Rect2=overlay.get_node("Bottom").get_rect()
				var top:Rect2=overlay.get_node("Top").get_rect()
				var rect:Rect2=caption.get_rect()
				var ok=overlay.visible and bottom.grow(.05).encloses(rect) and rect.size.y+.05>=caption.get_combined_minimum_size().y and top.grow(.05).encloses(hint.get_rect()) and hint.text.contains("P1") and hint.get_rect().end.x<=size.x+.05 and rect.end.y<=size.y+.05 and top.end.y<=bottom.position.y and (row[0].is_empty() or caption.text.contains(row[0])) and (row[1].is_empty() or caption.text.contains(row[1]))
				for blocker in blockers:
					if rect.intersects(blocker):ok=false
				if not ok:
					fails+=1;print("FAIL ",size," five=",with_five," ",row," label ",rect," bar ",bottom," min ",caption.get_combined_minimum_size()," font ",caption.get_theme_font_size("font_size")," visible ",overlay.visible," hint ",hint.get_rect()," actual text ",caption.text," size estimate ",caption.get_theme_font("font").get_multiline_string_size(caption.text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,caption.get_theme_font_size("font_size"),-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE))
				else:passes+=1
	var actual_director_checks := await director_view_test()
	print("DIRECTOR VIEW CONTROLS ",actual_director_checks," / 7")
	passes+=actual_director_checks
	fails+=7-actual_director_checks
	print("PASS ",passes," FAIL ",fails)
	quit(0 if fails==0 else 2)

class SeatFixture extends RefCounted:
	var slot: int
	var view: Control
class MainFixture extends Node:
	var players: Array = []

func director_view_test() -> int:
	# Use the actual director's _build_overlay/_layout and sibling view
	# tree. Seat 5 is the real 56%-height central-view rectangle in a
	# four-quadrant 1280x720 layout, with an offset parent canvas.
	var parent := Control.new()
	parent.position=Vector2(37,21)
	root.add_child(parent)
	var main := MainFixture.new()
	parent.add_child(main)
	var p1 := SeatFixture.new()
	p1.slot=1
	p1.view=Control.new()
	parent.add_child(p1.view)
	p1.view.position=Vector2(2,2)
	p1.view.size=Vector2(636,356)
	var p5 := SeatFixture.new()
	p5.slot=5
	p5.view=Control.new()
	parent.add_child(p5.view)
	p5.view.position=Vector2(438.4,158.4)
	p5.view.size=Vector2(403.2,403.2)
	main.players=[p1,p5]
	var director=load("res://scripts/story/opening_cinematics.gd").new()
	director.main=main;director.seat=p1
	director._build_overlay()
	await process_frame
	director.caption_speaker="Queen Bee"
	director.caption_line="Right. Such enthusiasm. Meet the Mayor, then follow me to the cave."
	var original_p5 := p5.view.get_global_rect()
	director._layout()
	await process_frame
	var constrained: Rect2=director.caption.get_global_rect()
	var result:=0
	if director.overlay.visible and not constrained.intersects(original_p5) and constrained.end.y<=p1.view.get_global_rect().end.y+.05:result+=1
	if p5.view.get_global_rect()==original_p5:result+=1
	if p5.view.get_node_or_null("OpeningSeat1Subtitles")==null:result+=1
	# Repeated layout has a stable key, no rebuild or changed position.
	director._layout()
	await process_frame
	if director.caption.get_global_rect()==constrained:result+=1
	p5.view.hide()
	director._layout()
	await process_frame
	if director.caption.get_global_rect().size.x>constrained.size.x+100:result+=1
	p5.view.show()
	director._layout()
	await process_frame
	if director.caption.get_global_rect().is_equal_approx(constrained):result+=1
	p1.view.size=Vector2(426,240)
	await process_frame
	director._layout()
	await process_frame
	var resized:Rect2=director.caption.get_global_rect()
	if director.overlay.visible and resized.end.y<=p1.view.get_global_rect().end.y+.05 and director.caption.text.contains(director.caption_line):result+=1
	director.free()
	parent.queue_free()
	return result
