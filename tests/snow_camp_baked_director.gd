extends "res://scripts/snow_enemy_encounters.gd"
var fixture_land:Node3D
var source
func _using_lowland(_at:Vector3)->bool:return true
func _lowland_owner(_at:Vector3)->Node3D:return fixture_land.get_node_or_null("Ground")
func _lowland_y(at:Vector3)->float:return source.ground_y(at.x,at.z)
func _lowland_snowy(at:Vector3)->bool:return LOWLAND.snow_at(fixture_land,at)
