extends CharacterBody3D
# Physical capsule fixture, not the playable character's full controller.
var controlled=true
var puppet=false
var frozen=false
var menu_input_blocked=false
var fainted=false
var death_active=false
var snow_ram_epoch=0
var snow_ram_kind=""
var charging=0.0
var butt=0.0
var scooting=false
var glide=0.0
var moves={"sweep_live":false,"evading":false}
var _casey_arc=-1.
var _snow_slug_ram_until=-1.
var power_t=0.
var who="stiffles"
func _ready():
	collision_layer=1;collision_mask=1
	var s:=CapsuleShape3D.new();s.radius=.35;s.height=1.2
	var c:=CollisionShape3D.new();c.shape=s;c.position.y=.6;add_child(c)
func can_return_to_checkpoint()->bool:return not fainted
func _on_ride_surface(_p)->bool:return false
