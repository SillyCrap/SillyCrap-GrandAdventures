extends SceneTree
const INVENTORY=preload("res://tools/land/standard_building_inventory.gd")
var checks:=0
var failures:=0
func _check(ok:bool,label:String):
 checks+=1;failures+=int(not ok);print("STANDARD ASSEMBLY INVENTORY ", "PASS " if ok else "FAIL ",label)
func _initialize():
 var source="a".repeat(64);var first="b".repeat(64);var second="c".repeat(64)
 var profile={"lite":false,"plain":false,"handheld":0}
 var row={"schema":1,"actual_native_host_verified":false,"building_source":source,"profile":profile.duplicate(true),"packs":{first:{"sha256":"d".repeat(64),"bytes":15},second:{"sha256":"e".repeat(64),"bytes":25}}}
 _check(INVENTORY.metadata_ok(row,profile,source),"exact data-only observed inventory")
 for change in [{"actual_native_host_verified":true},{"building_source":"f".repeat(64)},{"extra":true},{"profile":{"lite":true,"plain":true,"handheld":1}},{"packs":{}},{"packs":{first:{"sha256":"d".repeat(64),"bytes":0}}},{"packs":{"../invalid":{"sha256":"d".repeat(64),"bytes":15}}}]:
  var altered=row.duplicate(true);altered.merge(change,true)
  _check(not INVENTORY.metadata_ok(altered,profile,source),"wrong scope, source, profile or record rejected")
 var artifacts={"buildings/"+first+".res":row.packs[first],"buildings/"+second+".res":row.packs[second],"regions/lantern/index.res":{"sha256":"f".repeat(64),"bytes":35}}
 _check(INVENTORY.artifact_set_ok(row,artifacts),"exact native plan key + artifact set, other scopes unaffected")
 var missing=artifacts.duplicate(true);missing.erase("buildings/"+first+".res")
 _check(not INVENTORY.artifact_set_ok(row,missing),"missing original pack rejected")
 var extra=artifacts.duplicate(true);extra["buildings/"+"f".repeat(64)+".res"]=row.packs[first]
 _check(not INVENTORY.artifact_set_ok(row,extra),"unobserved pack rejected")
 var changed=artifacts.duplicate(true);changed["buildings/"+first+".res"].bytes=16
 _check(not INVENTORY.artifact_set_ok(row,changed),"changed exact pack size rejected")
 print("STANDARD ASSEMBLY INVENTORY FINAL ", checks-failures,"/",checks);quit(0 if failures==0 else 1)
