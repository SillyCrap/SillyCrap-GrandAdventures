extends RefCounted
## Device-local settings presentation. Permission is an OS grant, not the
## game's preference. Request only from an explicit settings or nearby tap.
const RECORD_AUDIO := "android.permission.RECORD_AUDIO"

static func game_label(enabled: bool) -> String:
	return "Character voice conversation: ON" if enabled else "Character voice conversation: OFF"

static func android_permission_granted() -> bool:
	return OS.get_name() == "Android" and RECORD_AUDIO in OS.get_granted_permissions()

static func android_permission_presentation(enabled: bool, granted: bool) -> Dictionary:
	if granted:
		return {"label":"Microphone access: Allowed", "can_request":false, "hint":"Daughter / son • Nearby only. Nothing saved or sent."}
	if not enabled:
		return {"label":"Microphone access: Not allowed", "can_request":false, "hint":"Turn on character voice conversation to request microphone access."}
	return {"label":"Microphone access: Allow access", "can_request":true, "hint":"If Android won't ask: Settings → Apps → Grand Adventures → Permissions → Microphone → Allow."}

static func request_android_permission() -> bool:
	if OS.get_name() != "Android" or android_permission_granted():
		return false
	# Mark the prompt attempted, not granted. The OS can still deny it.
	SaveGame.set_setting("child_mic_permission_requested", true)
	return OS.request_permission(RECORD_AUDIO)
