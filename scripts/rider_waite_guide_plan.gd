extends RefCounted
## Data and pure proximity decision logic for the owner's two NPC information guides.
## The actor installer activates these exact positions. No quest/capture/portal changes.
const ROLE := "dimension_guide"
const TALK_RANGE := 3.5
const SPECS := [
	{"id":"professor_chan_temporal_molter","name":"Professor Chan the Temporal Molter","alias":"Doc",
		"model":"professor_chan_temporal_molter_face_fidget","height":1.65,"local":Vector3(-6.,0.,-8.),
		"lines":["I'm Professor Chan. Five ancient dungeons hide some absolutely extraordinary technology!","Find those old gateways off the mountain trails. Open Inventory beside me to accept my recovery quest.","Bring the recovered tools here. I install the first of each in my workshop. Every adventurer must recover their own before touching my machines. The right components convert ten ordinary Jui Jui berries into one stored power."]},
	{"id":"marty_mcfly_temporal_drifter","name":"Marty McFly the Temporal Drifter","alias":"Marty",
		"model":"marty_mcfly_temporal_drifter_face_fidget","height":1.55,"local":Vector3(6.,0.,-8.),
		"lines":preload("res://scripts/story/marty_disturbance_state.gd").GUIDE_LINES},
]
static func exact_model_path(spec:Dictionary)->String:
	return "res://assets/models/folk/%s.gltf"%String(spec.model)
static func spec_by_id(id:String)->Dictionary:
	for spec:Dictionary in SPECS:
		if spec.id==id:return spec
	return {}
static func line(spec:Dictionary,index:int)->String:
	var lines:Array=spec.get("lines",[])
	return "" if lines.is_empty() else String(lines[posmod(index,lines.size())])
static func offer(distance:float,was_near:bool,speaking:bool,clock:float,next_line:float)->bool:
	return distance>=0. and distance<=TALK_RANGE and not speaking and (not was_near or clock>=next_line)
