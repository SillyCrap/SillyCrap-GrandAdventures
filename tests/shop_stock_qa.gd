extends SceneTree
const Ledger=preload("res://scripts/shop_stock.gd")
var wins:=0
var fails:=0
var balances={1:8,2:8}
var nested=""
func check(ok:bool,msg:String):
	if ok:wins+=1
	else:fails+=1
	print(("PASS " if ok else "FAIL ")+msg)
func pay(price:int,slot:int)->bool:
	if balances.get(slot,0)<price:return false
	balances[slot]-=price
	return true
func _initialize():
	var cat={
	 "A::cocoa":{"shop":"A","item":"cocoa","price":2,"capacity":1,"stealable":true,"restock":180.},
	 "A::bell":{"shop":"A","item":"bell","price":3,"capacity":3,"stealable":true,"restock":180.},
	 "B::map":{"shop":"B","item":"map","price":1,"capacity":2,"stealable":false,"restock":180.}
	}
	var s=Ledger.new()
	check(s.configure(cat,77,100),"valid stock catalog")
	check(s.status("A::cocoa").quantity==1 and s.status("B::map").quantity==2,"authored capacities")
	check(s.purchase("A::cocoa",1,false,true,pay)=="unavailable" and s.purchase("A::cocoa",1,true,false,pay)=="unavailable","far and guest denied")
	var reentrant:=func(price:int,seat:int):
		nested=s.purchase("A::cocoa",2,true,true,pay)
		return pay(price,seat)
	check(s.purchase("A::cocoa",1,true,true,reentrant)=="ok" and nested=="busy","atomic last-item purchase and reentrant attempt")
	check(balances[1]==6 and balances[2]==8 and s.status("A::cocoa").cause=="sold_out","one wallet changed and finite stock depleted")
	check(s.purchase("A::cocoa",2,true,true,pay)=="sold_out" and balances[2]==8,"sold-out never spends")
	check(s.purchase("A::bell",2,true,true,func(_p,_s):return false)=="no_gold" and s.status("A::bell").quantity==3,"failed payment rolls reservation back")
	for i in 180:s.advance(1.,false,true);s.advance(1.,true,false)
	check(s.status("A::cocoa").seconds==180,"pause and guest not real clock")
	for i in 180:s.advance(1.,true,true)
	check(s.status("A::cocoa").quantity==1 and s.status("A::cocoa").cause=="","normal restock reliably restores")
	var prior=s.to_save();var stolen:Array[String]=[]
	for i in 120:stolen.append_array(s.advance(1.,true,true))
	check(stolen.size()==1 and stolen[0]!="B::map","one theft, essential item protected")
	var target=stolen[0];var other="A::bell" if target=="A::cocoa" else "A::cocoa"
	check(s.status(target).quantity==0 and s.status(target).cause=="thief" and s.status(target).seconds==180 and s.status(other).quantity==prior.state[other].quantity,"all units of one item only, fixed restock deadline")
	var x=Ledger.new();x.configure(cat,1,0)
	check(x.restore(JSON.parse_string(JSON.stringify(s.to_save()))) and x.status(target)==s.status(target),"actual JSON preserves theft/restock")
	var corrupt=s.to_save();corrupt.state["B::map"]={"quantity":0,"cause":"thief","until":360.}
	check(not x.restore(corrupt) and x.status(target)==s.status(target),"invalid theft of protected item rejected atomically")
	check(x.advance(.1,true,true).is_empty() and x.status(target).quantity==0,"reloading never rerolls same theft")
	for i in 180:x.advance(1.,true,true)
	check(x.status(target).quantity==cat[target].capacity and x.status(target).cause=="","stolen item reliably replenishes")
	check(x.purchase(target,2,true,true,pay)=="ok" and balances[2]==8-cat[target].price,"purchase works after refill, correct seat")
	var a=Ledger.new();var b=Ledger.new();a.configure(cat,77,100);b.configure(cat,77,100)
	var a_events:Array[String]=[];var b_events:Array[String]=[]
	for i in 9000:a_events.append_array(a.advance(1./30.,true,true))
	for i in 18000:b_events.append_array(b.advance(1./60.,true,true))
	check(a_events==b_events and a_events.size()==1,"theft choice stable across frame rate")
	print("SHOP STOCK QA ",wins,"/",wins+fails)
	quit(1 if fails else 0)
