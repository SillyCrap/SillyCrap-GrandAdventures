extends "res://scripts/net_coop.gd"
## Actual prior protocol12 authentication token on native ENet exchange.
## No forged result or direct call to host compatibility check.
func _protocol_token()->PackedByteArray:return "SillyCrapGA:12".to_utf8_buffer()
