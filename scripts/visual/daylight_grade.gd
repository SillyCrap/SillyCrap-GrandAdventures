extends RefCounted
## The sky still supplies the horizon and reflections. Only a restrained
## share of it lights matte surfaces; a cooler fill lets the key cast shape.
const CLEAR := Color("#c8d9ef")
const SNOW := Color("#d2dbea")
const STORM := Color("#cdd6e3")
const DIAMOND := Color("#c2d4ee")
const DUSK := Color("#a5a9d1")
const KEY_SNOW := Color("#f1f4fa")
const KEY_STORM := Color("#d9e2f0")


## Phones and handhelds use the Compatibility renderer, which adds light to colours as they're shown, not as they are: shade comes out nearly
## black there and snow burns out, for the same numbers. So there: more light from all round, less from the sun.
static var phones := RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func sun(energy: float) -> float: return energy * (0.74 if phones else 1.0)


static func configure(env: Environment) -> void:
	env.ambient_light_source=Environment.AMBIENT_SOURCE_BG
	apply(env,"snow",0.,0.,1.)


static func apply(env: Environment, kind: String, sunny: float, dusk: float, weight: float) -> void:
	var color:=SNOW
	var energy:=.36
	var sky_mix:=.20
	match kind:
		"clear":
			color=CLEAR
			energy=.30
			sky_mix=.14
		"blizzard":
			color=STORM
			energy=.34 # retain a soft floor when the fog is thick
			sky_mix=.20
		"diamond":
			color=DIAMOND
			energy=.32
			sky_mix=.16
		_:
			var east:=clampf(sunny,0.,1.)
			color=SNOW.lerp(CLEAR,east)
			energy=lerpf(.36,.30,east)
			sky_mix=lerpf(.20,.14,east)
	var gold:=clampf(dusk,0.,1.)
	if kind!="blizzard":
		color=color.lerp(DUSK,gold*.76)
		energy*=lerpf(1.0,.84,gold)
		sky_mix*=lerpf(1.0,.74,gold)
	if phones: energy*=1.6
	var k:=clampf(weight,0.,1.)
	env.ambient_light_color=env.ambient_light_color.lerp(color,k)
	env.ambient_light_energy=lerpf(env.ambient_light_energy,energy,k)
	env.ambient_light_sky_contribution=lerpf(env.ambient_light_sky_contribution,sky_mix,k)


static func key_color(authored: Color, kind: String, sunny: float) -> Color:
	match kind:
		"blizzard": return authored.lerp(KEY_STORM,.71)
		"snow": return authored.lerp(KEY_SNOW,.24*(1.0-clampf(sunny,0.,1.)))
		_: return authored
