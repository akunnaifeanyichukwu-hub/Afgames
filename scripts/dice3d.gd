class_name Dice3D
extends Node3D
## Real 3D dice: pip faces, a tumbling throw with bounces, and a clean landing on the rolled value.
const SIZE := .5
## which face normal shows each value (standard die: opposite faces add to 7)
const NORMAL := {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.BACK, 5: Vector3.FORWARD, 3: Vector3.RIGHT, 4: Vector3.LEFT}
const PIPS := {1: [4], 2: [0, 8], 3: [0, 4, 8], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
static var _tex: Dictionary = {}
var cubes: Array = []
var body_color := Color("fbf6ea")
var pip_color := Color("1b1b1b")

func _face_tex(n: int) -> ImageTexture:
	var key := "%d%s%s" % [n, body_color.to_html(), pip_color.to_html()]
	if _tex.has(key): return _tex[key]
	var S := 256; var img := Image.create(S, S, false, Image.FORMAT_RGBA8); img.fill(body_color)
	for i in PIPS[n]:
		var cx: float = S * (.25 + .25 * (i % 3)); var cy: float = S * (.25 + .25 * (i / 3)); var r: float = S * .075
		for y in range(int(cy - r - 2), int(cy + r + 2)):
			for x in range(int(cx - r - 2), int(cx + r + 2)):
				var d := Vector2(x - cx, y - cy).length()
				if d <= r + 1: img.set_pixel(x, y, body_color.lerp(pip_color, clampf(r + 1 - d, 0, 1)))
	img.generate_mipmaps(); var t := ImageTexture.create_from_image(img); _tex[key] = t; return t

func _make_cube() -> Node3D:
	var root := Node3D.new()
	var core := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3.ONE * SIZE * .985
	var cm := StandardMaterial3D.new(); cm.albedo_color = body_color; cm.roughness = .35; core.mesh = bm; core.material_override = cm; root.add_child(core)
	for n in NORMAL:
		var nrm: Vector3 = NORMAL[n]
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2.ONE * SIZE * .93
		var m := StandardMaterial3D.new(); m.albedo_texture = _face_tex(n); m.roughness = .3; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		q.mesh = pm; q.material_override = m
		q.transform = Transform3D(Basis(Quaternion(Vector3.UP, nrm)), nrm * SIZE * .4955)
		root.add_child(q)
	return root

func setup(count: int) -> void:
	for c in cubes: c.queue_free()
	cubes.clear()
	for i in count:
		var c := _make_cube(); add_child(c); cubes.append(c)
		c.position = Vector3((i - (count - 1) / 2.0) * .8, SIZE / 2, 0)
		c.quaternion = Quaternion(NORMAL[1], Vector3.UP)
	visible = false

func hide_dice() -> void: visible = false

## throws the dice towards the board centre and lands them on `vals`; await this
func roll(vals: Array, rng: RandomNumberGenerator) -> void:
	visible = true
	var count := cubes.size(); var tweens: Array = []
	for i in count:
		var c: Node3D = cubes[i]
		var end := Vector3((i - (count - 1) / 2.0) * .85 + rng.randf_range(-.12, .12), SIZE / 2, rng.randf_range(-.1, .2))
		var start := end + Vector3(rng.randf_range(-3.5, -2.5), 2.6, 3.4)
		var final_q := Quaternion(Vector3.UP, rng.randf_range(0, TAU)) * Quaternion(NORMAL[vals[i]], Vector3.UP)
		var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-.4, .4), rng.randf_range(-1, 1)).normalized()
		var spins := TAU * rng.randf_range(2.2, 3.2) * (1 if i % 2 == 0 else -1)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			var ease_t := 1.0 - pow(1.0 - t, 2.2)
			var p := start.lerp(end, ease_t)
			# three decaying bounces on the table
			p.y = SIZE / 2 + absf(cos(t * PI * 2.5)) * pow(1.0 - t, 1.6) * 2.6
			c.position = p
			c.quaternion = Quaternion(axis, spins * (1.0 - ease_t)) * final_q
		, 0.0, 1.0, 1.15 + i * .12)
		tweens.append(tw)
	await tweens.back().finished
