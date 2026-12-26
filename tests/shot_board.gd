extends SceneTree
## godot --path . -s tests/shot_board.gd -- afpact out.png   (needs a display; use xvfb-run)
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var game: String = args[0] if args.size() > 0 else "afpact"
	var out: String = args[1] if args.size() > 1 else "/tmp/board.png"
	root.size = Vector2i(1034, 476)
	var b := Board3D.new(); root.add_child(b); b.build(game)
	var cols := {green = "2a9a12", yellow = "f5b800", red = "e8281c", blue = "1a62d6"}
	var spots := [0, 0, 3, 3] if game == "afpact" else [0, 0, 2, 2]
	var offs := [Vector2(-.3, -.1), Vector2(-.1, .2), Vector2(.1, -.1), Vector2(.3, .2)]
	var i := 0
	for k in cols: 
		b.add_pawn(Color(cols[k])); b.place_pawn(i, [0, 0, 5, 12][i] if game == "afpact" else [0, 0, 6, 15][i], offs[i] if i < 2 else Vector2.ZERO); i += 1
	await create_timer(1.0).timeout
	await process_frame; await process_frame
	root.get_texture().get_image().save_png(out)
	print("saved ", out); quit()
