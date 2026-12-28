extends Node
var guest=false
var net:Node
var in_cutscene=false
var players:Array=[]
var split=false
var play=false
var pause=null
var story=null
var folk=null
var level=null
var day=null
var weather=null
var stiffles
var larry
func is_playing()->bool:return play
func local_split_menu_mode()->bool:return split
func menu_for(_slot:int):return null
func player(slot:int):
	for seat in players:
		if seat.slot==slot:return seat
	return null
