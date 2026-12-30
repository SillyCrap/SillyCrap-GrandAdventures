#!/usr/bin/env python3
"""Exact LAN shop projection + stock/registry + extracted Folk counter predicate, isolated native scene."""
from pathlib import Path
import argparse
import os
import re
import shutil
import subprocess
import tempfile

DRIVER = """extends SceneTree
const Map=preload("res://scripts/lan_shop_map.gd")
const Stock=preload("res://scripts/shop_stock.gd")
const Retail=preload("res://scripts/shop_site_registry.gd")
const Bog=preload("res://scripts/bog_retail_sites.gd")
const Wardrobe=preload("res://scripts/cosmetic_wardrobe.gd")
const Folk=preload("res://folk_fixture.gd")
const Camp=preload("res://camp_fixture.gd")
class Main:
	extends Node3D
	var folk
	var level
class Actor:
	extends Node3D
	var char_name:=""
	var hidden_for_player:=false
	var role:=""
	var home:=Vector3.ZERO
class BogLevel:
	extends Node3D
	var made={}
class Frogs:
	extends Node3D
	var frogs=[]
	var bog
var total:=0
var bad:=0
var main=Main.new()
var folk=Folk.new()
var pet=Node3D.new()
var paid:=0
func check(ok:bool,label:String):
	total+=1
	bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func actor(n:String, at:Vector3, parent:Node, role:="keeper")->Actor:
	var a=Actor.new()
	a.char_name=n;a.role=role;a.home=at
	parent.add_child(a);a.global_position=at
	return a
func rows_at(at:Vector3)->Array:
	pet.global_position=at
	return Map.nearby(main,pet)
func sku(shop:String,item:String,stealable:bool=true)->Dictionary:
	return {"shop":shop,"item":item,"price":2,"capacity":2,"restock":180.,"stealable":stealable}
func find(rows:Array,item:String)->Array:
	for row in rows:
		if row[1]==item:return row
	return []
func debit(price:int,seat:int)->bool:
	if seat!=1 or price!=2:return false
	paid+=price;return true
func _initialize():
	call_deferred("run")
func run():
	root.add_child(main);main.add_child(folk);main.add_child(pet);main.folk=folk;folk.main=main
	var bog=BogLevel.new();bog.name="HoneyBog";main.add_child(bog);main.level=bog
	var ledger=Stock.new();folk.shop_stock=ledger
	var entries={}
	for row in [sku("Cheeks","eggs"),sku("Belton","gloves"),sku("Wrong-Way Ren","market_map",false),sku("Tilly Fir","market_chestnut"),sku(Bog.EXCHANGE,"market_rice_cake"),sku(Bog.TEA,"market_tea"),sku("Noodles","lantern_party_balloon")]:
		entries[Stock.item_key(row.shop,row.item)]=row
	check(ledger.configure(entries,7,0),"real ledger configured; original physical SKU keys")
	var cheeks=actor("Cheeks",Camp.SELL,main);folk.by_name["Cheeks"]=cheeks
	check(find(rows_at(Camp.SELL+Vector3(6,0,0)),"eggs").size()==7,"authentic egg counter continues 7m browsing")
	cheeks.global_position=Camp.SELL+Vector3(8,0,0)
	check(cheeks.visible and not folk.is_active_counter(cheeks,"eggs"),"roaming Cheeks remains visible but isn't selling")
	check(find(rows_at(cheeks.global_position),"eggs").is_empty(),"roaming Cheeks must not project eggs")
	cheeks.global_position=Camp.SELL
	check(find(rows_at(cheeks.global_position),"eggs").size()==7,"egg counter returns when actual Cheeks returns")
	cheeks.set_meta("retail_scenic",true)
	check(find(rows_at(cheeks.global_position),"eggs").is_empty(),"scenic former counter not advertised")
	cheeks.remove_meta("retail_scenic")
	var noodles=actor("Noodles",Vector3(0,0,0),main);folk.by_name["Noodles"]=noodles
	var belton=actor("Belton",Vector3(30,0,0),main);folk.by_name["Belton"]=belton
	check(find(rows_at(noodles.global_position),"gloves")[0]=="Belton","consolidated alias retains original stock key at real seller")
	check(find(rows_at(belton.global_position),"gloves").is_empty(),"former alias location doesn't sell")
	check(find(rows_at(noodles.global_position),"lantern_party_balloon").is_empty(),"character cosmetics stay outside ordinary SKU list")
	var ren=actor("Wrong-Way Ren",Vector3(60,0,0),main);folk.by_name["Wrong-Way Ren"]=ren
	check(find(rows_at(ren.global_position),"market_map")[3]==2,"protected map seller active")
	var map_key=Stock.item_key("Wrong-Way Ren","market_map")
	var thief_key=Stock.item_key("Tilly Fir","market_chestnut")
	ledger._empty(thief_key,"thief")
	check(find(rows_at(ren.global_position),"market_map")[5]=="thief" and ledger.status(map_key).quantity==2,"whole active alias venue closed including map display, underlying stock untouched")
	check(ledger.purchase(map_key,1,true,true,debit)=="sold_out" and paid==0,"actual map purchase blocked during whole-venue closure")
	for i in 180:ledger.advance(1.,true,true)
	check(find(rows_at(ren.global_position),"market_map")[3]==2 and Retail.closed_seconds(ledger,"Wrong-Way Ren")==0,"real timed restock reopens venue")
	check(ledger.purchase(map_key,1,true,true,debit)=="ok" and ledger.purchase(map_key,1,true,true,debit)=="ok" and paid==4,"maps still purchasable and consumable stock depletes")
	check(find(rows_at(ren.global_position),"market_map")[5]=="sold_out","ordinary depletion does not falsely blame thief")
	for i in 180:ledger.advance(1.,true,true)
	check(find(rows_at(ren.global_position),"market_map")[3]==2,"protected consumable stock really restocks")
	var counter=Bog.SITES[Bog.EXCHANGE].counter
	var site=Node3D.new();bog.add_child(site);bog.made[Bog.SITES[Bog.EXCHANGE].owner]=site
	check(rows_at(counter).is_empty(),"Bog structure without mounted cashier advertises no goods")
	var fake=actor(Bog.EXCHANGE,counter,main,"mountain_local");folk.by_name[Bog.EXCHANGE]=fake
	check(rows_at(counter).is_empty(),"by-name Bog imitation cannot advertise")
	var cast=Frogs.new();cast.name="BogFrogs";cast.bog=bog;bog.add_child(cast);cast.add_to_group("bog_frog")
	var cashier=actor(Bog.EXCHANGE,counter,cast,"mountain_local");cast.frogs.append(cashier)
	var exchange_rows=rows_at(counter)
	check(exchange_rows.size()==2 and not find(exchange_rows,"market_rice_cake").is_empty() and not find(exchange_rows,"market_tea").is_empty(),"actual authenticated Bog Exchange sells both legacy SKU aliases")
	check(rows_at(counter+Vector3.UP*2).is_empty(),"Bog vertical terrace gate is honored; no imitation fallback")
	cashier.hidden_for_player=true
	check(rows_at(counter).is_empty(),"hidden authentic cashier not advertised")
	cashier.hidden_for_player=false
	cashier.global_position=counter+Vector3(1,0,0)
	check(rows_at(counter).is_empty(),"authentic cashier outside surveyed mount cannot advertise")
	var wardrobe=Wardrobe.new()
	wardrobe.restore({"1":{"owned":["lantern_party_balloon"],"equipped":{"stiffles":"lantern_party_balloon"}}})
	check(wardrobe.owns(1,"lantern_party_balloon") and not wardrobe.owns(2,"lantern_party_balloon") and "lantern_party_balloon" in Wardrobe.character_ids("stiffles") and not "lantern_party_balloon" in Wardrobe.character_ids("larry"),"actual per-seat selected-character wardrobe identity preserved")
	var restored=Wardrobe.new();restored.restore(wardrobe.to_save())
	check(restored.owns(1,"lantern_party_balloon") and restored.equipped(1,"stiffles")=="lantern_party_balloon" and not restored.owns(2,"lantern_party_balloon"),"actual permanent ownership persists independently")
	check(Wardrobe.IDS.size()==79 and Wardrobe.CATALOG.size()==79,"actual current cosmetic catalogue intact")
	main.free()
	print("RETAIL_COUNTER_PROJECTION %d/%d"%[total-bad,total])
	quit(int(bad>0))
"""

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    ap.add_argument("--projection",type=Path)
    a=ap.parse_args()
    source=a.root/"scripts"
    with tempfile.TemporaryDirectory(prefix="retail-counter-scope-") as d:
        root=Path(d); scripts=root/"scripts"; scripts.mkdir()
        for name in ("shop_stock.gd","shop_site_registry.gd","bog_retail_sites.gd","cosmetic_wardrobe.gd"):
            shutil.copy2(source/name,scripts/name)
        shutil.copy2(a.projection or source/"lan_shop_map.gd",scripts/"lan_shop_map.gd")
        # Compass is irrelevant to this actual nearby projection; only its
        # three constants are needed for the unused wire validator to parse.
        (scripts/"quest_compass.gd").write_text('extends RefCounted\nconst MAX_PURCHASED=100\nconst IDS=[]\nconst PICKUP_ANCHORS={}\n')
        # The exact production eligibility method, rather than a fabricated
        # always-true vendor, is compiled into the smallest possible fixture.
        folk=(source/"folk.gd").read_text()
        method=re.search(r"^func is_active_counter\(.*?(?=\nfunc |\Z)",folk,flags=re.M|re.S).group().rstrip()
        (root/"folk_fixture.gd").write_text('extends Node\nconst BOG_RETAIL=preload("res://scripts/bog_retail_sites.gd")\nconst RETAIL_SITES=preload("res://scripts/shop_site_registry.gd")\nconst CHICK_CAMP_PLAN=preload("res://camp_fixture.gd")\nconst SHOP={"eggs":{},"gloves":{},"market_map":{},"market_chestnut":{},"market_rice_cake":{},"market_tea":{}}\nvar main\nvar by_name={}\nvar shop_stock\n'+method+'\n')
        coords=re.findall(r"^const (?:ORIGIN|SELL)\s*:=.*$", (source/"chick_camp_landform.gd").read_text(),flags=re.M)
        assert len(coords)==2
        (root/"camp_fixture.gd").write_text("extends RefCounted\n"+"\n".join(coords)+"\n")
        (root/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Retail Counter Scope"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        (root/"test.gd").write_text(DRIVER)
        env=dict(os.environ,XDG_DATA_HOME=str(root/"data"),XDG_CONFIG_HOME=str(root/"config"),XDG_CACHE_HOME=str(root/"cache"))
        for n in ("data","config","cache"):(root/n).mkdir()
        proc=subprocess.run(["godot","--headless","--path",d,"--script","res://test.gd"],env=env,capture_output=True,text=True,timeout=30)
        print(proc.stdout,end="")
        print(proc.stderr,end="")
        raise SystemExit(proc.returncode or int("SCRIPT ERROR" in proc.stdout+proc.stderr))
if __name__=="__main__":main()
