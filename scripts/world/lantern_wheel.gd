extends Node3D
## Casey's water wheel, going round. (lantern_tavern.gd makes it.)
var turn := 0.0
func _process(dt: float) -> void: turn = fposmod(turn + dt * (0.72 + 0.05 * sin(turn * 3.0)), TAU); basis = Basis(Vector3.UP, -0.18) * Basis(Vector3.BACK, turn)
