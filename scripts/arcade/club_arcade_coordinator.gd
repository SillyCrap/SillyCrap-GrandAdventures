extends Node
## Shared local-only router; every machine owns its own display and sessions.
## The existing Main menu/input/camera/LAN gate consults this ONE aggregate.
var cabinets:Array[Node]=[]
var main:Node

func register(cabinet:Node)->void:
 if not cabinets.has(cabinet):cabinets.append(cabinet)

func unregister(cabinet:Node)->void:
 cabinets.erase(cabinet)
 if is_instance_valid(main) and main.is_inside_tree() and not main.is_queued_for_deletion() and main.pet_arcade==self:
  main._refresh_menu_pause.call_deferred()

func blocks(slot:int)->bool:
 for cabinet in cabinets:
  if is_instance_valid(cabinet) and cabinet.blocks(slot):return true
 return false

func owns_event(event:InputEvent)->bool:
 for cabinet in cabinets:
  if is_instance_valid(cabinet) and cabinet.owns_event(event):return true
 return false

func attach(host:Node)->void:
 main=host
 main.pet_arcade=self

func _exit_tree()->void:
 cabinets.clear()
 if is_instance_valid(main) and main.is_inside_tree() and not main.is_queued_for_deletion() and main.pet_arcade==self:
  main.pet_arcade=null
  main._refresh_menu_pause.call_deferred()
