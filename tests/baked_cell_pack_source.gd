extends Resource
@export var w := 0
@export var d := 0
@export var step := 2.0
@export var from := Vector2.ZERO
@export var h := PackedFloat32Array()
@export var lies := {}
@export var maps := {}
@export var order := {}
@export var cells: Array[Array] = []
@export var strewn := {}
@export var notes := {}
