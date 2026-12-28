extends RefCounted
class_name Powers
const KINDS:=["honey","gloves","giant"]
const COLOR:={"honey":Color.YELLOW,"gloves":Color.RED,"giant":Color.BLUE}
static func grant(who:Node3D,kind:String,_main)->void:
	who.power=kind
	who.grants+=1
