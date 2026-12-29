extends "res://scripts/net_coop.gd"
## Actual old protocol10 auth token on native ENet exchange. No forged
## result or direct call to host compatibility gate.
func _protocol_token()->PackedByteArray:return "SillyCrapGA:10".to_utf8_buffer()
