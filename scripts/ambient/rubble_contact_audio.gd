extends Node
## A one-shot real rubble impact. This node lives only on a few temporary
## stone fragments, not every physics body or loose decorative pebble.
var fragment:RigidBody3D

static func watch(body:RigidBody3D)->void:
	if not is_instance_valid(body):return
	var cue = new()
	cue.name="RubbleContactAudio"
	body.max_contacts_reported=1
	body.contact_monitor=true
	body.add_child(cue)

func _ready()->void:
	fragment=get_parent() as RigidBody3D
	if is_instance_valid(fragment):fragment.body_entered.connect(_contact,CONNECT_ONE_SHOT)

func _contact(other:Node)->void:
	if is_instance_valid(fragment):
		# The engine has actually reported a contact with a physics body.
		if other is PhysicsBody3D:
			var sfx:=get_node_or_null("/root/Sfx")
			if sfx and sfx.has_method("play_contact"):
				sfx.play_contact("rocks",fragment.global_position,-10.0,randf_range(.93,1.08))
		# The contact monitor is locked during body_entered emission.
		fragment.set_deferred("contact_monitor",false)
	queue_free()
