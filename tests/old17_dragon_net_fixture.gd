extends "res://scripts/net_coop.gd"
## Exact old token on native production NetCoop/SceneMultiplayer exchange.
## This probe accepts the newer host's challenge to isolate the HOST's
## rejection of the previous version, rather than voluntarily disconnect.
var legacy_sent:=false
var new_host_seen:=false
func _protocol_token()->PackedByteArray:return "SillyCrapGA:17".to_utf8_buffer()
func _send_protocol_auth(id:int)->void:
	var api=multiplayer as SceneMultiplayer
	legacy_sent=api!=null and api.send_auth(id,_protocol_token())==OK
	if not legacy_sent:_protocol_auth_failed(id)
func _receive_protocol_auth(id:int,data:PackedByteArray)->void:
	new_host_seen=data==("SillyCrapGA:%d"%PROTO).to_utf8_buffer()
	var api=multiplayer as SceneMultiplayer
	if api!=null:
		_protocol_verified[id]=true
		api.complete_auth(id)
