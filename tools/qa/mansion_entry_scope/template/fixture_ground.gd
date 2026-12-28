extends Node3D
# Physical mansion's own native ground story and stair collision remain
# exact; high mountain heightfield isn't mounted in this scoped fixture.
const PLAN=preload("res://scripts/scary_mansion_plan.gd")
func land_face_y(x:float,z:float)->float:return PLAN.grade(x,z,PLAN.CENTER.y-1.5)
