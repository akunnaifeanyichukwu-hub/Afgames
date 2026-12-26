class_name Rules
## Pure game rules for AfPACT and Aftrail (ported from the HTML prototype). No visuals:
## every call returns a list of events the UI can animate, so rules can be tested headless.
##
## game:    {game, rule, opts{dbl,die,swing,timer}, players[], turn, round, over, fin[], rng}
## player:  {name, me, bot, pos, done, place, correct}
## agent:   object with  answer(player, secs, g)->int  (# correct Afcards),
##                       refresh_choice(player, g)->int (0 = throw again, 1 = swing),
##                       keep_roll(player, to, g)->bool (move after the 2nd throw?),
##                       swing_pick(player, n, g)->int (steps to use)

static func kind_of(cell: Dictionary) -> String:
	if cell.has("t"):  # AfPACT cell
		if cell.t == "boot": return "boot1" if int(cell.v) == 1 else "boot2"
		return cell.t
	return cell.k  # Aftrail: S T A R F

static func new_game(game: String, rule: String, players: Array, opts: Dictionary, seed_: int = 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed_ != 0: rng.seed = seed_
	else: rng.randomize()
	var ps: Array = []
	for p in players:
		ps.append({name = p.get("name", "P"), me = p.get("me", false), bot = p.get("bot", true), pos = 0, done = false, place = 0, correct = 0})
	return {game = game, rule = rule, opts = {dbl = opts.get("dbl", true), die = opts.get("die", "1-3"), swing = opts.get("swing", true), timer = opts.get("timer", 30)},
		players = ps, turn = 0, round = 1, over = false, fin = [], rng = rng, last = GameData.last_index(game), board = GameData.board(game)}

static func roll_die(g: Dictionary) -> int:
	return g.rng.randi_range(1, 3 if g.opts.die == "1-3" else 6)

## one roll: 1 or 2 dice (Aftrail rule C has no dice)
static func roll(g: Dictionary, ev: Array) -> int:
	var nd := 0 if (g.game == "aftrail" and g.rule == "C") else (2 if g.opts.dbl else 1)
	var vals: Array = []
	for i in nd: vals.append(roll_die(g))
	var v := 0
	for x in vals: v += x
	ev.append({t = "roll", vals = vals, v = v})
	return v

## move a pawn (clamped to the board), emitting one hop event per block
static func hop_to(g: Dictionary, p: Dictionary, to: int, ev: Array) -> void:
	to = clampi(to, 0, g.last)
	if to != p.pos: ev.append({t = "hop", from = p.pos, to = to})
	p.pos = to

static func finish(g: Dictionary, p: Dictionary, ev: Array) -> void:
	## Single-player ending rule: the game ends when the human finishes, or when a finisher leaves
	## at most one other player still racing. A bot finishing first in a 3+ player game just
	## drops out of the rotation while the human is still playing.
	p.pos = g.last; p.done = true; g.fin.append(p); p.place = g.fin.size()
	var human_racing := false
	var others := 0
	for q in g.players:
		if q != p and not q.done: others += 1
		if (q.me) and not q.done: human_racing = true
	if p.bot and human_racing and others >= 2:
		ev.append({t = "drop_out", who = g.players.find(p), place = p.place})
	else:
		g.over = true
		ev.append({t = "win", who = g.players.find(p), place = p.place})

# ---------------------------------------------------------------- AfPACT
static func land_afpact(g: Dictionary, p: Dictionary, agent, ev: Array, allow_refresh: bool = true) -> void:
	while true:
		if p.pos >= g.last: return finish(g, p, ev)
		var c: Dictionary = g.board[p.pos]
		var k := kind_of(c)
		ev.append({t = "land", kind = k, pos = p.pos})
		match k:
			"boot1", "boot2", "fwd3":
				hop_to(g, p, p.pos + (1 if k == "boot1" else (2 if k == "boot2" else 3)), ev)
				if p.pos >= g.last: return finish(g, p, ev)
				if kind_of(g.board[p.pos]) == "refresh": continue   # chains into Refresh
				return
			"haz", "tri":
				if int(c.v) >= 99:
					p.pos = 0; ev.append({t = "hop", from = -1, to = 0})
				else:
					hop_to(g, p, maxi(0, p.pos - int(c.v)), ev)
				return
			"refresh":
				_refresh(g, p, agent, ev); return
			_:
				return

static func preview_effect(g: Dictionary, to: int) -> int:
	if to >= g.last: return 99
	var c: Dictionary = g.board[to]; var k := kind_of(c)
	match k:
		"boot1": return 1
		"boot2": return 2
		"fwd3": return 3
		"haz", "tri": return -40 if int(c.v) >= 99 else -int(c.v)
		_: return 0

static func _refresh(g: Dictionary, p: Dictionary, agent, ev: Array) -> void:
	var choice: int = agent.refresh_choice(p, g)
	if choice == 1 and not g.opts.swing: choice = 0
	if choice == 0:
		var v := roll(g, ev); var to: int = p.pos + v
		if not agent.keep_roll(p, to, g): ev.append({t = "stay"}); return
		hop_to(g, p, to, ev); land_afpact(g, p, agent, ev, false)
	else:
		var n: int = agent.answer(p, g.opts.timer, g); p.correct += n
		ev.append({t = "swing", n = n})
		if n == 0: return
		var maxk := mini(n, g.last - p.pos)
		var k: int = clampi(agent.swing_pick(p, maxk, g), 0, maxk)
		if k == 0: ev.append({t = "stay"}); return
		hop_to(g, p, p.pos + k, ev); land_afpact(g, p, agent, ev, false)

static func turn_afpact(g: Dictionary, p: Dictionary, agent, ev: Array) -> void:
	var v := roll(g, ev)
	hop_to(g, p, p.pos + v, ev)
	land_afpact(g, p, agent, ev)

# ---------------------------------------------------------------- Aftrail
static func turn_aftrail(g: Dictionary, p: Dictionary, agent, ev: Array) -> void:
	var last: int = g.last
	if g.rule == "C":
		roll(g, ev)
		var n: int = agent.answer(p, g.opts.timer, g); p.correct += n
		if n == 0: return
		hop_to(g, p, p.pos + n, ev)
		if p.pos >= last: return finish(g, p, ev)
		if kind_of(g.board[p.pos]) == "A":
			hop_to(g, p, p.pos + 1, ev)
			if p.pos >= last: return finish(g, p, ev)
		return
	var v := roll(g, ev)
	hop_to(g, p, p.pos + v, ev)
	if p.pos >= last: return finish(g, p, ev)
	var k := kind_of(g.board[p.pos])
	ev.append({t = "land", kind = k, pos = p.pos})
	if g.rule == "A":
		var n: int = agent.answer(p, 60, g); p.correct += n
		if n > 0:
			hop_to(g, p, p.pos + n, ev)
			if p.pos >= last: return finish(g, p, ev)
		return
	# Option B — Palm Tree Breeze: only Aftrail (A) blocks trigger a bump
	if k == "A":
		var n: int = agent.answer(p, g.opts.timer, g); p.correct += n
		if n == 0: return
		var to := mini(p.pos + n, last)
		if kind_of(g.board[to]) == "A" and to != last:
			ev.append({t = "bump_blocked", n = n}); return
		hop_to(g, p, to, ev)
		if p.pos >= last: return finish(g, p, ev)

# ---------------------------------------------------------------- game loop
## Plays the next player's turn; returns the events. Skips finished players.
static func next_turn(g: Dictionary, agent) -> Array:
	var ev: Array = []
	while g.players[g.turn].done:
		_advance(g)
	var p: Dictionary = g.players[g.turn]
	if g.game == "afpact": turn_afpact(g, p, agent, ev)
	else: turn_aftrail(g, p, agent, ev)
	if not g.over: _advance(g)
	return ev

static func _advance(g: Dictionary) -> void:
	g.turn = (g.turn + 1) % g.players.size()
	if g.turn == 0: g.round += 1

## the order shown on the Game over table
static func final_order(g: Dictionary) -> Array:
	var rest: Array = []
	for q in g.players:
		if not g.fin.has(q): rest.append(q)
	rest.sort_custom(func(a, b): return a.pos > b.pos)
	return g.fin + rest

const PLACE_COINS := [50, 30, 20, 10, 5]
static func reward_for(g: Dictionary, me: Dictionary) -> Dictionary:
	var order := final_order(g)
	var place: int = maxi(1, order.find(me) + 1)
	var pc: int = PLACE_COINS[place - 1] if place <= PLACE_COINS.size() else 5
	return {place = place, place_coins = pc, afcard_coins = me.correct * 10, total = pc + me.correct * 10}
