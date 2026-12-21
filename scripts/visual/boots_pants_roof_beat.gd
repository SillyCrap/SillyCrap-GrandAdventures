extends Node3D
## Only upper artwork is parented here. The floor, decks, door frames and
## every physics body remain in the grounded hall at their original poses.
const SECONDS_PER_BEAT := 60.0/112.0
const PIVOT := Vector3(6.55,3.35,-2.44)
var music: AudioStreamPlayer


func follow(playback: AudioStreamPlayer) -> void:
	name="StretchingUpperHall"
	music=playback


func _process(dt: float) -> void:
	var pose := Transform3D.IDENTITY
	if is_instance_valid(music) and music.playing:
		pose=beat_pose(music.get_playback_position(),clampf(float(music.get("_mix")),0.0,1.0))
	var k := 1.0-exp(-22.0*dt)
	# Interpolating Transform3D decomposes shear; interpolate axes instead.
	var b:=Basis(transform.basis.x.lerp(pose.basis.x,k),
		transform.basis.y.lerp(pose.basis.y,k),transform.basis.z.lerp(pose.basis.z,k))
	transform=Transform3D(b,transform.origin.lerp(pose.origin,k))


static func beat_pose(seconds: float, strength: float) -> Transform3D:
	var beat:=seconds/SECONDS_PER_BEAT
	var index:=floori(beat)
	var bar:=posmod(index/4,32)
	var beat_in_bar:=posmod(index,4)
	var fraction:=fposmod(beat,1.0)
	var makeup := .76 if bar<8 else 1.0
	var breakdown:=bar>=16 and bar<=18
	if breakdown:
		makeup=.18
	if bar>=30:
		makeup=.59
	var kicks := beat_in_bar in [0,2] if breakdown else (beat_in_bar<3 or not bar in [7,15,23,31])
	var lift: float=(smoothstep(.035,.22,fraction)*(1.0-smoothstep(.22,.74,fraction))) if kicks else 0.0
	var settle: float=(smoothstep(.62,.83,fraction)*(1.0-smoothstep(.83,1.0,fraction))) if kicks else 0.0
	var weight:=strength*makeup
	var vertical:=1.0+(.057*lift-.017*settle)*weight
	# Gentle sideways lean goes up with the roof and fades to zero at the
	# upper deck. Never translate the ground line or rotate a doorway.
	var side:=sin(beat*PI*.50)*(.028*lift+.006)*weight
	var fore:=cos(beat*PI)*.014*lift*weight
	var b:=Basis(Vector3.RIGHT,Vector3(side,vertical,fore),Vector3.BACK)
	return Transform3D(b,PIVOT-b*PIVOT)
