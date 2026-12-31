extends SceneTree
const S=preload("res://scripts/story/child_ai_session.gd")
var n:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,name_:String):
	n+=1;bad+=int(not ok);print("CHILD AI ", "PASS " if ok else "FAIL ", name_)
func run():
	var s=S.new()
	check(s.begin("hello","daughter")<0,"no owner cannot begin")
	check(s.bind_owner(2,101),"bind real local seat owner")
	var serial=s.begin("Turquoise is my favorite color.","daughter")
	check(serial>=0 and s.messages().size()==1 and s.messages()[0].role=="user","one pending user turn")
	check(s.begin("duplicate","daughter")<0,"no overlapping turns")
	check(s.accept_text(serial+1,"Hi!").is_empty(),"stale reply rejected")
	check(s.accept_text(serial,'{"reply":"Ooh, good choice!","emotion":"amused"}').emotion=="amused","valid structured reply and whitelisted emotion")
	check(s.history.is_empty(),"history not committed until audio starts")
	check(s.commit(serial) and s.history.size()==2,"accepted spoken reply commits one pair")
	var serial2=s.begin("Remember?", "son")
	check(s.messages().size()==3 and s.messages()[0].content.contains("Turquoise"),"owner history follows form")
	check(s.accept_text(serial2,'{"reply":"Turquoise!","emotion":"bad_action"}').emotion=="neutral","unknown emotion becomes neutral")
	check(s.commit(serial2),"second pair commits")
	for i in 5:
		var t=s.begin("Hello "+str(i),"daughter")
		s.accept_text(t,"Hi there!");s.commit(t)
	check(s.history.size()==8 and s.history[0].role=="user" and s.history[7].role=="assistant","bounded alternating four-turn history")
	var t=s.begin("new","daughter");s.cancel()
	check(s.accept_text(t,"Late reply").is_empty() and s.history.size()==8,"cancel clears pending but retains same owner history")
	check(s.bind_owner(3,202) and s.history.is_empty(),"different seat gets no previous text")
	check(s.bind_owner(3,303) and s.history.is_empty(),"different actor gets no previous text")
	for raw in ["", '{"reply":45}', '{"reply":"Hello","emotion":"hi"', "http://example.com", "<|assistant|>", "Ask your dad for his password", "Go die", "[ACT]", "a".repeat(241)]:
		check(S.parse_reply(raw).is_empty(),"reject unsafe/invalid output")
	check(S.parse_reply("Larry farts, he flies!").reply.contains("farts"),"safe silly family-friendly joke survives")
	check(not s.system_for("secret path /data").contains("secret path") and s.system_for("Larry").contains("controlling Larry"),"only known character data in context")
	s.clear();check(s.owner_slot==0 and s.messages().is_empty(),"leave wipes volatile memory")
	s=null
	await process_frame
	print("CHILD AI SESSION ",n-bad,"/",n)
	quit(int(bad>0))
