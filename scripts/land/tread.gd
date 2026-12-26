extends RefCounted
## Where the ground's been trodden: one map for footprints in snow, squelched mud and flattened grass. It's kept in squares of 16 m,
## made as they're needed, the oldest given up first; the shaders look the right one up. Each spot remembers how hard it was pressed,
## when, and which way; what that looks like, and how fast it fills in again, is up to what's there (land.gdshader, land_plant.gdshader).
##
##   press(where, radius, how hard 0..1, which way)

const SIDE := 16.0
const PX := 256
const IN := 254.0                         # (one round the edge belongs to the neighbours, so there's no seam)
const PAGES := 40
const AROUND := 64
const FORGET := 215.0                     # seconds (it can only count to 256)

static var _me: RefCounted
static var _creation_lock := Mutex.new()
var pages := []                           # [square, bytes, changed, last pressed, how far it's been swept]
var _of := {}
var _tex: Texture2DArray
var _where: ImageTexture
var _table: Image
var _paints: Array = [] # only until the first press binds the texture array
var _binding_lock := Mutex.new()
var now := 0.0


static func one() -> RefCounted:
	_creation_lock.lock()
	if _me == null:
		_me = new()
	_creation_lock.unlock()
	return _me


## A material that wants to know.
static func tell(m: ShaderMaterial) -> void:
	var t = one()
	# A detached land builder can register a material while the title
	# stamps its first prints. Never publish a partly initialized atlas.
	t._binding_lock.lock()
	var ready: bool = t._tex != null
	if not ready and not m in t._paints:
		t._paints.append(m)
	t._binding_lock.unlock()
	if ready:
		t._hand(m)


func _hand(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tread_pages", _tex)
	m.set_shader_parameter("tread_where", _where)
	m.set_shader_parameter("trodden", true)


func _start() -> void:
	# Only the GPU needs all layers up front. They start identical, and the
	# CPU already has authoritative bytes for every occupied square.
	var blank := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	var layers: Array[Image] = []
	layers.resize(PAGES)
	layers.fill(blank)
	var atlas := Texture2DArray.new()
	atlas.create_from_images(layers)
	_table = Image.create(AROUND, AROUND, false, Image.FORMAT_R8)
	_where = ImageTexture.create_from_image(_table)
	_binding_lock.lock()
	_tex = atlas
	var pending := _paints
	_paints = []
	_binding_lock.unlock()
	for m in pending:
		_hand(m)


func _page(c: Vector2i) -> int:
	if _of.has(c): return _of[c]
	if _tex == null: _start()
	var i := pages.size()
	if i < PAGES: pages.append([c, PackedByteArray(), true, now, 0])
	else:
		i = 0
		for k in PAGES: if pages[k][3] < pages[i][3]: i = k
		var old: Vector2i = pages[i][0]; _of.erase(old); _table.set_pixel(posmod(old.x, AROUND), posmod(old.y, AROUND), Color(0, 0, 0)); pages[i] = [c, PackedByteArray(), true, now, 0]
	pages[i][1].resize(PX * PX * 4); _of[c] = i; _table.set_pixel(posmod(c.x, AROUND), posmod(c.y, AROUND), Color8(i + 1, 0, 0)); _where.update(_table); return i


func press(at: Vector3, radius: float, hard: float, way := Vector2.ZERO, long := 1.0) -> void:
	var r := radius * maxf(long, 1.0) + 0.14; var t := int(now) % 256; var ahead := way.normalized() if way.length() > 0.01 else Vector2(0, 1); var to := way.limit_length(1.0); var bx := int(to.x * 127.0 + 127.5); var bz := int(to.y * 127.0 + 127.5); var px := SIDE / IN
	for cz in range(floori((at.z - r) / SIDE), floori((at.z + r) / SIDE) + 1):
		for cx in range(floori((at.x - r) / SIDE), floori((at.x + r) / SIDE) + 1):
			var page: Array = pages[_page(Vector2i(cx, cz))]; var b: PackedByteArray = page[1]; page[1] = PackedByteArray(); page[2] = true; page[3] = now; var ox := (at.x - cx * SIDE) / px + 0.5; var oz := (at.z - cz * SIDE) / px + 0.5; var n := r / px
			for j in range(maxi(int(oz - n), 0), mini(int(oz + n) + 2, PX)):
				for i in range(maxi(int(ox - n), 0), mini(int(ox + n) + 2, PX)):
					var d := Vector2(i - ox + 0.5, j - oz + 0.5) * px; var along := d.dot(ahead) / maxf(long, 0.01); var gone := sqrt(along * along + pow(d.dot(ahead.orthogonal()), 2.0)); var p := hard * (1.0 - smoothstep(radius * 0.55, radius + 0.13, gone))
					if p < 0.02: continue
					var k := (j * PX + i) * 4; var was := b[k] / 255.0
					if was > 0.0: was *= 1.0 - minf(1.0, fposmod(now - b[k + 1], 256.0) / FORGET)
					b[k] = int(maxf(p, was) * 255.0); b[k + 1] = t
					if p >= was * 0.8: b[k + 2] = bx; b[k + 3] = bz
			page[1] = b


## Send what's changed to the screen, and clear up what's too old to count.
func turn(dt: float) -> void:
	now = fposmod(now + dt, 256.0 * 4096.0); RenderingServer.global_shader_parameter_set("tread_now", fposmod(now, 256.0))
	var sent := 0
	for i in pages.size():
		var page: Array = pages[i]
		if page[1].is_empty(): continue
		var b: PackedByteArray = page[1]; page[1] = PackedByteArray(); var k: int = page[4]
		for n in 40:
			if b[k * 4] > 0 and fposmod(now - b[k * 4 + 1], 256.0) > FORGET: b[k * 4] = 0; page[2] = true
			k = (k + 1) % (PX * PX)
		page[4] = k; page[1] = b
		if page[2] and sent < 6:
			page[2] = false
			sent += 1
			# Each upload owns its snapshot until the renderer is finished.
			# Never modify an Image that an earlier frame may still use.
			var layer := Image.create_from_data(PX, PX, false, Image.FORMAT_RGBA8, b)
			_tex.update_layer(layer, i)


## How hard it's pressed there now (0 if nobody's been).
func at(where: Vector3) -> float:
	var c := Vector2i(floori(where.x / SIDE), floori(where.z / SIDE))
	if not _of.has(c): return 0.0
	var b: PackedByteArray = pages[_of[c]][1]; var k := (int((where.z / SIDE - c.y) * IN + 1.0) * PX + int((where.x / SIDE - c.x) * IN + 1.0)) * 4; return b[k] / 255.0 * (1.0 - minf(1.0, fposmod(now - b[k + 1], 256.0) / FORGET))
