extends Node
var mansion_entry=preload("res://scripts/story/mansion_entry_state.gd").new()
var owners:Dictionary={}
func wallet_owner(p)->int:return owners.get(p,0)
