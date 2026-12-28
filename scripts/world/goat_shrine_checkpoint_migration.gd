extends RefCounted
## Pure saved ordinary kettle identity migration; no world scripts or load side effects.
const OLD_CHECKPOINT:=Vector3(-31.96,30.515,-30.8)
const NEW_CHECKPOINT:=Vector3(-135.554466,138.041115,-700.042286)

static func migrate_checkpoint(at:Vector3)->Vector3:
	return NEW_CHECKPOINT if at.distance_to(OLD_CHECKPOINT)<.18 else at

