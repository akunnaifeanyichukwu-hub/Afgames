class_name GameData
## Loads the JSON data files exported from the prototype (board paths, kinds, Afcards, store catalogue).
static var _c: Dictionary = {}

static func get_json(name: String):
	if not _c.has(name):
		var f := FileAccess.open("res://data/%s.json" % name, FileAccess.READ)
		assert(f != null, "missing data file " + name)
		_c[name] = JSON.parse_string(f.get_as_text())
	return _c[name]

static func board(game: String) -> Array:
	return get_json("afpact" if game == "afpact" else "aftrail")

static func last_index(game: String) -> int:
	return board(game).size() - 1
