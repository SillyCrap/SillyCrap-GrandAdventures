extends RefCounted
## Physical retailer identities independent of immutable SKU/save keys.
const BOG:=preload("res://scripts/bog_retail_sites.gd")
## Preserve original product ownership keys while geographically consolidating.
const CITY_ACTIVE:="Mountain Paper & Ink Keeper"
const CITY_TITLES:=["Ginger Steam Tea","Golden Honey Buns","Jade Thread & Silk","Lucky Pie Cart","Snowdrop Noodles","Lantern Maker","Little Paw Pottery","Warm Wool & Boots","Mountain Paper & Ink","Clover Dumplings","Bell Chime Traders","Amber Hot Chocolate","Mooncake Bakery","Snow Finch Apothecary","Honey Rice Kitchen","Red Cedar Gifts","Mountain Mugs","Tea & Trail Wraps","Lucky Warming House","Heavenly Candied Nuts"]
const ALIASES:={
 "Honey Fern":"Noodles","Carl":"Noodles","Belton":"Noodles","Gomez":"Auntie Ginger",
 "Cloud Cream Mei":"Copper Nose",
 "Mugsy":"Pipkin",
 "Tilly Fir":"Wrong-Way Ren","Fernwick":"Wrong-Way Ren","Tink Snowbell":"Wrong-Way Ren",
 "Wick":"Wrong-Way Ren","Bun Lu":"Wrong-Way Ren","Kiln Mei":"Wrong-Way Ren"
}
static func active_seller(vendor:String)->String:
 if vendor.ends_with(" Keeper") and vendor.trim_suffix(" Keeper") in CITY_TITLES:return CITY_ACTIVE
 return str(ALIASES.get(vendor,BOG.active_seller(vendor)))


## No second clock: actual outstanding theft-restock deadline only.
static func closed_seconds(ledger,vendor:String)->int:
 if not is_instance_valid(ledger):return 0
 var site:String=active_seller(vendor)
 var longest:=0
 for key in ledger._state:
  var row:Dictionary=ledger._state[key]
  if row.cause!="thief" or row.quantity!=0:continue
  if not ledger._catalog.has(key) or active_seller(ledger._catalog[key].shop)!=site:continue
  longest=maxi(longest,int(ledger.status(key).seconds))
 return longest

## Read-only availability; do not mutate real untouched stock.
static func availability(ledger,vendor:String,key:String)->Dictionary:
 var raw:Dictionary=ledger.status(key)
 if raw.is_empty():return raw
 var seconds:=closed_seconds(ledger,vendor)
 if seconds>0:return {"quantity":0,"capacity":raw.capacity,"cause":"thief","seconds":seconds}
 return raw
