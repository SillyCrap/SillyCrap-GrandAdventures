extends Node3D
var players:Array=[]
var guest=false
var net=null
var level:Node3D
var folk:Node
var in_cutscene=false
var playing=true
func is_playing()->bool:return playing
func menu_for(_slot:int):return null
func player(slot:int):
	for p in players:
		if p.slot==slot:return p
	return null
