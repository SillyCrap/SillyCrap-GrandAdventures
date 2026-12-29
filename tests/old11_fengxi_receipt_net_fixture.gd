extends "res://scripts/net_coop.gd"
## Actual prior protocol11 authentication token on native ENet exchange.
## No forged result or direct call to host compatibility check.
func _protocol_token()->PackedByteArray:return "SillyCrapGA:11".to_utf8_buffer()
