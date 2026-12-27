extends RefCounted
## Physical retailer identities independent of immutable SKU/save keys.
const BOG:=preload("res://scripts/bog_retail_sites.gd")
static func active_seller(vendor:String)->String:
 return BOG.active_seller(vendor)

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
