class_name GameScene
extends Node3D
## Playable offline game: board + dice + pawns + HUD, driven by the pure Rules engine.
## Rules compute a whole turn as events; this scene animates them in order.
signal finished(summary: Dictionary)
const COLORS := ["e8281c", "2a9a12", "f5b800", "1a62d6", "6f747a"]   # You, then bots
const KIND_TEXT := {
	"boot1": "Green boots · Move forward 1 step", "boot2": "Grey boots · Move 2 steps forward", "fwd3": "Big leap · Move 3 steps forward",
	"haz": "Hazard · Move backward", "tri": "Hazard · Move backward", "reflect": "Reflect · Wait for your next turn",
	"refresh": "Refresh! Roll again or swing", "A": "Aftrail block", "T": "Aftour block", "R": "Afregion block"}

var board: Board3D
var dice: Dice3D
var g: Dictionary
var agent := BotAgent.new()
var auto_human := false          # tests: the human plays by itself
var speed := 1.0
var ui: CanvasLayer
var tip: Label
var banner: Label
var chips: Array = []
var _tap := false
var font: FontFile

func start(game: String, rule: String, names: Array, opts: Dictionary = {}) -> void:
	font = FontFile.new(); font.load_dynamic_font("res://assets/fonts/nunito-latin-800-normal.woff2")
	board = Board3D.new(); add_child(board); board.build(game)
	dice = Dice3D.new(); add_child(dice); dice.position = Vector3(0, Board3D.TOP, .6); dice.setup(2 if opts.get("dbl", true) else 1)
	var ps: Array = []
	for i in names.size(): ps.append({name = names[i], me = i == 0, bot = i != 0})
	g = Rules.new_game(game, rule, ps, opts, opts.get("seed", 0))
	dice.setup(1 if (game == "aftrail" and rule == "C") else (2 if g.opts.dbl else 1))
	_shown_pos = g.players.map(func(p): return p.pos)
	for i in names.size():
		board.add_pawn(Color(COLORS[i]))
	for i in names.size(): _layout(g.players[i].pos)
	_build_ui()
	_loop()

func _build_ui() -> void:
	ui = CanvasLayer.new(); add_child(ui)
	var tapper := Control.new(); tapper.set_anchors_preset(Control.PRESET_FULL_RECT); tapper.gui_input.connect(_input_ev); ui.add_child(tapper)
	tip = _label(30, Color.WHITE); tip.position = Vector2(0, 420); tip.size = Vector2(1034, 40); tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ui.add_child(tip)
	banner = _label(34, Color.WHITE); banner.position = Vector2(0, 40); banner.size = Vector2(1034, 50); banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ui.add_child(banner)
	for i in g.players.size():
		var l := _label(20, Color.WHITE); l.position = Vector2(836, 110 + i * 52); l.size = Vector2(190, 44)
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, .45); sb.border_color = Color(COLORS[i]); sb.border_width_left = 8; sb.set_corner_radius_all(12); sb.content_margin_left = 16; sb.content_margin_top = 8
		l.add_theme_stylebox_override("normal", sb); ui.add_child(l); chips.append(l)
	_refresh_chips()

func _label(size: int, col: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, .55)); l.add_theme_constant_override("outline_size", 6); return l

func _refresh_chips() -> void:
	for i in g.players.size():
		var p: Dictionary = g.players[i]
		chips[i].text = "%s · %s" % [p.name, "done" if p.done else "block %d" % p.pos]
		chips[i].modulate = Color(1, 1, 1, 1.0 if (i == g.turn and not g.over) else .72)

func _input_ev(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed): _tap = true

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec / speed).timeout

func _say(text: String, sec: float = 1.2) -> void:
	banner.text = text; banner.modulate.a = 1.0
	await _wait(sec)

# ------------------------------------------------------------------ pawns
func _slot(n: int, i: int) -> Vector2:
	if n <= 1: return Vector2.ZERO
	var o: Array = [[-.22, 0], [.22, 0]] if n == 2 else ([[-.28, 0], [0, .2], [.28, 0]] if n == 3 else [[-.3, -.1], [-.1, .2], [.1, -.1], [.3, .2], [0, -.28]])
	return Vector2(o[i][0], o[i][1])

func _layout(pos: int) -> void:
	var here: Array = []
	for i in g.players.size():
		if _shown_pos[i] == pos: here.append(i)
	for k in here.size(): board.place_pawn(here[k], pos, _slot(here.size(), k))
var _shown_pos: Array = []

func _hop_once(i: int, to: int) -> void:
	var a: Vector3 = board.pawns[i].position
	var xz := board.cell_xz(to) + _slot(1, 0)
	var b := Vector3(xz.x, Board3D.TOP, xz.y)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var p := a.lerp(b, t); p.y = Board3D.TOP + sin(t * PI) * .42
		board.pawns[i].position = p
		board.pawns[i].scale = Vector3.ONE * .64 * Vector3(1 + .08 * sin(t * PI), 1 - .1 * sin(t * PI), 1 + .08 * sin(t * PI)).x, 0.0, 1.0, .23 / speed)
	await tw.finished
	_shown_pos[i] = to; _layout(to)

func _hop(i: int, from: int, to: int) -> void:
	if from < 0:  # sent back to Start
		_shown_pos[i] = 0; _layout(0); await _wait(.5); return
	var d := 1 if to > from else -1
	var cur := from
	_shown_pos[i] = -1
	while cur != to:
		cur += d
		await _hop_once(i, cur)

# ------------------------------------------------------------------ flow
func _loop() -> void:
	_shown_pos = g.players.map(func(p): return p.pos)
	for i in g.players.size(): _layout(g.players[i].pos)
	await _wait(.8)
	while not g.over:
		while g.players[g.turn].done: g.turn = (g.turn + 1) % g.players.size()
		var pi: int = g.turn; var p: Dictionary = g.players[pi]
		_refresh_chips(); dice.hide_dice()
		var human: bool = p.me and not auto_human
		if human:
			tip.text = "Your turn — tap anywhere to roll"; _tap = false
			while not _tap: await get_tree().process_frame
			tip.text = ""
		else:
			tip.text = "%s's turn" % p.name; await _wait(.9); tip.text = ""
		var ev: Array = Rules.next_turn(g, agent)
		await _play(pi, ev)
		_refresh_chips()
	var order := Rules.final_order(g)
	var me: Dictionary = g.players[0]
	var rw := Rules.reward_for(g, me)
	tip.text = ""; banner.text = ("You win!" if order[0].me else "%s wins!" % order[0].name) + "  You finished " + ["1st", "2nd", "3rd", "4th", "5th"][rw.place - 1]
	finished.emit({order = order.map(func(q): return q.name), reward = rw, turns = g.round})

func _play(pi: int, ev: Array) -> void:
	var name: String = g.players[pi].name
	for e in ev:
		match e.t:
			"roll":
				if e.vals.size() > 0:
					await dice.roll(e.vals, g.rng)
					await _say("%s rolled %d" % [name, e.v], .9)
			"hop": await _hop(pi, e.from, e.to)
			"land":
				if KIND_TEXT.has(e.kind): await _say(KIND_TEXT[e.kind], 1.1)
			"swing": await _say("%s: Afcard swing — %d correct" % [name, e.n], 1.1)
			"stay": await _say("%s stays put" % name, .9)
			"bump_blocked": await _say("Bump blocked — %s stays put" % name, 1.2)
			"drop_out": await _say("%s reached the end · place %d" % [name, e.place], 1.6)
			"win": await _say("%s reached the end!" % name, 1.4)
	banner.text = ""
