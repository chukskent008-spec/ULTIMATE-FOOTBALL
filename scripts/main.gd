extends Node3D

const FIELD_LENGTH := 96.0
const FIELD_WIDTH := 60.0
var home: Array[CharacterBody3D] = []
var away: Array[CharacterBody3D] = []
var active := 0
var ball: RigidBody3D
var home_score := 0
var away_score := 0
var elapsed := 0.0
var playing := false
var score_label: Label
var time_label: Label
var info_label: Label
var shoot_now := false
var pass_now := false
var sprint_now := false
var touch_direction := Vector2.ZERO
var facing_direction := Vector3(1, 0, 0)

func _ready() -> void:
	_add_input("up", KEY_W)
	_add_input("down", KEY_S)
	_add_input("left", KEY_A)
	_add_input("right", KEY_D)
	_add_input("shoot", KEY_SPACE)
	_add_input("pass", KEY_E)
	_add_input("sprint", KEY_SHIFT)
	_add_input("switch", KEY_TAB)
	_build_pitch()
	_build_players()
	_build_ball()
	_build_ui()

func _add_input(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m

func _build_pitch() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.38, 0.62, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.84, 0.9)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(FIELD_LENGTH, 0.3, FIELD_WIDTH)
	ground.mesh = ground_mesh
	ground.position.y = -0.2
	ground.material_override = _mat(Color(0.08, 0.4, 0.16))
	add_child(ground)
	var pitch_body := StaticBody3D.new()
	pitch_body.position.y = -0.2
	var pitch_collision := CollisionShape3D.new()
	var pitch_shape := BoxShape3D.new()
	pitch_shape.size = Vector3(FIELD_LENGTH, 0.3, FIELD_WIDTH)
	pitch_collision.shape = pitch_shape
	pitch_body.add_child(pitch_collision)
	add_child(pitch_body)
	for i in range(8):
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(FIELD_LENGTH / 8.0, 0.02, FIELD_WIDTH)
		stripe.mesh = sm
		stripe.position = Vector3(-FIELD_LENGTH / 2 + (i + 0.5) * FIELD_LENGTH / 8.0, -0.035, 0)
		stripe.material_override = _mat(Color(0.1, 0.46, 0.19) if i % 2 == 0 else Color(0.08, 0.4, 0.16))
		add_child(stripe)
	_line(Vector3(0, 0.03, -30), Vector3(0, 0.03, 30), 0.12)
	_line(Vector3(-48, 0.03, -30), Vector3(48, 0.03, -30), 0.12)
	_line(Vector3(-48, 0.03, 30), Vector3(48, 0.03, 30), 0.12)
	_line(Vector3(-48, 0.03, 0), Vector3(48, 0.03, 0), 0.12)
	_line(Vector3(-32, 0.03, -18), Vector3(-32, 0.03, 18), 0.1)
	_line(Vector3(-32, 0.03, -18), Vector3(-48, 0.03, -18), 0.1)
	_line(Vector3(-32, 0.03, 18), Vector3(-48, 0.03, 18), 0.1)
	_line(Vector3(32, 0.03, -18), Vector3(32, 0.03, 18), 0.1)
	_line(Vector3(32, 0.03, -18), Vector3(48, 0.03, -18), 0.1)
	_line(Vector3(32, 0.03, 18), Vector3(48, 0.03, 18), 0.1)
	for i in range(48):
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		_line(Vector3(cos(a) * 9, 0.03, sin(a) * 9), Vector3(cos(b) * 9, 0.03, sin(b) * 9), 0.08)
	_goal(-48)
	_goal(48)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 68, 48)
	camera.rotation_degrees = Vector3(-52, 0, 0)
	camera.current = true
	camera.fov = 55
	add_child(camera)

func _line(a: Vector3, b: Vector3, thick: float) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3((b - a).length(), thick, thick)
	node.mesh = mesh
	node.position = (a + b) / 2
	node.rotation.y = atan2((b - a).z, (b - a).x)
	node.material_override = _mat(Color.WHITE)
	add_child(node)

func _goal(x: float) -> void:
	for z in [-7.0, 7.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.35, 4, 0.35)
		post.mesh = pm
		post.position = Vector3(x, 2, z)
		post.material_override = _mat(Color.WHITE)
		add_child(post)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.35, 0.35, 14)
	bar.mesh = bm
	bar.position = Vector3(x, 4, 0)
	bar.material_override = _mat(Color.WHITE)
	add_child(bar)

func _player(pos: Vector3, color: Color) -> CharacterBody3D:
	var p := CharacterBody3D.new()
	p.position = pos
	var visual := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.55
	capsule.height = 1.8
	visual.mesh = capsule
	visual.position.y = 1.25
	visual.material_override = _mat(color)
	p.add_child(visual)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.38
	head_mesh.height = 0.76
	head.mesh = head_mesh
	head.position = Vector3(0, 2.35, 0)
	head.material_override = _mat(Color(0.72, 0.48, 0.32))
	p.add_child(head)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.2
		leg_mesh.height = 0.95
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.25, 0.48, 0)
		leg.material_override = _mat(Color(0.08, 0.09, 0.12))
		p.add_child(leg)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.72
	shape.height = 2.4
	collision.shape = shape
	collision.position.y = 1.2
	p.add_child(collision)
	add_child(p)
	return p

func _build_players() -> void:
	var positions := [
		Vector3(-36, 0, 0),
		Vector3(-26, 0, -18), Vector3(-26, 0, -6), Vector3(-26, 0, 6), Vector3(-26, 0, 18),
		Vector3(-12, 0, -16), Vector3(-12, 0, 0), Vector3(-12, 0, 16),
		Vector3(5, 0, -18), Vector3(5, 0, 0), Vector3(5, 0, 18)
	]
	for pos in positions:
		home.append(_player(pos, Color(0.05, 0.22, 0.95)))
		away.append(_player(Vector3(-pos.x, 0, pos.z), Color(0.88, 0.06, 0.1)))

func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.position = Vector3(0, 0.52, 0)
	ball.mass = 0.45
	ball.linear_damp = 0.35
	var visual := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	visual.mesh = sphere
	visual.material_override = _mat(Color.WHITE)
	ball.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.55
	collision.shape = shape
	ball.add_child(collision)
	add_child(ball)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	score_label = Label.new()
	score_label.position = Vector2(20, 12)
	score_label.add_theme_font_size_override("font_size", 28)
	score_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(score_label)
	time_label = Label.new()
	time_label.position = Vector2(20, 52)
	time_label.add_theme_font_size_override("font_size", 20)
	time_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(time_label)
	info_label = Label.new()
	info_label.anchor_left = 0.5
	info_label.anchor_right = 0.5
	info_label.offset_left = -240
	info_label.offset_right = 240
	info_label.offset_top = 80
	info_label.offset_bottom = 125
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.text = "ULTIMATE FOOTBALL"
	info_label.add_theme_font_size_override("font_size", 22)
	info_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(info_label)
	var kickoff := _button(root, "KICK OFF", Vector2(-100, 18), Vector2(200, 52))
	kickoff.anchor_left = 0.5
	kickoff.anchor_right = 0.5
	kickoff.pressed.connect(_kickoff)
	var shoot := _button(root, "SHOOT", Vector2(-145, -85), Vector2(125, 58))
	shoot.anchor_left = 1
	shoot.anchor_right = 1
	shoot.anchor_top = 1
	shoot.anchor_bottom = 1
	shoot.pressed.connect(func(): shoot_now = true)
	var pass_button := _button(root, "PASS", Vector2(-285, -85), Vector2(120, 58))
	pass_button.anchor_left = 1
	pass_button.anchor_right = 1
	pass_button.anchor_top = 1
	pass_button.anchor_bottom = 1
	pass_button.pressed.connect(func(): pass_now = true)
	var sprint_button := _button(root, "SPRINT", Vector2(20, -85), Vector2(120, 58))
	sprint_button.anchor_top = 1
	sprint_button.anchor_bottom = 1
	sprint_button.button_down.connect(func(): sprint_now = true)
	sprint_button.button_up.connect(func(): sprint_now = false)
	var up_button := _button(root, "▲", Vector2(112, -178), Vector2(68, 62))
	up_button.anchor_top = 1
	up_button.anchor_bottom = 1
	up_button.button_down.connect(func(): touch_direction.y = -1)
	up_button.button_up.connect(func(): touch_direction.y = 0)
	var down_button := _button(root, "▼", Vector2(112, -45), Vector2(68, 62))
	down_button.anchor_top = 1
	down_button.anchor_bottom = 1
	down_button.button_down.connect(func(): touch_direction.y = 1)
	down_button.button_up.connect(func(): touch_direction.y = 0)
	var left_button := _button(root, "◀", Vector2(42, -111), Vector2(68, 62))
	left_button.anchor_top = 1
	left_button.anchor_bottom = 1
	left_button.button_down.connect(func(): touch_direction.x = -1)
	left_button.button_up.connect(func(): touch_direction.x = 0)
	var right_button := _button(root, "▶", Vector2(182, -111), Vector2(68, 62))
	right_button.anchor_top = 1
	right_button.anchor_bottom = 1
	right_button.button_down.connect(func(): touch_direction.x = 1)
	right_button.button_up.connect(func(): touch_direction.x = 0)
	var switch_button := _button(root, "SWITCH", Vector2(155, -85), Vector2(120, 58))
	switch_button.anchor_top = 1
	switch_button.anchor_bottom = 1
	switch_button.pressed.connect(_switch)

func _button(parent: Control, caption: String, pos: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 17)
	parent.add_child(b)
	return b

func _kickoff() -> void:
	playing = true
	info_label.text = "MATCH IN PROGRESS"
	ball.position = Vector3(0, 0.52, 0)
	ball.linear_velocity = Vector3.ZERO

func _switch() -> void:
	var nearest := active
	var best_distance := INF
	for i in range(home.size()):
		var distance := home[i].global_position.distance_to(ball.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = i
	active = nearest

func _process(delta: float) -> void:
	if playing:
		elapsed += delta
	score_label.text = "ULTIMATE FOOTBALL     %d  -  %d" % [home_score, away_score]
	time_label.text = "%02d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]

func _physics_process(delta: float) -> void:
	if not playing:
		return
	var controlled := home[active]
	var direction := Vector3(
		Input.get_action_strength("right") - Input.get_action_strength("left") + touch_direction.x,
		0,
		Input.get_action_strength("down") - Input.get_action_strength("up") + touch_direction.y
	)
	if direction.length() > 1:
		direction = direction.normalized()
	if direction.length() > 0.05:
		facing_direction = direction.normalized()
	var speed := 12.0 if sprint_now or Input.is_action_pressed("sprint") else 8.0
	controlled.velocity = Vector3(direction.x * speed, 0, direction.z * speed)
	controlled.move_and_slide()
	controlled.position.x = clampf(controlled.position.x, -46, 46)
	controlled.position.z = clampf(controlled.position.z, -28, 28)
	if Input.is_action_just_pressed("switch"):
		_switch()
	for i in range(11):
		if i != active:
			var teammate := home[i]
			var target := Vector3(clampf(ball.position.x - 7, -42, 42), 0, clampf(ball.position.z + (i - 5) * 2, -25, 25))
			if i == 0:
				target = Vector3(-43, 0, clampf(ball.position.z * 0.55, -6.0, 6.0))
			teammate.position = teammate.position.move_toward(target, 3.0 * delta)
		var opponent := away[i]
		var target_away := ball.position
		if i == 0:
			target_away = Vector3(43, 0, clampf(ball.position.z * 0.55, -6.0, 6.0))
		opponent.position = opponent.position.move_toward(Vector3(target_away.x, 0, target_away.z), 3.0 * delta if i == 0 else 4.0 * delta)
	var distance := controlled.global_position.distance_to(ball.global_position)
	if distance < 2.8:
		if shoot_now or Input.is_action_just_pressed("shoot"):
			ball.apply_central_impulse(facing_direction * 24.0 + Vector3.UP * 5.0)
		elif pass_now or Input.is_action_just_pressed("pass"):
			ball.apply_central_impulse(facing_direction * 10.0 + Vector3.UP * 2.0)
	for opponent in away:
		if opponent.global_position.distance_to(ball.global_position) < 1.9:
			ball.apply_central_impulse(Vector3(-7, 1, randf_range(-3, 3)))
	if absf(ball.position.x) > 47.0 and absf(ball.position.z) < 7.2 and ball.position.y < 5:
		if ball.position.x > 0:
			home_score += 1
			info_label.text = "GOAL! BLUE TEAM"
		else:
			away_score += 1
			info_label.text = "GOAL! RED TEAM"
		ball.position = Vector3(0, 0.52, 0)
		ball.linear_velocity = Vector3.ZERO
	shoot_now = false
	pass_now = false
