extends RefCounted
## Explicit title selection only. No story start from direct programmatic
## Main.start(), guest joins or ordinary save discovery. The host title
## is the same explicit authority entry point as local fresh/resume.
static func prepare(main, fresh: bool) -> Dictionary:
	if not is_instance_valid(main) or main.is_playing() or main.guest or (main.net!=null and main.net.mode not in [0,1]):
		return {"ready":false,"reason":"not_authority_title"}
	var game=main.get_node_or_null("/root/Game")
	if game==null:return {"ready":false,"reason":"game_unavailable"}
	var chapter=game.opening_chapter
	if not fresh and not chapter.enrolled():return {"ready":false,"reason":"legacy_or_unenrolled"}
	if fresh and chapter.enrolled():return {"ready":false,"reason":"already_enrolled"}
	var producer=main.get_node_or_null("OpeningStoryAmbush")
	var cast=main.get_node_or_null("OpeningStoryCast")
	var daughter=main.get_node_or_null("NarratorDaughter")
	var director=main.get_node_or_null("OpeningCinematics")
	if not is_instance_valid(producer) or not is_instance_valid(cast) or not is_instance_valid(daughter) or not is_instance_valid(director):
		return {"ready":false,"reason":"story_components_unavailable"}
	var cold=main.level.valley.get("cold_jade_qa") if is_instance_valid(main.level.valley) else null
	if is_instance_valid(cold) and cold.state==cold.State.COLD:
		if cold.startup_pending(main,chapter,producer,cast,daughter,director,fresh):
			return {"ready":false,"home_ready":true,"reason":"home_ready_pending_actual_jade_native_certificate"}
		return {"ready":false,"reason":"pending_actual_jade_startup_refused"}
	if not daughter.can_prepare_story() or not director.can_prepare_story():
		return {"ready":false,"reason":"authentic_story_cast_or_presentation_unavailable"}
	if not chapter.certify_ambush(main,producer):
		return {"ready":false,"reason":"opening_route_preflight_failed"}
	if fresh:
		if not cast.can_prepare_fresh():
			chapter.invalidate_world_certificate()
			return {"ready":false,"reason":"fresh_cast_anchors_blocked"}
		if not chapter.begin_new_adventure():
			chapter.invalidate_world_certificate()
			return {"ready":false,"reason":"fresh_enrollment_refused"}
	if not cast.prepare_before_play():
		# Cast validates both actor destinations before changing either.
		# Fresh failure rolls back only newly started chapter authority.
		# A loaded unfinished adventure is never discarded or fake-completed.
		if fresh:chapter.reset()
		else:chapter.invalidate_world_certificate()
		return {"ready":false,"reason":"cast_stage_unavailable"}
	return {"ready":true,"reason":"ready"}
