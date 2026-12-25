extends "res://scripts/snow_enemy_encounters.gd"
const ROAD := preload("res://scripts/lowland_snow_road.gd")
var fixture_land: Node3D
func _lowland_owner(_at: Vector3)->Node3D:return fixture_land.get_node_or_null("Ground")
func _lowland_y(at:Vector3)->float:return -7.0+(at.x+42.0)*5.0/11.0
func _lowland_snowy(at:Vector3)->bool:return ROAD.snow_at(fixture_land,at)
