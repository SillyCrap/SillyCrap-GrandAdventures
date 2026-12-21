extends RefCounted
## Measured against each playable bind pose: limb name stem, then left and
## right fist center, cuff-to-knuckle axis, and fit. The authored gloves on
## Larry and Stiffles keep their original mounts in Powers.
const PRESETS := {
	"carl": ["frontlower", Vector3(.087,.083,.112), Vector3(.39,.64,.66), .51, Vector3(.018,.056,.187), Vector3(.08,.57,.82), .49],
	"belton": ["forearm", Vector3(-.066,.303,-.284), Vector3(.03,.86,-.51), .70, Vector3(-.135,.284,-.013), Vector3(-.40,.91,-.06), .70],
	"alf": ["frontlower", Vector3(.055,.178,-.051), Vector3(.22,.97,-.11), .57, Vector3(-.038,.158,.018), Vector3(-.19,.96,.20), .57],
	"casey": ["forecoffin", Vector3(.001,.020,-.023), Vector3(-.03,.84,-.54), .43, Vector3(-.004,.021,-.034), Vector3(.03,.84,-.54), .43],
	"cheeks": ["forearm", Vector3(-.206,.318,.098), Vector3(-.36,.93,-.02), .68, Vector3(.085,.169,-.077), Vector3(.23,.90,-.36), .68],
	"walter": ["forearm", Vector3(-.021,.133,.030), Vector3(-.04,.99,.16), .53, Vector3(-.012,.145,-.002), Vector3(-.17,.98,-.04), .53],
	"ram": ["forearm", Vector3(.134,.354,-.064), Vector3(.37,.93,-.02), .72, Vector3(.012,.201,-.179), Vector3(.21,.92,-.33), .66],
	"ralph": ["forearm", Vector3(-.131,.201,.096), Vector3(-.35,.93,.06), .79, Vector3(.091,.111,.107), Vector3(.27,.78,.57), .77],
	"gomez": ["forearm", Vector3(-.062,.163,-.251), Vector3(.12,.68,-.73), .75, Vector3(-.139,.133,-.019), Vector3(-.47,.86,-.19), .75],
	"cat_frantic": ["forearm", Vector3(.012,.114,-.017), Vector3(0,.94,-.34), .62, Vector3(.041,.115,-.034), Vector3(0,.70,-.71), .62],
}
# Exact cuff-to-fist direction of the reusable red Larry mesh, before the
# hero-specific hoof rotation. Using a preset axis keeps the cuff proximal.
const GLOVE_AXIS := Vector3(0,-.970,.243)


static func fit_for(key: String, side: int) -> Transform3D:
	var entry: Array = PRESETS[key]
	var offset := 1+side*3
	var direction: Vector3 = entry[offset+1]
	var turn := Quaternion(GLOVE_AXIS.normalized(),direction.normalized())
	return Transform3D(Basis(turn).scaled(Vector3.ONE*float(entry[offset+2])),entry[offset])
