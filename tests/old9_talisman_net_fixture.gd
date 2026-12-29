extends "res://scripts/net_coop.gd"
## An actual old v9 token on the ENet authentication exchange; no forged
## server-side result or direct call into its compatibility gate.
func _protocol_token()->PackedByteArray:return "SillyCrapGA:9".to_utf8_buffer()
