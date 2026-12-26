extends SceneTree
## godot --path . -s tests/play_bots.gd -- afpact /tmp/mid.png /tmp/end.png   (xvfb) — plays a full on-screen game, human auto-plays
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var game: String = a[0] if a.size() > 0 else "afpact"
	root.size = Vector2i(1034, 476)
	await process_frame
	var gs := GameScene.new(); gs.auto_human = true; gs.speed = 12.0; root.add_child(gs)
	gs.start(game, "B", ["You", "Kelvin", "Samuel", "Zuri"], {seed = 11})
	var st := {done = false, res = {}}
	gs.finished.connect(func(s): st.done = true; st.res = s)
	var t := 0.0; var shot := false
	while not st.done and t < 120.0:
		await create_timer(.25).timeout; t += .25
		if not shot and gs.g.round >= 3 and a.size() > 1: shot = true; await process_frame; root.get_texture().get_image().save_png(a[1])
	await create_timer(.5).timeout
	if a.size() > 2: root.get_texture().get_image().save_png(a[2])
	print("DONE=", st.done, " ", st.res, " round=", gs.g.round)
	quit(0 if st.done else 1)
