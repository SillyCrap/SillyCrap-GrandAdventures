extends CharacterBody3D
class_name Pet
var controlled:=true
var puppet:=false
var prefix:="p1_"
var roster_dormant:=false
var fainted:=false
var death_active:=false
var char_name:="fixture_player"
var power:=""
var speech=null
var chews:=0
var grants:=0
var rig=null
var menu_input_blocked:=false
func chew()->void:chews+=1
func can_return_to_checkpoint()->bool:return not (death_active or fainted or puppet or roster_dormant)
