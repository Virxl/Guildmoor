extends RefCounted
## Called in place of draw_string in the disposable test copy only. Keep the last
## paint for each control so a static card counts even when it hasn't redrawn.
static var active := false

static func line(c: CanvasItem, f: Font, at: Vector2, s: String, align: HorizontalAlignment, width: float, z: int, colour := Color.WHITE) -> void:
	c.draw_string(f, at, s, align, width, z, colour)
	_record(c, f, at, s, align, width, z, colour, 0)

static func multi(c: CanvasItem, f: Font, at: Vector2, s: String, align: HorizontalAlignment, width: float, z: int, limit: int, colour: Color) -> void:
	c.draw_multiline_string(f, at, s, align, width, z, limit, colour)
	_record(c, f, at, s, align, width, z, colour, limit)

static func _record(c: CanvasItem, f: Font, at: Vector2, s: String, align: HorizontalAlignment, width: float, z: int, colour: Color, limit: int) -> void:
	if not active or not c is Control: return
	var frame := Engine.get_process_frames()
	if c.get_meta(&"_painted", -1) != frame:
		c.set_meta(&"_painted", frame); c.set_meta(&"_lines", [])
	if s != "" and colour.a > 0.1:
		c.get_meta(&"_lines").append([f, at, s, align, width, z, limit])
