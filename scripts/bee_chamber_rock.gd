extends RefCounted
## Visual-only sediment relief. Existing corners are shared exactly, so the
## playable upper cap and separately built collision floors never move.

const U := [0.0, 0.23, 0.52, 0.77, 1.0]
const V := [0.0, 0.20, 0.43, 0.57, 0.82, 1.0]

const CAVE_ROCK := preload("res://scripts/cave_rock_finish.gd")


static func panel(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		rock_center: Vector3, color: Color, key: int, strength: float) -> void:
	var outline := ((a+b+c+d)*0.25 - rock_center) * Vector3(1.0,0.0,1.0)
	var horizontal := ((b-a)+(d-c))*0.5
	var rise := ((c-a)+(d-b))*0.5
	var out := horizontal.cross(rise).normalized()
	if out.dot(outline) < 0.0:
		out = -out
	# Never add a lip above an established shelf deck.
	out = (out * Vector3(1.0,0.0,1.0)).normalized()
	var scale := minf(strength,minf(horizontal.length()*0.21,rise.length()*0.32))
	var grid := PackedVector3Array()
	var stride := U.size()
	for j in V.size():
		for i in stride:
			var u: float = U[i]
			var v: float = V[j]
			var edge := j == 0 or j == V.size()-1 or i == 0 or i == stride-1
			if not edge:
				u += hash_wave(key, i, j)*0.053
				v += hash_wave(key+13, i, j)*0.055
			var point := a.lerp(b,u).lerp(c.lerp(d,u),v)
			if not edge:
				# Rounded base, two square mineral steps, then a freshly split break.
				var strata: float = [0.0,0.28,-0.29,0.90,0.51,0.0][j]
				var slab := strata * (0.71 + hash_wave(key+7,i,0)*0.31)
				var crack := hash_wave(key,i,j)*0.29
				var taper := sin(u*PI)
				point += out * ((slab+crack)*scale*taper)
			grid.append(point)
	for j in V.size()-1:
		for i in stride-1:
			var k := j*stride+i
			var layer_factor: float = [0.86,1.07,0.80,1.17,1.02][j]
			var piece := color * (layer_factor + hash_wave(key+5,i,j)*0.075)
			var n := color.lerp(piece,0.82)
			tri(st,grid[k],grid[k+1],grid[k+stride],n)
			tri(st,grid[k+1],grid[k+stride+1],grid[k+stride],n.lerp(piece,0.65))


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func hash_wave(key: int, u: int, v: int) -> float:
	return sin(float(key)*1.79 + float(u)*3.21 + float(v)*1.09)


static func material() -> ShaderMaterial:
	return CAVE_ROCK.profile("amber_shelves")
