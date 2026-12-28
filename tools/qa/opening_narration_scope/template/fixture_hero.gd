extends CharacterBody3D
var controlled=true
var puppet=false
var menu_input_blocked=false
var dozing=false
var fainted=false
var roster_dormant=false
var speech:Node
func can_return_to_checkpoint()->bool:return true
