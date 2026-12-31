extends VBoxContainer
## Read-only key pouch. Metallic key illustrations are original SVG vectors
## rendered once per type; disabled keys retain their empty slot silhouette.
const A = preload("res://scripts/pause_adventure.gd")
const COLORS := {"red":"#b35359","chess":"#d8bd77","gate":"#9e81df","cage":"#75bab0","mouth":"#80a35b"}
const ENGRAVINGS := {
	"red": '<path d="M18 18l5-5 5 5-5 5z"/>',
	"chess": '<path d="M15 13h7v7h-7zm7 7h7v7h-7z"/>',
	"gate": '<path d="M23 11l-8 13h7l-1 10 10-14h-8z"/>',
	"cage": '<path d="M16 13v15m7-15v15m7-15v15M14 13h18m-18 15h18" fill="none" stroke="#e9f9d7" stroke-width="2"/>',
	"mouth": '<path d="M14 22q9-15 18 0-9 12-18 0z"/><path d="M19 21l4 8 4-8" fill="#35291a"/>'
}
var cards: Dictionary = {}
var heading: Label

func setup(proof: Script) -> void:
	name="WonderlandKeyInventory"
	add_theme_constant_override("separation",6)
	heading=A.section("STRANGE KEYS",A.HONEY);add_child(heading)
	for id in proof.DOOR_IDS:
		var tint := Color(COLORS[id])
		var c := A.card(self,"quest",proof.KEY_LABEL[id],tint,"Not found","—")
		c.panel.name="WonderKey_"+id
		c.icon.texture=key_texture(id)
		c.icon.custom_minimum_size=Vector2(52,52)
		cards[id]=c

func display_rows(rows: Array) -> void:
	var earned:=0
	var test:=0
	for r in rows:
		if not cards.has(r.door):continue
		var c:Dictionary=cards[r.door]
		earned+=int(r.earned);test+=int(r.test)
		c.icon.modulate=Color.WHITE if r.earned or r.test else Color(.34,.34,.34,.52)
		A.update(c,"Collected • permanent" if r.earned else "Test only • not saved" if r.test else "Not found" if r.ready else "Waiting for host", "1" if r.earned else "TEST" if r.test else "—")
	heading.text="STRANGE KEYS  %d / 5"%earned + ("  (+%d TEST)"%test if test>0 else "")

static func key_texture(id: String) -> Texture2D:
	var tint:=Color(COLORS[id])
	var gem:=tint.to_html(false)
	var light:=tint.lightened(.50).to_html(false)
	var shape: String = ENGRAVINGS[id]
	# Antique brass edges, chased shank, tooth bitting and different enamel heads.
	var xml: String = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64"><defs><linearGradient id="metal" x1="0" x2="1" y1="0" y2="1"><stop stop-color="#fff0ba"/><stop offset=".32" stop-color="#c29a4e"/><stop offset=".58" stop-color="#83612b"/><stop offset=".79" stop-color="#f0ca79"/><stop offset="1" stop-color="#725021"/></linearGradient><radialGradient id="gem"><stop stop-color="#'+light+'"/><stop offset="1" stop-color="#'+gem+'"/></radialGradient></defs><g transform="rotate(-36 32 32)"><path d="M25 29v26h5v-6h8v-5h-7V29" fill="url(#metal)" stroke="#3c2b18" stroke-width="1.2"/><path d="M27 32v20" stroke="#f7d584" stroke-width="1"/><path d="M23 8C8 8 7 31 23 33c16-2 15-25 0-25z" fill="url(#metal)" stroke="#48331d" stroke-width="1.2"/><circle cx="23" cy="20" r="8" fill="url(#gem)" stroke="#f4d28a"/><g fill="#f5ddb0">'+shape+'</g><path d="M17 12q6-4 12 0M17 28q6 4 12 0" stroke="#fff0a2" stroke-opacity=".65" fill="none"/></g></svg>'
	var im:=Image.new()
	if im.load_svg_from_string(xml)!=OK:return null
	return ImageTexture.create_from_image(im)
