class_name Board3D
extends Node3D
## The 3D game scene, built from code (mirrors the prototype's three.js scene):
## ground, horizon band, gold-framed board with the printed board image, pawns, camera and lights.
const TOP := 0.3
const BW := 10.0
const VIEWS := {
	"over": {pitch = .42, dist = 10.8, tx = 0.0, tz = .1},
	"top": {pitch = 1.5, dist = 15.6, tx = 0.0, tz = 0.0},
	"low": {pitch = .2, dist = 8.6, tx = 0.0, tz = .2},
}
const PAWN_PROFILE := [[0, 0], [.33, 0], [.345, .012], [.345, .075], [.33, .1], [.3, .115], [.285, .125], [.26, .2], [.22, .34], [.18, .46], [.15, .56], [.14, .575], [0, .575]]

var game := "afpact"
var cells: Array = []
var cam: Camera3D
var sun: DirectionalLight3D
var pawns: Array = []
var _tw := 2048.0
var _th := 2023.0

static func load_tex(path: String) -> Texture2D:
	return load(path) as Texture2D

func cell_xz(i: int) -> Vector2:
	var c: Dictionary = cells[i]
	return Vector2((float(c.x) / _tw - .5) * BW, (float(c.y) / _th - .5) * BW * _th / _tw)

func build(game_: String, theme: String = "tunis") -> void:
	game = game_
	var bt := load_tex("res://assets/img/board_%s.webp" % game)
	_tw = bt.get_width(); _th = bt.get_height()
	cells = GameData.board(game)
	_env(); _ground(); _sky(theme); _board(bt); _camera(); set_view("over")

func _env() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("6fb8e8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("e8f4ff"); e.ambient_light_energy = .34
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	sun = DirectionalLight3D.new(); sun.light_color = Color("fff6ea"); sun.light_energy = .42
	add_child(sun); sun.look_at_from_position(Vector3(-7, 13, 8), Vector3.ZERO)
	sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 40; sun.shadow_bias = .03

func _ground() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8); img.fill(Color("dcab90"))
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 400:
		var c := Color(rng.randf_range(.58, .82), rng.randf_range(.39, .59), rng.randf_range(.31, .47)); c.a = .1
		var r := Rect2i(rng.randi_range(0, 250), rng.randi_range(0, 250), rng.randi_range(4, 18), rng.randi_range(4, 12))
		for x in r.size.x:
			for y in r.size.y:
				var px := r.position + Vector2i(x, y)
				if px.x < 256 and px.y < 256: img.set_pixelv(px, img.get_pixelv(px).lerp(c, .35))
	for k in 256:  # paving joints
		for v in [0, 1, 127, 128, 255]:
			img.set_pixel(k, v, Color("a46c58")); img.set_pixel(v, k, Color("a46c58"))
	var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(img); m.uv1_scale = Vector3(70, 70, 1)
	m.texture_repeat = true; m.albedo_color = Color(.86, .83, .82); m.roughness = .95; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mesh := CylinderMesh.new(); mesh.top_radius = 95; mesh.bottom_radius = 95; mesh.height = .02; mesh.radial_segments = 64; mesh.rings = 1
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = m; mi.position.y = -.01; add_child(mi)

func _sky(theme: String) -> void:
	## the city photo's board-free top band, mirrored to fill the horizon, fading in from the top
	var src := load_tex("res://assets/img/th_%s.webp" % theme).get_image(); src.decompress(); src.convert(Image.FORMAT_RGBA8)
	var sy := int(src.get_height() * .27)
	var band := src.get_region(Rect2i(0, 0, src.get_width(), sy))
	var W := 1672; var H := 248
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var bw := int(float(band.get_width()) * H / sy)
	var scaled := band.duplicate(); scaled.resize(bw, H, Image.INTERPOLATE_LANCZOS)
	var flip := scaled.duplicate(); flip.flip_x()
	var px := 0; var i := 0
	while px < W:
		var s := flip if i % 2 else scaled
		out.blit_rect(s, Rect2i(0, 0, mini(bw, W - px), H), Vector2i(px, 0)); px += bw; i += 1
	for y in H:
		var a := clampf(float(y) / (H * .1), 0.0, 1.0)
		for x in W:
			var c := out.get_pixel(x, y); c.a *= a; out.set_pixel(x, y, c)
	var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(out)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_FRONT; m.disable_fog = true; m.uv1_scale = Vector3(-2, 1, 1); m.uv1_offset = Vector3(2, 0, 0); m.texture_repeat = true
	var hh := 2.0 * PI * 80.0 / 2.0 * 248.0 / 1672.0
	var cyl := CylinderMesh.new(); cyl.top_radius = 80; cyl.bottom_radius = 80; cyl.height = hh; cyl.radial_segments = 72; cyl.rings = 1; cyl.cap_top = false; cyl.cap_bottom = false
	var mi := MeshInstance3D.new(); mi.mesh = cyl; mi.material_override = m; mi.position.y = hh / 2.0 - .3; mi.rotation.y = PI / 2; add_child(mi)

func _board(bt: Texture2D) -> void:
	var H := BW * _th / _tw
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("e2b252"); fm.metallic = .45; fm.roughness = .38
	var fr := BoxMesh.new(); fr.size = Vector3(BW + .8, TOP - .02, H + .8)
	var fi := MeshInstance3D.new(); fi.mesh = fr; fi.material_override = fm; fi.position.y = (TOP - .02) / 2.0 - .01; add_child(fi)
	var tm := StandardMaterial3D.new(); tm.albedo_texture = bt; tm.roughness = .7; tm.emission_enabled = true; tm.emission_texture = bt; tm.emission = Color.WHITE; tm.emission_energy_multiplier = .03
	tm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var pl := PlaneMesh.new(); pl.size = Vector2(BW, H)
	var pi := MeshInstance3D.new(); pi.mesh = pl; pi.material_override = tm; pi.position.y = TOP + .006; add_child(pi)

func _camera() -> void:
	cam = Camera3D.new(); cam.fov = 40; cam.near = .1; cam.far = 400; cam.keep_aspect = Camera3D.KEEP_HEIGHT; add_child(cam); cam.current = true

func set_view(name: String) -> void:
	var v: Dictionary = VIEWS[name]
	var cp := cos(v.pitch); var sp := sin(v.pitch)
	# lens shift: low camera angles slide the table down so the skyline shows above it (as in the prototype)
	var shift: float = .2 * pow(clampf(1.0 - float(v.pitch) / 1.1, 0.0, 1.0), 1.2) + .035
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.size = 2.0 * cam.near * tan(deg_to_rad(cam.fov) / 2.0)
	cam.frustum_offset = Vector2(0, shift * cam.size)
	cam.look_at_from_position(Vector3(v.tx, TOP + sp * v.dist, v.tz + cp * v.dist), Vector3(v.tx, TOP, v.tz))

func add_pawn(color: Color) -> Node3D:
	var g := Node3D.new()
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.roughness = .38
	m.clearcoat_enabled = true; m.clearcoat = .85; m.clearcoat_roughness = .22
	m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = .12
	var pts: Array = []
	for p in PAWN_PROFILE: pts.append(Vector2(p[0], p[1]))
	var body := MeshInstance3D.new(); body.mesh = Lathe.mesh(pts); body.material_override = m; g.add_child(body)
	var hs := SphereMesh.new(); hs.radius = .225; hs.height = .45; hs.radial_segments = 40; hs.rings = 28
	var head := MeshInstance3D.new(); head.mesh = hs; head.material_override = m; head.position.y = .76; g.add_child(head)
	g.scale = Vector3.ONE * .64
	add_child(g); pawns.append(g); return g

func place_pawn(i: int, pos: int, slot: Vector2 = Vector2.ZERO) -> void:
	var xz := cell_xz(pos) + slot
	pawns[i].position = Vector3(xz.x, TOP, xz.y)
