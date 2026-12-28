extends RefCounted
class_name Mats
static func wood_texture()->Texture2D:return preload("res://assets/textures/painted/timber.png")
static func jadeite()->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=Color("#75bab0");m.emission_enabled=true;m.emission=Color("#36a879");return m
