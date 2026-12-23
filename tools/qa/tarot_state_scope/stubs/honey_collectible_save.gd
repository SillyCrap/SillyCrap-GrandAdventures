extends RefCounted
const POUCH_CREDIT := "pouch_credit"
const POUCH_CREDIT_BY_SEAT := "pouch_by_seat"
const KEY := "honey_collected"
const LEGACY_KEY := "honey_left"
static func capture(_main) -> Dictionary:
	return {POUCH_CREDIT:0,POUCH_CREDIT_BY_SEAT:{},KEY:{},LEGACY_KEY:[]}
static func restore(_main,_data) -> void: pass
