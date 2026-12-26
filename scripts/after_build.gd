extends RefCounted
## The world is built on a thread of its own while the opening film (or the loading goat) plays. Things that used to say
## "do this once everything's in" with call_deferred can't from there: the main thread would run them straight away,
## with the world half built. They're kept here instead, and run once the world has joined the game.

static var _todo: Array[Callable] = []
static var _hold_main := false

static func hold_main_during_construction(value:bool) -> void:
	_hold_main=value


static func do(what: Callable) -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id() and not _hold_main:
		what.call_deferred()
	else:
		_todo.append(what)


static func run() -> void:
	var now := _todo
	_todo = []
	for c in now:
		if c.is_valid():
			c.call()
