extends SceneTree
const JOURNAL:=preload("res://scripts/dungeons/doc_quest_journal.gd")
func _initialize()->void:
 var empty={"tools":{}}
 var resident:String=JOURNAL.summarize(empty,false,false).detail
 var stream:String=JOURNAL.summarize(empty,false,true).detail
 var lan:String=JOURNAL.summarize(empty,true,false).detail
 var checks=[
   resident.contains("Hall of Mirrors • Find hidden gateway"),
   resident.contains("Mountain of Knives • Find hidden gateway"),
   resident.contains("Cauldron of Reincarnation • Access still closed"),
   stream.contains("Mountain of Knives • Access still closed"),
   lan.contains("Mountain of Knives • Access still closed"),
   stream.contains("Hall of Mirrors • Access still closed"),
   stream.contains("streamed world"),
   lan.contains("Hall of Mirrors • Access still closed"),
   lan.contains("local only"),
   not resident.contains("-61.") and not stream.contains("-61.") and not lan.contains("-61.") and not resident.contains("-100.") and not stream.contains("-100.") and not lan.contains("-100."),
 ]
 print("DOC JOURNAL MODE ",checks.count(true),"/",checks.size())
 quit(0 if not checks.has(false) else 1)
