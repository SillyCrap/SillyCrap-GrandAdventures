extends "res://scripts/opening_story_ambush.gd"
## Test-only observation of genuine accepted source ram hits. The actual
## opening state remains unenrolled/uncertified in this scope; calling super
## therefore retires the unclaimed pack without fake story progression.
var observed_completed:=false
var accepted_hits:=0
func actor_defeated(actor:Node3D)->void:
 var pack:Array=zones[OPENING_ID].pack
 if pack.size()==3 and pack.all(func(n):return is_instance_valid(n) and n.life==0 and n.hits_taken>=n.maximum_life):
  accepted_hits=0
  for n in pack:accepted_hits+=n.hits_taken
  observed_completed=true
 super.actor_defeated(actor)
