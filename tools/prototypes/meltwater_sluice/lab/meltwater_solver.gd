extends RefCounted
## Six gravitational cells. Volumes are m³; external inlet and outlet are metered.
const DX := 2.2
const WIDTH := 2.0
const AREA := DX * WIDTH
const BEDS := [1.16, 0.98, 0.76, 0.54, 0.33, 0.10]
const N := 6
var volume := PackedFloat64Array([5.3, 0.0, 0.0, 0.0, 0.0, 0.0])
var flow := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0]) # m³/s; positive east
var gate := 0.0
var occupied := PackedFloat64Array([0.0,0.0,0.0,0.0,0.0,0.0])
var inlet_total := 0.0
var outlet_total := 0.0
var inlet_rate := 0.11
var header_remaining := 0.64 # finite snowmelt header cannot overfill the first basin
var inlet_now := 0.0
var span_scale := 1.0
var cell_span := DX
var surface_area := AREA
var outlet_rate := 0.28


# Shorten an authored installation in its own coordinate system, without
# scaling any rigid body. Volumes and feed rates scale with cross-section area.
func resize_run(horizontal_scale: float) -> void:
	assert(inlet_total==0.0 and outlet_total==0.0 and absf(span_scale-1.0)<.001)
	span_scale=clampf(horizontal_scale,.39,1.0)
	cell_span=DX*span_scale
	surface_area=AREA*span_scale
	volume[0]*=span_scale
	header_remaining*=span_scale
	inlet_rate*=span_scale
	outlet_rate*=span_scale


func head(i: int) -> float:
	# Occupancy moves the free surface but is not fluid mass. A rock in
	# a dry basin cannot create liquid or send it downstream.
	return BEDS[i] + (volume[i] + (occupied[i] if volume[i]>.001 else 0.0)) / surface_area


func mass() -> float:
	var total := 0.0
	for amount in volume:
		total += amount
	return total


func advance(dt: float) -> void:
	var left := maxf(dt, 0.0)
	while left > 0.000001:
		var h := minf(left, 1.0 / 60.0)
		_tick(h)
		left -= h


func _tick(dt: float) -> void:
	var input := minf(header_remaining,maxf(inlet_rate, 0.0) * dt)
	header_remaining -= input
	inlet_now = input/dt
	volume[0] += input
	inlet_total += input
	var change := PackedFloat64Array()
	change.resize(N)
	var request := PackedFloat64Array()
	request.resize(N-1)
	var outgoing := PackedFloat64Array()
	outgoing.resize(N)
	for i in N-1:
		var sill := maxf(BEDS[i], BEDS[i+1])
		var a := maxf(head(i) - sill, 0.0)
		var b := maxf(head(i+1) - sill, 0.0)
		var diff := a-b
		var wet := minf(maxf(a,b)/0.14, 1.0)
		var aperture := clampf(gate,0.0,1.0) if i==0 else 1.0
		var q := signf(diff) * 1.55 * span_scale * aperture * wet * sqrt(absf(diff)) * dt
		request[i] = q
		outgoing[i if q>=0.0 else i+1] += absf(q)
	var drain := maxf(outlet_rate,0.0)*sqrt(volume[N-1]/surface_area)*dt
	outgoing[N-1] += drain
	var limit := PackedFloat64Array()
	limit.resize(N)
	for i in N:
		limit[i] = minf(1.0, volume[i]/outgoing[i]) if outgoing[i] > 0.0 else 1.0
	for i in N-1:
		var q := request[i]*limit[i if request[i]>=0.0 else i+1]
		change[i] -= q
		change[i+1] += q
		flow[i] = q/dt
	drain *= limit[N-1]
	change[N-1] -= drain
	outlet_total += drain
	for i in N:
		volume[i] = maxf(volume[i]+change[i],0.0)


func sample(x: float) -> Vector3:
	# Return [surface Y, wet depth, eastward current m/s]. Outside is dry.
	var i := floori((x+cell_span*0.5)/cell_span)
	if i<0 or i>=N:
		return Vector3.ZERO
	var depth := volume[i]/surface_area
	if depth < 0.012:
		return Vector3(BEDS[i],0.0,0.0)
	var west := flow[i-1] if i>0 else inlet_now
	var east := flow[i] if i<N-1 else outlet_rate*sqrt(depth)
	var current := clampf((west+east)*0.5/(WIDTH*maxf(depth,0.09)),-2.6,2.6)
	return Vector3(head(i),head(i)-BEDS[i],current)
