class_name BoardView
extends Node3D
## The 3D table: board, pieces, camera, picking (tap or drag), and every
## move/capture/check animation. Owns no rules; it reads the ChessBoard it
## is given and reports what the player tried with `move_input`.

signal move_input(from: int, to: int)
signal camera_moved

const PIECE_FILES := ["", "pawn", "knight", "bishop", "rook", "queen", "king"]
const PIECE_HEIGHT := [0.0, 0.8, 1.05, 1.15, 0.92, 1.4, 1.55]
const LIFT := 0.55
const FRAME_W := 9.7

var board: ChessBoard
var orientation := ChessBoard.WHITE
var interactive := 0   # bit 1 = white may move, bit 2 = black may move
var show_legal := true
var anim_speed := 1.0
var board_rect := Rect2()   # screen area the board should fill (pixels)

var _meshes := {}
var _mats := []          # [white, black]
var _pieces := {}        # square -> Node3D
var _captured := [[], []]  # nodes captured BY white / by black
var _board_mat: ShaderMaterial
var _frame_mat: StandardMaterial3D
var _inlay_mat: StandardMaterial3D
var _table_mat: StandardMaterial3D
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _coords: Array[Label3D] = []
var _markers: Array[MeshInstance3D] = []
var _marker_mat_dot: ShaderMaterial
var _marker_mat_ring: ShaderMaterial
var _arrows: Array[MeshInstance3D] = []
var _ring_mesh: QuadMesh
var _ring_shader: Shader

var cam: Camera3D
var _pivot: Node3D
var _yaw := 0.0
var _pitch := 52.0
var _zoom := 1.0
var _t_yaw := 0.0
var _t_pitch := 52.0
var _t_zoom := 1.0
var _fit_dist := 14.0
var _shake := 0.0
var _offset := Vector2.ZERO

var _selected := -1
var _targets: Dictionary = {}   # to-square -> true
var _press_pos := Vector2.ZERO
var _press_sq := -1
var _pressing := false
var _dragging := false
var _orbiting := false
var _was_selected := false
var _hover_piece := -1
var _touches := {}
var _pinch_start := 0.0
var _pinch_zoom := 1.0
var _check_sq := -1
var _time := 0.0
var _busy_anims := 0
var last_input_was_drop := false
var fit_spin := false:
	set(v):
		if v != fit_spin:
			fit_spin = v
			_fit()


func _ready() -> void:
	for t in range(1, 7):
		var scene: PackedScene = load("res://assets/models/%s.glb" % PIECE_FILES[t])
		var inst := scene.instantiate()
		var mi := _find_mesh(inst)
		_meshes[t] = mi.mesh
		inst.free()
	_ring_shader = load("res://shaders/ring.gdshader")
	_ring_mesh = QuadMesh.new()
	_ring_mesh.size = Vector2(1.6, 1.6)
	_ring_mesh.orientation = PlaneMesh.FACE_Y
	_build_world()
	_build_board()
	_build_markers()
	apply_theme(Profile.data["theme"], Profile.data["pieces"])


func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var r := _find_mesh(c)
		if r:
			return r
	return null


# --- world ---------------------------------------------------------------------

func _build_world() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sun_angle_max = 0.0
	_sky_mat.use_debanding = true
	sky.sky_material = _sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.62, 0.58, 0.55)
	_env.ambient_light_energy = 0.55
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.0
	_env.tonemap_white = 1.4
	_env.glow_enabled = true
	_env.glow_intensity = 0.35
	_env.glow_bloom = 0.02
	_env.glow_hdr_threshold = 1.1
	_env.fog_enabled = true
	_env.fog_density = 0.012
	_env.fog_sky_affect = 0.0
	we.environment = _env
	add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-58, 28, 0)
	_sun.light_energy = 1.2
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.6
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 30.0
	add_child(_sun)
	_fill = DirectionalLight3D.new()
	_fill.rotation_degrees = Vector3(-25, 200, 0)
	_fill.light_energy = 0.45
	_fill.light_color = Color("#9fc4ff")
	add_child(_fill)

	_pivot = Node3D.new()
	add_child(_pivot)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.5
	cam.far = 200.0
	_pivot.add_child(cam)

	# Table under the board.
	_table_mat = StandardMaterial3D.new()
	_table_mat.albedo_texture = load("res://assets/env/table.png")
	_table_mat.uv1_scale = Vector3(6, 6, 6)
	_table_mat.roughness = 0.55
	var table := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(60, 1, 60)
	table.mesh = tm
	table.material_override = _table_mat
	table.position = Vector3(0, -0.5 - 0.36, 0)
	add_child(table)


func _build_board() -> void:
	_board_mat = ShaderMaterial.new()
	_board_mat.shader = load("res://shaders/board.gdshader")
	var top := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	top.mesh = pm
	top.material_override = _board_mat
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(top)

	_frame_mat = StandardMaterial3D.new()
	_frame_mat.uv1_triplanar = true
	_frame_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	_frame_mat.roughness = 0.35
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(FRAME_W, 0.36, FRAME_W)
	frame.mesh = fm
	frame.material_override = _frame_mat
	frame.position = Vector3(0, -0.18 - 0.004, 0)
	add_child(frame)
	# Chamfer lip around the frame for a finished edge.
	var lip := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(FRAME_W + 0.16, 0.1, FRAME_W + 0.16)
	lip.mesh = lm
	lip.material_override = _frame_mat
	lip.position = Vector3(0, -0.31, 0)
	add_child(lip)
	# Thin inlay strip around the playing surface.
	_inlay_mat = StandardMaterial3D.new()
	_inlay_mat.metallic = 0.7
	_inlay_mat.roughness = 0.3
	var inlay := MeshInstance3D.new()
	var im := BoxMesh.new()
	im.size = Vector3(8.16, 0.01, 8.16)
	inlay.mesh = im
	inlay.material_override = _inlay_mat
	inlay.position = Vector3(0, -0.006, 0)
	add_child(inlay)

	for i in 8:
		for side in 2:
			var file_l := Label3D.new()
			file_l.text = "abcdefgh"[i]
			_style_coord(file_l)
			var z := 4.42 if side == 0 else -4.42
			file_l.position = Vector3(i - 3.5, 0.002, z)
			add_child(file_l)
			_coords.append(file_l)
			var rank_l := Label3D.new()
			rank_l.text = str(i + 1)
			_style_coord(rank_l)
			var x := -4.42 if side == 0 else 4.42
			rank_l.position = Vector3(x, 0.002, 3.5 - i)
			add_child(rank_l)
			_coords.append(rank_l)


func _style_coord(l: Label3D) -> void:
	l.font = load("res://assets/fonts/Nunito.ttf")
	l.font_size = 64
	l.pixel_size = 0.0045
	l.outline_size = 0
	l.rotation_degrees = Vector3(-90, 0, 0)
	l.modulate = Color(1, 1, 1, 0.55)
	l.shaded = false
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _build_markers() -> void:
	var shader: Shader = load("res://shaders/marker.gdshader")
	_marker_mat_dot = ShaderMaterial.new()
	_marker_mat_dot.shader = shader
	_marker_mat_ring = ShaderMaterial.new()
	_marker_mat_ring.shader = shader
	_marker_mat_ring.set_shader_parameter("ring", 1.0)
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	qm.orientation = PlaneMesh.FACE_Y
	for i in 32:
		var m := MeshInstance3D.new()
		m.mesh = qm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_markers.append(m)


func apply_theme(theme_id: String, pieces_id: String) -> void:
	var t := Themes.board(theme_id)
	var dir := "res://assets/themes/%s/" % theme_id
	_board_mat.set_shader_parameter("light_tex", load(dir + "light.png"))
	_board_mat.set_shader_parameter("dark_tex", load(dir + "dark.png"))
	var emit_path := dir + "emit.png"
	_board_mat.set_shader_parameter("emit_tex", load(emit_path) if ResourceLoader.exists(emit_path) else null)
	_board_mat.set_shader_parameter("emit_strength", t["emit"])
	_board_mat.set_shader_parameter("edge_color", t["edge"])
	_board_mat.set_shader_parameter("edge_strength", t["edge_strength"])
	_board_mat.set_shader_parameter("rough", t["rough"])
	_frame_mat.albedo_texture = load(dir + "frame.png")
	_inlay_mat.albedo_color = t["inlay"]
	_table_mat.albedo_color = t["table"]
	_sky_mat.sky_top_color = t["sky_top"]
	_sky_mat.sky_horizon_color = t["sky_horizon"]
	_sky_mat.ground_horizon_color = t["sky_horizon"]
	_sky_mat.ground_bottom_color = t["sky_top"]
	_env.fog_light_color = t["sky_horizon"]
	_sun.light_color = t["light"]
	var light_text := Color(1, 1, 1, 0.6)
	for l in _coords:
		l.modulate = light_text
	var p := Themes.pieces(pieces_id)
	_mats = [_piece_mat(p["white"], p["w_rough"], p["metal"], p["w_emit"]), _piece_mat(p["black"], p["b_rough"], p["metal"], p["b_emit"])]
	for s in _pieces:
		_apply_piece_mat(_pieces[s])
	for side in 2:
		for n in _captured[side]:
			_apply_piece_mat(n)


func _piece_mat(c: Color, rough: float, metal: float, emit: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.6
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	if emit != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emit
	return m


func _apply_piece_mat(n: Node3D) -> void:
	var mi: MeshInstance3D = n.get_child(0)
	mi.material_override = _mats[int(n.get_meta("color"))]


func set_quality(level: String) -> void:
	_sun.shadow_enabled = level != "low"
	_env.glow_enabled = level != "low"


# --- pieces ---------------------------------------------------------------------

static func sq_pos(s: int) -> Vector3:
	return Vector3(s % 8 - 3.5, 0.0, 3.5 - s / 8)


func _make_piece(p: int) -> Node3D:
	var typ := p & 7
	var color := p >> 3
	var root := Node3D.new()
	root.set_meta("type", typ)
	root.set_meta("color", color)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[typ]
	root.add_child(mi)
	if typ == ChessBoard.KNIGHT:
		mi.rotation.y = deg_to_rad(-120.0 if color == ChessBoard.WHITE else 60.0)
	var blob := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.95, 0.95)
	qm.orientation = PlaneMesh.FACE_Y
	blob.mesh = qm
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/blob.gdshader")
	blob.material_override = bm
	blob.position.y = 0.003
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(blob)
	add_child(root)
	_apply_piece_mat(root)
	return root


func _blob(n: Node3D) -> MeshInstance3D:
	return n.get_child(1)


## Rebuilds every piece from the board instantly (new game, undo, review).
var show_trays := true


func sync(b: ChessBoard, intro: bool = false) -> void:
	board = b
	for s in _pieces:
		_pieces[s].queue_free()
	_pieces.clear()
	for side in 2:
		for n in _captured[side]:
			n.queue_free()
		_captured[side].clear()
	var i := 0
	for s in 64:
		var p := b.sq[s]
		if p == 0:
			continue
		var n := _make_piece(p)
		n.position = sq_pos(s)
		_pieces[s] = n
		if intro:
			_drop_in(n, i)
			i += 1
	if show_trays:
		_rebuild_captures(b)
	deselect()


func _rebuild_captures(b: ChessBoard) -> void:
	# Captured material = starting set minus what is on the board.
	var start := {1: 8, 2: 2, 3: 2, 4: 2, 5: 1}
	for color in 2:
		var have := {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
		for s in 64:
			var p := b.sq[s]
			if p and (p >> 3) == color and (p & 7) != ChessBoard.KING:
				have[p & 7] += 1
		var extra_promoted := 0
		for t in [5, 4, 3, 2]:
			if have[t] > start[t]:
				extra_promoted += have[t] - start[t]
		for t in [5, 4, 3, 2, 1]:
			var missing: int = start[t] - have[t]
			if t == 1:
				missing -= extra_promoted
			for k in maxi(0, missing):
				var n := _make_piece(t | (color << 3))
				var capturer := color ^ 1
				_captured[capturer].append(n)
				n.position = _tray_pos(capturer, _captured[capturer].size() - 1)
				n.scale = Vector3.ONE * 0.55
				_blob(n).visible = false


func _tray_pos(capturer: int, idx: int) -> Vector3:
	var col := idx / 8
	var row := idx % 8
	var x := 5.35 + col * 0.55
	var z := 3.5 - row * 0.62
	if capturer == ChessBoard.BLACK:
		return Vector3(-x, -0.36, -z)
	return Vector3(x, -0.36, z)


func _drop_in(n: Node3D, i: int) -> void:
	var final := n.position
	n.position = final + Vector3(0, 4.0, 0)
	n.scale = Vector3(0.9, 1.1, 0.9)
	var tw := create_tween()
	tw.tween_interval(0.25 + i * 0.022)
	tw.tween_property(n, "position", final, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if i % 4 == 0:
			Sfx.play("move", -10.0, 0.12)
		_land_fx(final, 0.5))
	tw.tween_property(n, "scale", Vector3(1.08, 0.9, 1.08), 0.06)
	tw.tween_property(n, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Animates a move that is about to be (or was just) played on `board`.
## Call BEFORE board.make(m) so the view can read the moving piece.
## `sound` plays when the piece lands. Returns the animation length.
func animate_move(m: int, sound: String, dropped: bool = false) -> float:
	var from := ChessBoard.m_from(m)
	var to := ChessBoard.m_to(m)
	var flags := ChessBoard.m_flags(m)
	var node: Node3D = _pieces.get(from)
	_pieces.erase(from)
	deselect()
	_hover_piece = -1
	if node == null:
		return 0.0
	var cap_sq := -1
	if flags & ChessBoard.F_EP:
		cap_sq = to - 8 if board.side == ChessBoard.WHITE else to + 8
	elif flags & ChessBoard.F_CAPTURE:
		cap_sq = to
	var victim: Node3D = _pieces.get(cap_sq) if cap_sq >= 0 else null
	if victim:
		_pieces.erase(cap_sq)
	_pieces[to] = node
	var a := node.position
	var b := sq_pos(to)
	var dist := Vector2(a.x - b.x, a.z - b.z).length()
	var speed := 1.0 / maxf(0.25, anim_speed)
	var dur := (0.10 if dropped else clampf(0.2 + dist * 0.035, 0.22, 0.46)) * speed
	var typ: int = node.get_meta("type")
	var hop := 0.0 if dropped else (0.85 if typ == ChessBoard.KNIGHT else 0.12 + dist * 0.025)
	_busy_anims += 1
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var e := 1.0 - pow(1.0 - t, 3.0)
		var p := a.lerp(b, e)
		p.y = lerpf(a.y, 0.0, e) + sin(t * PI) * hop
		node.position = p, 0.0, 1.0, dur)
	if victim:
		var color: int = victim.get_meta("color")
		get_tree().create_timer(dur * 0.82).timeout.connect(_capture_fx.bind(victim, color ^ 1) if show_trays else _vanish.bind(victim))
	tw.tween_callback(func():
		node.position = b
		Sfx.play(sound)
		_land_fx(b, 1.0 if victim == null else 1.6)
		if victim:
			_shake = 0.06)
	tw.tween_property(node, "scale", Vector3(1.07, 0.9, 1.07), 0.05 * speed)
	tw.tween_property(node, "scale", Vector3.ONE, 0.24 * speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _busy_anims -= 1)
	var total := dur + 0.3 * speed
	if flags & ChessBoard.F_CASTLE:
		var rf: int = {6: 7, 2: 0, 62: 63, 58: 56}[to]
		var rt: int = {6: 5, 2: 3, 62: 61, 58: 59}[to]
		var rook: Node3D = _pieces.get(rf)
		if rook:
			_pieces.erase(rf)
			_pieces[rt] = rook
			var ra := rook.position
			var rb := sq_pos(rt)
			var rtw := create_tween()
			rtw.tween_interval(dur * 0.55)
			rtw.tween_method(func(t: float):
				var e := 1.0 - pow(1.0 - t, 3.0)
				var p := ra.lerp(rb, e)
				p.y = sin(t * PI) * 0.7
				rook.position = p, 0.0, 1.0, 0.3 * speed)
			rtw.tween_callback(func():
				Sfx.play("move", -3.0)
				_land_fx(rb, 0.8))
			total = maxf(total, dur * 0.55 + 0.35 * speed)
	if ChessBoard.m_promo(m):
		var promo := ChessBoard.m_promo(m)
		var col: int = node.get_meta("color")
		var ptw := create_tween()
		ptw.tween_interval(dur + 0.05)
		ptw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		ptw.tween_callback(func():
			var q := _make_piece(promo | (col << 3))
			q.position = b
			q.scale = Vector3(0.01, 0.01, 0.01)
			if _pieces.get(to) == node:
				_pieces[to] = q
			node.queue_free()
			_sparkle(b + Vector3(0, 0.8, 0), Color("#ffe27a"))
			var qt := create_tween()
			qt.tween_property(q, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			qt.parallel().tween_property(q, "rotation:y", TAU, 0.5).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
		total = maxf(total, dur + 0.6)
	return total


func _capture_fx(victim: Node3D, capturer: int) -> void:
	_captured[capturer].append(victim)
	var dest := _tray_pos(capturer, _captured[capturer].size() - 1)
	var a := victim.position
	_blob(victim).visible = false
	_sparkle(a + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.6))
	var tw := create_tween()
	var spin := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * TAU
	tw.tween_method(func(t: float):
		var e := t * t * (3.0 - 2.0 * t)
		var p := a.lerp(dest, e)
		p.y += sin(t * PI) * 2.0
		victim.position = p
		victim.rotation = spin * (1.0 - absf(1.0 - 2.0 * t)) * 0.5
		victim.scale = Vector3.ONE * lerpf(1.0, 0.55, e), 0.0, 1.0, 0.55)
	tw.tween_callback(func():
		victim.rotation = Vector3.ZERO
		Sfx.play("move", -14.0, 0.15))


func _vanish(victim: Node3D) -> void:
	_sparkle(victim.position + Vector3(0, 0.5, 0), Color(1.0, 0.85, 0.6))
	var tw := create_tween()
	tw.tween_property(victim, "scale", Vector3(0.01, 0.01, 0.01), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(victim.queue_free)


func _land_fx(p: Vector3, size: float) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	var mat := ShaderMaterial.new()
	mat.shader = _ring_shader
	mat.set_shader_parameter("color", Color(1.0, 0.95, 0.85, 0.35))
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = p + Vector3(0, 0.01, 0)
	ring.scale = Vector3.ONE * size
	add_child(ring)
	var tw := ring.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(ring.queue_free)


func _sparkle(p: Vector3, c: Color) -> void:
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.emitting = false
	ps.amount = 26
	ps.lifetime = 0.7
	ps.explosiveness = 0.95
	ps.direction = Vector3.UP
	ps.spread = 180.0
	ps.initial_velocity_min = 1.5
	ps.initial_velocity_max = 3.2
	ps.gravity = Vector3(0, -6, 0)
	ps.scale_amount_min = 0.05
	ps.scale_amount_max = 0.1
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.0
	mesh.material = m
	ps.mesh = mesh
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	ps.scale_amount_curve = curve
	ps.position = p
	add_child(ps)
	ps.emitting = true
	get_tree().create_timer(1.2).timeout.connect(ps.queue_free)


## Draws every effect once, hidden under the table, so shaders compile
## during loading instead of stuttering at the first capture.
func warmup() -> void:
	var hidden := Vector3(0, -3.0, 0)
	_sparkle(hidden, Color.WHITE)
	_land_fx(hidden, 1.0)
	for mk in _markers.slice(0, 2):
		mk.visible = true
		mk.position = hidden
	_markers[1].material_override = _marker_mat_ring
	show_arrow(0, 9, Color(1, 1, 1, 0.5))
	for a in _arrows:
		a.position.y = -3.0
	celebrate_at(Vector3(0, -30, 0))
	await get_tree().create_timer(0.3).timeout
	clear_arrows()
	for mk in _markers:
		mk.visible = false


func celebrate_at(p: Vector3) -> void:
	var before := get_child_count()
	celebrate()
	for i in range(before, get_child_count()):
		var c := get_child(i)
		if c is CPUParticles3D:
			c.position = p


## Confetti burst over the board for a win.
func celebrate() -> void:
	var colors := [Color("#ffd166"), Color("#06d6a0"), Color("#ef476f"), Color("#118ab2"), Color("#ffffff")]
	for c in colors:
		var ps := CPUParticles3D.new()
		ps.one_shot = true
		ps.amount = 40
		ps.lifetime = 2.4
		ps.explosiveness = 0.85
		ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ps.emission_box_extents = Vector3(4, 0.2, 4)
		ps.direction = Vector3.UP
		ps.spread = 35.0
		ps.initial_velocity_min = 5.0
		ps.initial_velocity_max = 9.0
		ps.gravity = Vector3(0, -7, 0)
		ps.damping_min = 1.0
		ps.damping_max = 2.0
		ps.angular_velocity_min = -360
		ps.angular_velocity_max = 360
		ps.particle_flag_rotate_y = true
		var qm := QuadMesh.new()
		qm.size = Vector2(0.14, 0.08)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = c
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.material = m
		ps.mesh = qm
		ps.position = Vector3(0, 0.5, 0)
		add_child(ps)
		ps.emitting = true
		get_tree().create_timer(3.0).timeout.connect(ps.queue_free)


## The mated king falls over.
func topple_king(s: int) -> void:
	var k: Node3D = _pieces.get(s)
	if k == null:
		return
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var axis := Vector3.UP.cross(dir).normalized()
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(t: float):
		var ang := t * deg_to_rad(84.0)
		k.basis = Basis(axis, ang)
		k.position = sq_pos(s) + dir * sin(ang) * 0.32 + Vector3(0, sin(ang) * 0.3, 0), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Sfx.play("capture", -4.0)
		_land_fx(k.position, 1.4)
		_shake = 0.1)


# --- highlights -----------------------------------------------------------------

func set_last_move(a: int, b: int) -> void:
	_board_mat.set_shader_parameter("last_a", a)
	_board_mat.set_shader_parameter("last_b", b)


func set_check(s: int) -> void:
	_check_sq = s
	_board_mat.set_shader_parameter("check_sq", s)


func set_hint(a: int, b: int) -> void:
	_board_mat.set_shader_parameter("hint_a", a)
	_board_mat.set_shader_parameter("hint_b", b)


func show_arrow(a: int, b: int, color: Color) -> void:
	var pa := sq_pos(a)
	var pb := sq_pos(b)
	var d := Vector2(pb.x - pa.x, pb.z - pa.z)
	var length := d.length()
	if length < 0.01:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.13
	var head := 0.42
	var hw := 0.32
	var shaft := maxf(0.0, length - head - 0.18)
	var pts := [Vector2(-w, 0.18), Vector2(w, 0.18), Vector2(w, 0.18 + shaft), Vector2(-w, 0.18 + shaft),
		Vector2(-hw, 0.18 + shaft), Vector2(hw, 0.18 + shaft), Vector2(0, length)]
	var tris := [0, 1, 2, 0, 2, 3, 4, 5, 6]
	for i in tris:
		var p: Vector2 = pts[i]
		st.add_vertex(Vector3(p.x, 0, -p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.no_depth_test = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(pa.x, 0.03, pa.z)
	mi.rotation.y = atan2(-d.x, -d.y)
	add_child(mi)
	_arrows.append(mi)
	mi.scale = Vector3(1, 1, 0.01)
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# --- lesson stars -------------------------------------------------------------------

var _stars := {}   # square -> Label3D


## Floating gold stars for lessons. The player collects them by moving a piece there.
func set_stars(squares: Array) -> void:
	for s in _stars:
		_stars[s].queue_free()
	_stars.clear()
	var i := 0
	for name in squares:
		var s := ChessBoard.sq_from_name(name)
		var l := Label3D.new()
		l.text = "★"
		l.font = UI.font(900)
		l.font_size = 160
		l.pixel_size = 0.004
		l.modulate = Color("#ffd23f")
		l.outline_modulate = Color("#7a4b00")
		l.outline_size = 22
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.shaded = false
		l.double_sided = true
		l.no_depth_test = false
		l.position = sq_pos(s) + Vector3(0, 0.45, 0)
		l.scale = Vector3.ZERO
		add_child(l)
		_stars[s] = l
		var tw := l.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(l, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


## Pops the star on square s. Returns true if there was one.
func collect_star(s: int) -> bool:
	var l: Label3D = _stars.get(s)
	if l == null:
		return false
	_stars.erase(s)
	_sparkle(l.position, Color("#ffd23f"))
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector3.ONE * 1.8, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y + 0.9, 0.3)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.05)
	tw.chain().tween_callback(l.queue_free)
	return true


func stars_left() -> int:
	return _stars.size()


func clear_arrows() -> void:
	for a in _arrows:
		a.queue_free()
	_arrows.clear()
	set_hint(-1, -1)


# --- selection --------------------------------------------------------------------

func can_move_color(c: int) -> bool:
	return (interactive >> c) & 1 == 1


func select(s: int) -> void:
	deselect()
	if board == null:
		return
	var p := board.sq[s]
	if p == 0 or (p >> 3) != board.side or not can_move_color(p >> 3):
		return
	_selected = s
	_targets.clear()
	for m in board.legal_moves():
		if ChessBoard.m_from(m) == s:
			_targets[ChessBoard.m_to(m)] = true
	_board_mat.set_shader_parameter("sel", s)
	Sfx.play("select", -6.0)
	var n: Node3D = _pieces.get(s)
	if n:
		create_tween().tween_property(n, "position:y", 0.16, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if show_legal:
		var i := 0
		for t in _targets:
			if i >= _markers.size():
				break
			var mk := _markers[i]
			var capture: bool = board.sq[t] != 0 or (t == board.ep and (p & 7) == ChessBoard.PAWN)
			mk.material_override = _marker_mat_ring if capture else _marker_mat_dot
			mk.position = sq_pos(t) + Vector3(0, 0.012, 0)
			mk.visible = true
			mk.scale = Vector3(0.2, 1, 0.2)
			mk.create_tween().tween_property(mk, "scale", Vector3.ONE, 0.16).set_delay(i * 0.012).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			i += 1


func deselect() -> void:
	if _selected >= 0:
		var n: Node3D = _pieces.get(_selected)
		if n and not _dragging:
			create_tween().tween_property(n, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_selected = -1
	_targets.clear()
	if _board_mat:
		_board_mat.set_shader_parameter("sel", -1)
		_board_mat.set_shader_parameter("hover", -1)
	for mk in _markers:
		mk.visible = false


# --- camera ---------------------------------------------------------------------

func set_orientation(color: int, animate: bool = true) -> void:
	orientation = color
	_t_yaw = 0.0 if color == ChessBoard.WHITE else 180.0
	if not animate:
		_yaw = _t_yaw
	for l in _coords:
		l.rotation_degrees.y = _t_yaw


func reset_camera() -> void:
	var vs := get_viewport().get_visible_rect().size
	_t_pitch = 66.0 if vs.y > vs.x else 54.0
	_t_zoom = 1.0
	_t_yaw = 0.0 if orientation == ChessBoard.WHITE else 180.0


func set_board_rect(r: Rect2) -> void:
	board_rect = r
	_fit()


func _fit() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var vs := vp.get_visible_rect().size
	if board_rect.size.x < 10 or board_rect.size.y < 10:
		board_rect = Rect2(Vector2.ZERO, vs)
	var tanv := tan(deg_to_rad(cam.fov) * 0.5)
	var pitch := deg_to_rad(_pitch)
	# Narrow screens may crop the outer frame a little to keep squares big.
	var narrow := board_rect.size.x < board_rect.size.y
	var half_w := 4.6 if narrow else FRAME_W * 0.5 + 0.15
	if fit_spin:
		half_w = FRAME_W * 0.5 * 1.3
	var half_h := (FRAME_W * 0.5) * sin(pitch) + 1.0 * cos(pitch) + 0.4
	var d_w := half_w * vs.y / (board_rect.size.x * tanv)
	var d_h := half_h * vs.y / (board_rect.size.y * tanv)
	_fit_dist = maxf(d_w, d_h) * (1.02 if narrow else 1.07)
	_offset = board_rect.get_center() - vs * 0.5


func _process(dt: float) -> void:
	_time += dt
	var k := 1.0 - exp(-dt * 10.0)
	_yaw = lerp_angle_deg(_yaw, _t_yaw, k)
	_pitch = lerpf(_pitch, _t_pitch, k)
	_zoom = lerpf(_zoom, _t_zoom, k)
	if absf(_pitch - _t_pitch) > 0.01:
		_fit()
	var dist := _fit_dist * _zoom
	_pivot.rotation_degrees = Vector3(-_pitch, _yaw, 0)
	cam.position = Vector3(0, 0, dist)
	var vs := get_viewport().get_visible_rect().size
	var wpp := 2.0 * dist * tan(deg_to_rad(cam.fov) * 0.5) / maxf(1.0, vs.y)
	cam.h_offset = -_offset.x * wpp
	cam.v_offset = _offset.y * wpp
	if _shake > 0.0:
		cam.h_offset += randf_range(-1, 1) * _shake
		cam.v_offset += randf_range(-1, 1) * _shake
		_shake = maxf(0.0, _shake - dt * 0.5)
	if _check_sq >= 0:
		_board_mat.set_shader_parameter("check_pulse", 0.5 + 0.5 * sin(_time * 6.0))
	for s in _stars:
		var st: Label3D = _stars[s]
		st.position.y = 0.45 + sin(_time * 2.6 + s * 0.7) * 0.08
	if _selected >= 0:
		_board_mat.set_shader_parameter("sel_pulse", 0.5 + 0.5 * sin(_time * 4.0))
		var n: Node3D = _pieces.get(_selected)
		if n and not _dragging:
			n.position.y = 0.16 + sin(_time * 3.0) * 0.025


static func lerp_angle_deg(a: float, b: float, t: float) -> float:
	return rad_to_deg(lerp_angle(deg_to_rad(a), deg_to_rad(b), t))


# --- picking and input -------------------------------------------------------------

func _plane_hit(screen: Vector2, y: float = 0.0) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return Vector3.INF
	var t := (y - o.y) / d.y
	if t < 0:
		return Vector3.INF
	return o + d * t


static func pos_to_sq(p: Vector3) -> int:
	if p == Vector3.INF:
		return -1
	var f := floori(p.x + 4.0)
	var r := floori(4.0 - p.z)
	if f < 0 or f > 7 or r < 0 or r > 7:
		return -1
	return r * 8 + f


## Square under the pointer: pieces are hit by their visible silhouette first,
## so tapping the head of a tall piece selects that piece.
func pick(screen: Vector2, pieces_first: bool = true) -> int:
	if pieces_first:
		var best := -1
		var best_depth := INF
		var cam_pos := cam.global_position
		for s in _pieces:
			var n: Node3D = _pieces[s]
			var base := n.global_position
			var typ: int = n.get_meta("type")
			var top := base + Vector3(0, PIECE_HEIGHT[typ] * 0.92, 0)
			if cam.is_position_behind(base):
				continue
			var a := cam.unproject_position(base + Vector3(0, 0.1, 0))
			var b := cam.unproject_position(top)
			var side := cam.unproject_position(base + cam.global_basis.x * 0.3)
			var radius := maxf(16.0, (side - cam.unproject_position(base)).length())
			var dist := Geometry2D.get_closest_point_to_segment(screen, a, b).distance_to(screen)
			if dist <= radius:
				var depth := cam_pos.distance_to(base)
				if depth < best_depth:
					best_depth = depth
					best = s
		if best >= 0:
			return best
	return pos_to_sq(_plane_hit(screen))


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
		if _touches.size() == 2:
			_cancel_drag()
			var pts := _touches.values()
			_pinch_start = (pts[0] as Vector2).distance_to(pts[1])
			_pinch_zoom = _t_zoom
		return
	if ev is InputEventScreenDrag:
		_touches[ev.index] = ev.position
		if _touches.size() >= 2:
			var pts := _touches.values()
			var d := (pts[0] as Vector2).distance_to(pts[1])
			if _pinch_start > 1.0:
				_t_zoom = clampf(_pinch_zoom * _pinch_start / d, 0.6, 1.5)
		return
	if ev is InputEventMagnifyGesture:
		_t_zoom = clampf(_t_zoom / ev.factor, 0.6, 1.5)
		return
	if ev is InputEventPanGesture:
		_t_yaw += ev.delta.x * 2.0
		_t_pitch = clampf(_t_pitch + ev.delta.y * 1.5, 30.0, 88.0)
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_t_zoom = clampf(_t_zoom * 0.92, 0.6, 1.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_t_zoom = clampf(_t_zoom * 1.08, 0.6, 1.5)
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_on_press(mb.position)
			else:
				_on_release(mb.position)
		return
	if ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if _touches.size() >= 2:
			return
		if _orbiting:
			_t_yaw -= mm.relative.x * 0.3
			_t_pitch = clampf(_t_pitch + mm.relative.y * 0.25, 30.0, 88.0)
			camera_moved.emit()
		elif _pressing and _press_sq >= 0 and _selected == _press_sq:
			if not _dragging and mm.position.distance_to(_press_pos) > 10.0:
				_dragging = true
			if _dragging:
				var n: Node3D = _pieces.get(_selected)
				var hit := _plane_hit(mm.position, LIFT)
				if n and hit != Vector3.INF:
					n.position = Vector3(clampf(hit.x, -4.6, 4.6), LIFT, clampf(hit.z, -4.6, 4.6))
				var hs := pos_to_sq(_plane_hit(mm.position, 0.0))
				_board_mat.set_shader_parameter("hover", hs if _targets.has(hs) else -1)
		elif _pressing and _press_sq < 0 and mm.position.distance_to(_press_pos) > 6.0:
			_t_yaw -= mm.relative.x * 0.3
			_t_pitch = clampf(_t_pitch + mm.relative.y * 0.25, 30.0, 88.0)
		elif not _pressing and not DisplayServer.is_touchscreen_available():
			_hover(mm.position)


func _hover(pos: Vector2) -> void:
	var s := pick(pos)
	var valid := s >= 0 and board != null and board.sq[s] != 0 and (board.sq[s] >> 3) == board.side and can_move_color(board.sq[s] >> 3)
	var target := s if valid and s != _selected else -1
	if target == _hover_piece:
		return
	if _hover_piece >= 0 and _hover_piece != _selected and _pieces.has(_hover_piece):
		create_tween().tween_property(_pieces[_hover_piece], "position:y", 0.0, 0.1)
	_hover_piece = target
	if target >= 0:
		create_tween().tween_property(_pieces[target], "position:y", 0.05, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	else:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW if not _targets.has(pick(pos, false)) else Input.CURSOR_POINTING_HAND)


func _on_press(pos: Vector2) -> void:
	if _touches.size() >= 2:
		return
	_pressing = true
	_dragging = false
	_press_pos = pos
	var s := pick(pos)
	# Prefer the plain square when it is a legal target (tapping a capture).
	var ground := pick(pos, false)
	if _selected >= 0 and _targets.has(ground):
		s = ground
	if _selected >= 0 and _targets.has(s):
		var from := _selected
		_press_sq = -2
		last_input_was_drop = false
		move_input.emit(from, s)
		return
	if s >= 0 and board != null and board.sq[s] != 0 and (board.sq[s] >> 3) == board.side and can_move_color(board.sq[s] >> 3):
		_was_selected = _selected == s
		if not _was_selected:
			select(s)
		_press_sq = s
		return
	if _selected >= 0 and s >= 0 and board.sq[s] != 0:
		Sfx.play("illegal", -4.0)
	deselect()
	_press_sq = -1


func _on_release(pos: Vector2) -> void:
	if not _pressing:
		return
	_pressing = false
	if _dragging:
		_dragging = false
		var to := pos_to_sq(_plane_hit(pos, 0.0))
		_board_mat.set_shader_parameter("hover", -1)
		if _targets.has(to):
			var from := _selected
			last_input_was_drop = true
			move_input.emit(from, to)
			return
		# Not a legal square: glide back home.
		var n: Node3D = _pieces.get(_selected)
		if n:
			var home := sq_pos(_selected) + Vector3(0, 0.16, 0)
			create_tween().tween_property(n, "position", home, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if to >= 0 and to != _selected:
				Sfx.play("illegal", -4.0)
		return
	if _press_sq >= 0 and _was_selected and _press_sq == _selected:
		deselect()


func _cancel_drag() -> void:
	if _dragging and _selected >= 0:
		var n: Node3D = _pieces.get(_selected)
		if n:
			n.position = sq_pos(_selected)
	_dragging = false
	_pressing = false
	_orbiting = false


## True while a piece is being dragged (its node is already near `to`).
func is_dragging_piece() -> bool:
	return _dragging


func piece_node(s: int) -> Node3D:
	return _pieces.get(s)


func busy() -> bool:
	return _busy_anims > 0
