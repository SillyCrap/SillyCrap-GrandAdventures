extends SceneTree
const STATE=preload("res://scripts/jui_conversion_state.gd")
const TOOLS=preload("res://scripts/dungeons/dungeon_tool_catalog.gd")
const RUNTIME=preload("res://scripts/jui_conversion_runtime.gd")
var checks:=0
var fails:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:fails+=1;push_error("FAIL "+msg)
	else:print("PASS "+msg)
func _initialize()->void:run.call_deferred()
func run()->void:
	var g=root.get_node("Game")
	g.reset()
	var s=g.jui_conversions
	check(TOOLS.APPROVED_RECIPES.is_empty(),"production mappings intentionally unapproved")
	for tool:String in TOOLS.TOOLS:
		var spec:Dictionary=TOOLS.TOOLS[tool]
		check(not s.collect_dungeon_tool(1,spec.dungeon,"bogus") and not s.deliver_tool(1,tool),"no fake receipt / handover "+tool)
		check(s.collect_dungeon_tool(1,spec.dungeon,spec.receipt),"exact native receipt maps "+tool)
		check(s.row(1).tools[tool]=="carried" and not s.row(2).tools.has(tool),"seat-owned carried "+tool)
		check(not s.collect_dungeon_tool(1,spec.dungeon,spec.receipt) and not s.award_part(1,spec.dungeon,"honey"),"duplicate/direct recipe refused "+tool)
		check(s.deliver_tool(1,tool) and not s.deliver_tool(1,tool),"one delivery "+tool)
		check(s.row(1).tools[tool]=="delivered" and s.row(1).parts.is_empty(),"delivered, unapproved recipe stays locked "+tool)
		check(s.collect_dungeon_tool(2,spec.dungeon,spec.receipt),"independent seat can earn same unique "+tool)
	for i in 10:s.store_berry(1)
	check(not s.convert(1,"honey") and s.berries(1)==10,"no conversion until mapping approved")
	var saved=g.wallet_save()
	g.restore_wallets(JSON.parse_string(JSON.stringify(saved)))
	check(g.jui_conversions.row(1)==saved["1"].jui and g.jui_conversions.row(2)==saved["2"].jui,"exact Game wallet JSON preserves both carried/delivered")
	check(STATE.valid_wire(g.jui_conversions.row(1)),"canonical five-field private wire validated")
	var bad=g.jui_conversions.row(1);bad.tools["arbitrary"]="delivered"
	check(not STATE.valid_wire(bad),"unknown tool wire rejected")
	var legacy={"berries":4,"parts":{},"converted":{},"equipped":""}
	s.restore_row(3,legacy)
	check(s.berries(3)==4 and s.row(3).tools.is_empty(),"legacy 4-field save loads")
	var forged=STATE.empty_row();forged.parts.honey="cauldron_of_reincarnation";forged.converted.honey=8;forged.equipped="honey"
	s.restore_row(3,forged)
	check(s.row(3)==STATE.empty_row(),"canonical unlock/charge without approved delivered tool never restored")
	# Explicit, non-canon fixture associations only. Test every existing kind.
	var mapping={"hall_optical_tool":"honey","knives_jade_fan":"gloves","cauldron_trial_bell":"giant"}
	var mapped=STATE.new(mapping)
	for tool:String in mapping:
		var d:Dictionary=TOOLS.TOOLS[tool]
		var k:String=mapping[tool]
		for i in 10:mapped.store_berry(1)
		check(mapped.collect_dungeon_tool(1,d.dungeon,d.receipt) and not mapped.convert(1,k),"test recipe still locked while carried "+k)
		check(mapped.deliver_tool(1,tool) and mapped.convert(1,k) and mapped.berries(1)==0,"delivered tool unlocks exact ten berry test recipe "+k)
		check(mapped.equip(1,k) and mapped.spend_equipped(1)==k and mapped.spend_equipped(1)=="","one use of test recipe "+k)
	var migrated=STATE.new(mapping);migrated.restore_row(1,saved["1"].jui)
	check(migrated.row(1).parts.size()==3,"already-delivered future authorized recipe derives on load")
	check(migrated.row(1).tools.size()==5 and not migrated.row(1).parts.has("dragon_vault_pearl"),"other tools retained; no extra recipe")
	print("DUNGEON TOOL WALLET QA ",checks-fails,"/",checks)
	quit(1 if fails else 0)
