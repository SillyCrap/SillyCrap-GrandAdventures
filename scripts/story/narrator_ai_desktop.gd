extends "res://scripts/story/child_ai_desktop.gd"
## Narrator transport keeps the parent's loopback/model validation. llama.cpp
## additionally supports a local GBNF shape; no child request is changed.
var narrator_grammar:=""
func _probed()->void:
	if _provider!="llama_cpp" or narrator_grammar.is_empty() or _serial<0:
		super._probed();return
	_state="generating"
	_send("/v1/chat/completions",{"model":_model,"messages":_messages,"stream":false,"max_tokens":72,"temperature":0.55,"grammar":narrator_grammar},REPLY_SECONDS,"reply")
