extends RefCounted
## The phone's side of the reminders, for the tests.
signal answered(yes: bool)
var ok := false; var says := true; var asked := 0; var cleared := 0; var shown := 0; var planned := []
func allowed() -> bool: return ok
func ask() -> void: asked += 1; ok = ok or says; answered.emit(ok)
func plan(id: int, seconds: int, title: String, text: String) -> void: planned.append([id, seconds, title, text])
func clear() -> void: cleared += 1; planned.clear()
func last() -> int: return shown
