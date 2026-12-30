extends RefCounted
## Spatial puzzle foley belongs to the actual dungeon realm/world, not
## the root Sfx pool. A fixed set of room children is reused per mechanism.
const ROOT_NAME := "PuzzleMechanismAudio"
const PROFILE := {
	"mirror": ["res://assets/sfx/ambient/contact_metal_01.ogg", 4, -14.0, 12.0, 2.0],
	"valve": ["res://assets/sfx/ambient/contact_metal_01.ogg", 2, -16.0, 12.0, 2.0],
	"sluice": ["res://assets/sfx/ambient/dungeon_sluice_release.ogg", 2, -15.0, 14.0, 2.4],
	"loom": ["res://assets/sfx/ambient/contact_wood_metal_01.ogg", 4, -14.0, 12.0, 2.0],
}

## Inputs are local authored object positions. Never accept a packet-supplied
## sound path, gain, world coordinate, actor or arbitrary node name.
static func play(room: Node3D, kind: String, index: int, at: Vector3, pitch: float=1.0) -> bool:
	if not is_instance_valid(room) or not room.is_inside_tree() or not room.is_visible_in_tree() or room.get_tree().paused or not at.is_finite() or not PROFILE.has(kind):return false
	var spec: Array=PROFILE[kind]
	if index<0 or index>=int(spec[1]) or not is_finite(pitch) or not ResourceLoader.exists(spec[0]):return false
	var group:=room.get_node_or_null(ROOT_NAME) as Node3D
	if group==null:
		group=Node3D.new();group.name=ROOT_NAME;room.add_child(group)
	var name_ := "%s_%d"%[kind,index]
	var player:=group.get_node_or_null(name_) as AudioStreamPlayer3D
	if player==null:
		var clip:=load(spec[0]) as AudioStream
		if clip==null:return false
		if clip is AudioStreamOggVorbis and clip.loop:
			clip=clip.duplicate() as AudioStreamOggVorbis;clip.loop=false
		player=AudioStreamPlayer3D.new();player.name=name_;player.stream=clip
		player.bus="SFX" if AudioServer.get_bus_index("SFX")>=0 else "Master"
		player.max_distance=float(spec[3]);player.unit_size=float(spec[4]);player.volume_db=float(spec[2])
		player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		group.add_child(player)
	player.position=at
	player.pitch_scale=clampf(pitch,.8,1.2)
	player.stop();player.play()
	return true

## Quietly silence an old visit/reset. Keep the fixed bounded voices for the
## next admitted visit; freeing a room also frees all its local players.
static func stop(room: Node3D) -> void:
	if not is_instance_valid(room):return
	var group:=room.get_node_or_null(ROOT_NAME) as Node3D
	if group==null:return
	for player in group.get_children():
		if player is AudioStreamPlayer3D:player.stop()

## A packet gap may describe catch-up, not a fresh audible interaction.
static func live_delta(previous: int, revision: int) -> bool:
	return previous>=1 and revision==previous+1
