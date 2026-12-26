class_name BotAgent
## Default decisions for bots and for automated tests (mirrors the prototype's auto-play logic).
var accuracy := 0.5     # chance each Afcard is answered right
var per_card := 6.0     # average seconds per card (pace)
func answer(p, secs, g) -> int:
	var n := 0
	var t := 0.0
	while true:
		t += per_card * g.rng.randf_range(.7, 1.3)
		if t > secs: break
		if g.rng.randf() < accuracy: n += 1
	return n
func refresh_choice(p, g) -> int:
	return 1 if g.opts.swing and g.rng.randf() < .5 else 0
func keep_roll(p, to, g) -> bool:
	return Rules.preview_effect(g, to) >= 0
func swing_pick(p, maxk, g) -> int:
	var best := 0; var bs := -9.0
	for i in range(maxk + 1):
		var s := float(Rules.preview_effect(g, p.pos + i)) + i * .1 if i > 0 else 0.0
		if s > bs: bs = s; best = i
	return best
