extends "res://scripts/net_coop.gd"
## Actual immediately prior protocol13 token on native ENet exchange.
## No forged result or direct compatibility calls.
func _protocol_token()->PackedByteArray:return "SillyCrapGA:13".to_utf8_buffer()
