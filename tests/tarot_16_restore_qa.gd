extends SceneTree
## Test actual Tarot carousel/locked selection with authentic #16 JPEG art
## supplied as ImageTexture, independent of asset import cache. In standalone
## fixture only the unrelated pause page style helper is a presentation shim.
class TestMenu extends Control:
	func _button(text_:String,into:Control,action:Callable)->Button:
		var b:=Button.new()
		b.text=text_
		b.pressed.connect(action)
		into.add_child(b)
		return b
var count:=0
var failures:=0
func check(c:bool,message:String)->void:
	count+=1
	if not c:
		failures+=1
		push_error("FAIL: "+message)
func texture(path:String)->Texture2D:
	var im:=Image.new()
	if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
		return null
	return ImageTexture.create_from_image(im)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var inventory:Script=load("res://scripts/tarot_inventory.gd")
	var a=inventory.new()
	var b=inventory.new()
	var menu_a:=TestMenu.new()
	var menu_b:=TestMenu.new()
	root.add_child(menu_a)
	root.add_child(menu_b)
	menu_a.add_child(a)
	menu_b.add_child(b)
	var original:Dictionary=a._read_catalog()
	var data:Dictionary=original.duplicate(true)
	var mutable_cards:Array=[]
	for raw:Dictionary in original.cards:
		mutable_cards.append({"id":int(raw.id),"title":str(raw.title),"face":str(raw.face),"thumb":str(raw.thumb)})
	data.cards=mutable_cards
	var fallback:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/tarot/cards.json"))
	var ids:Array=[]
	var card_id:=16
	var target:Dictionary={}
	for card:Dictionary in data.cards:
		ids.append(card.id)
		if card.id==card_id:target=card
	check(ids==range(-1,25),"exact ordered inclusive IDs -1 through 24")
	var equal:bool=data.cards.size()==fallback.cards.size()
	for i in data.cards.size():
		var l:Dictionary=data.cards[i]
		var r:Dictionary=fallback.cards[i]
		equal=equal and l.id==int(r.id) and l.title==r.title and l.face==r.face and l.thumb==r.thumb
	check(equal,"GDScript and JSON catalogs exact match")
	check(target.title=="The Ruin","owner title preserved")
	check(target.face=="res://assets/ui/tarot/face_16.jpg" and target.thumb=="res://assets/ui/tarot/thumb_16.jpg","correct actual art paths")
	var face:=texture(target.face)
	var thumb:=texture(target.thumb)
	check(face!=null and face.get_size()==Vector2(1536,2048),"authentic face native canvas")
	check(thumb!=null and thumb.get_size()==Vector2(192,256),"authentic thumbnail native canvas")
	target.face=face
	target.thumb=thumb
	a.populate(menu_a,data)
	b.populate(menu_b,data)
	await process_frame
	var idx:int=ids.find(card_id)
	a._select(idx)
	b._select(idx)
	var lock:Texture2D=a.preview.texture
	check(a.selected_card_id()==16 and a.status.text=="0 / 26 earned","correct index and owned count")
	check(lock!=null and lock!=face and a.caption.text.begins_with("Card 16 • Locked"),"#16 locked generic art")
	check(a.primary_card.tooltip_text=="Card 16 • Locked","no spoiler tooltip")
	check(a.obtained_ids.is_empty() and b.obtained_ids.is_empty(),"catalog enrollment awards nothing")
	a.set_access([],true)
	check(a.preview.texture==face and a.caption.text=="The Ruin","preview reveals authentic face")
	check(a.obtained_ids.is_empty() and a.status.text=="0 / 26 earned  •  DEV","preview not ownership")
	check(b.preview.texture==lock and b.caption.text.begins_with("Card 16 • Locked"),"preview remains seat-private")
	a._select(idx-1)
	check(a.card_images[3].texture==thumb,"neighbor uses authentic #16 thumbnail")
	a._select(idx)
	a.set_access([],false)
	check(a.preview.texture==lock and not a.preview_cheat,"revoke restores lock")
	a.set_access([16],false)
	check(a.preview.texture==face and a.caption.text=="The Ruin" and a.status.text=="1 / 26 earned","earned ID reveals art")
	check(b.preview.texture==lock and b.obtained_ids.is_empty(),"ownership seat-private")
	a.set_access([],false)
	a.cycle(-1)
	check(a.selected_card_id()==15,"ordered previous #15")
	a.cycle(2)
	check(a.selected_card_id()==17,"ordered next #17")
	a._select(idx)
	check(a.preview.texture==lock and a.obtained_ids.is_empty(),"no residual face after ownership removed")
	print("Tarot #16 restore: %d/%d checks passed"%[count-failures,count])
	quit(1 if failures else 0)
