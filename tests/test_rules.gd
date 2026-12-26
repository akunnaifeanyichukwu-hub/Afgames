extends SceneTree
## Headless rules test:  godot --headless --path . -s tests/test_rules.gd
func _init() -> void:
	var fails := 0
	var agent := BotAgent.new()
	for game in ["afpact", "aftrail"]:
		for rule in (["B"] if game == "afpact" else ["A", "B", "C"]):
			for np in [2, 3, 4]:
				var turns_total := 0; var games := 300; var stuck := 0
				for gi in games:
					var ps := [{name = "You", me = true, bot = false}]
					for i in np - 1: ps.append({name = "Bot%d" % i, bot = true})
					var g := Rules.new_game(game, rule, ps, {dbl = true, die = "1-3", swing = true, timer = 30}, 1000 + gi)
					var turns := 0
					while not g.over and turns < 3000:
						Rules.next_turn(g, agent); turns += 1
						for q in g.players:
							if q.pos < 0 or q.pos > g.last: fails += 1; print("FAIL pos ", q.pos)
					if not g.over: stuck += 1
					else:
						var r := Rules.reward_for(g, g.players[0])
						if r.place < 1 or r.place > np: fails += 1; print("FAIL place ", r)
					turns_total += turns
				print("%s %s %dp: avg turns %.1f stuck=%d" % [game, rule, np, float(turns_total) / games, stuck])
				if stuck > 0: fails += 1
	# deterministic rule checks
	var g := Rules.new_game("aftrail", "B", [{name = "You", me = true, bot = false}, {name = "Bot", bot = true}], {}, 7)
	g.players[0].pos = g.last - 2
	var ev: Array = []
	Rules.hop_to(g, g.players[0], g.players[0].pos + 6, ev)
	if g.players[0].pos != g.last: fails += 1; print("FAIL clamp")
	Rules.finish(g, g.players[0], ev)
	if not g.over: fails += 1; print("FAIL 2p ends")
	var g3 := Rules.new_game("afpact", "B", [{name = "You", me = true, bot = false}, {name = "A", bot = true}, {name = "B", bot = true}], {}, 7)
	Rules.finish(g3, g3.players[1], [])
	if g3.over: fails += 1; print("FAIL 3p bot win should continue")
	Rules.finish(g3, g3.players[2], [])
	if not g3.over: fails += 1; print("FAIL last finisher ends")
	print("RULES TEST ", "PASSED" if fails == 0 else "FAILED (%d)" % fails)
	quit(1 if fails else 0)
