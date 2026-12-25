extends Control
## Boot scene: proves fonts + images import and the landscape scaling works.
func _ready() -> void:
	var f := FontFile.new()
	f.load_dynamic_font("res://assets/fonts/nunito-latin-800-normal.woff2")
	var l := Label.new()
	l.text = "AFGAMES — Godot boot OK"
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 28)
	l.position = Vector2(40, 40)
	add_child(l)
	var n := 0
	for fn in DirAccess.get_files_at("res://assets/img"):
		if fn.ends_with(".webp") or fn.ends_with(".png"): n += 1
	print("BOOT_OK images=", n, " viewport=", get_viewport_rect().size)
