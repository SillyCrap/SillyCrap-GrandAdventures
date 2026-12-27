extends RefCounted
# QA only: static frame accumulator, owner-thread calls exclusively.
static var enabled:=false
static var depth:=0
static var root_usec:=0
static var rows:Dictionary={}
static func begin()->int:
	if not enabled:return -1
	depth+=1
	return Time.get_ticks_usec()
static func end(id:String,t:int)->void:
	if t<0:return
	var elapsed:=Time.get_ticks_usec()-t
	depth-=1
	if depth==0:root_usec+=elapsed
	var row:Array=rows.get(id,[0,0,0])
	row[0]+=elapsed;row[1]=maxi(row[1],elapsed);row[2]+=1
	rows[id]=row
static func take()->Dictionary:
	var result:Dictionary={"root_usec":root_usec,"calls":rows}
	root_usec=0;rows={}
	return result
