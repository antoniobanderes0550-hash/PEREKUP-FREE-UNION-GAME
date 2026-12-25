extends Node3D

const SAVE_PATH := "user://free_union_save.cfg"
const CAR_NAMES := ["Седан 2008 года", "Городской хэтчбек", "Семейный универсал"]
const ASKING := [210000, 280000, 360000]
const MARKET := [275000, 350000, 440000]

var money := 500000
var owned := -1
var day := 1
var camera_first_person := false
var status := "Добро пожаловать на базу FREE UNION. Осмотрись и выбери автомобиль."
var player: CharacterBody3D
var cars: Array[Node3D] = []
var camera: Camera3D
var touch_move := Vector2.ZERO
var money_label: Label
var info_label: Label
var garage_level := 1
var sold_cars: Array[int] = []

func _ready() -> void:
	_load_game()
	_build_world()
	for sold_index in sold_cars:
		if sold_index >= 0 and sold_index < cars.size():
			cars[sold_index].visible = false
	_build_player()
	_build_ui()
	_refresh_ui()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111820")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.82)
	env.ambient_light_energy = 0.85
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.2
	add_child(sun)

	_box("Асфальт", Vector3(0, -0.18, 0), Vector3(38, 0.3, 38), Color("#252a30"))
	_box("Площадка", Vector3(0, 0.0, 0), Vector3(30, 0.05, 27), Color("#42484e"))
	for x in [-8.0, -3.0, 2.0, 7.0]:
		_box("Разметка", Vector3(x, 0.04, -4.5), Vector3(0.12, 0.025, 8), Color("#d8d1a8"))

	_build_garage()

	for i in range(3):
		var car := _make_car(i)
		car.position = Vector3(-6.0 + i * 6.0, 0.12, -2.5)
		add_child(car)
		cars.append(car)

	_box("Дорога", Vector3(0, -0.02, 9), Vector3(38, 0.08, 6), Color("#171b20"))
	_box("Бордюр", Vector3(0, 0.08, 5.8), Vector3(38, 0.18, 0.25), Color("#a33a37"))

func _build_garage() -> void:
	_box("Гараж задняя стена", Vector3(0, 2.0, -13.0), Vector3(15, 4, 0.45), Color("#24282d"))
	_box("Гараж левая стена", Vector3(-7.3, 2.0, -9.5), Vector3(0.4, 4, 7), Color("#30343a"))
	_box("Гараж правая стена", Vector3(7.3, 2.0, -9.5), Vector3(0.4, 4, 7), Color("#30343a"))
	_box("Гараж крыша", Vector3(0, 4.1, -9.5), Vector3(15, 0.35, 7.5), Color("#171a1f"))
	_box("Фасадная балка", Vector3(0, 3.65, -6.1), Vector3(14.5, 0.3, 0.35), Color("#a72e32"))
	var sign := Label3D.new()
	sign.name = "Неоновая вывеска FREE UNION"
	sign.text = "FREE UNION"
	sign.font_size = 96
	sign.pixel_size = 0.012
	sign.position = Vector3(0, 3.05, -5.86)
	sign.modulate = Color("#ff343b")
	sign.outline_size = 12
	sign.outline_modulate = Color("#65151a")
	sign.shaded = false
	add_child(sign)
	_box("Входной порог", Vector3(0, 0.06, -5.8), Vector3(12, 0.12, 0.35), Color("#b32f35"))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.25
	mat.roughness = 0.62
	node.material_override = mat
	add_child(node)
	return node

func _make_car(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Автомобиль_%d" % index
	var colors := [Color("#a92e35"), Color("#c6c9ca"), Color("#315f83")]
	var body := BoxMesh.new()
	body.size = Vector3(2.4, 0.65, 4.2)
	var shell := MeshInstance3D.new()
	shell.mesh = body
	shell.position.y = 0.65
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colors[index]
	mat.metallic = 0.55
	mat.roughness = 0.32
	shell.material_override = mat
	root.add_child(shell)

	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.85, 0.7, 2.1)
	var glass := MeshInstance3D.new()
	glass.mesh = cabin
	glass.position = Vector3(0, 1.28, -0.15)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("#263943")
	glass_mat.metallic = 0.35
	glass_mat.roughness = 0.18
	glass.material_override = glass_mat
	root.add_child(glass)

	for x in [-1.22, 1.22]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.42, z)
			var wheel_mat := StandardMaterial3D.new()
			wheel_mat.albedo_color = Color("#111315")
			wheel.material_override = wheel_mat
			root.add_child(wheel)
	return root

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.15, 5)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.7
	collision.shape = capsule_shape
	collision.position.y = 0.85
	player.add_child(collision)

	var avatar := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 1.7
	avatar.mesh = capsule
	avatar.position.y = 0.85
	var avatar_mat := StandardMaterial3D.new()
	avatar_mat.albedo_color = Color("#b77d57")
	avatar.material_override = avatar_mat
	player.add_child(avatar)

	camera = Camera3D.new()
	camera.position = Vector3(0, 3.0, 6.5)
	camera.rotation_degrees = Vector3(-18, 0, 0)
	camera.current = true
	player.add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(410, 150)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.065, 0.078, 0.94)
	panel_style.border_color = Color("#b72e35")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)

	var column := VBoxContainer.new()
	panel.add_child(column)
	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 25)
	money_label.add_theme_color_override("font_color", Color("#ff555b"))
	column.add_child(money_label)

	var title := Label.new()
	title.text = "ПЕРЕКУП • FREE UNION"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#f0f0f0"))
	column.add_child(title)

	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(380, 52)
	info_label.add_theme_color_override("font_color", Color("#d2d5d8"))
	column.add_child(info_label)

	var movement := HBoxContainer.new()
	movement.anchor_left = 0.0
	movement.anchor_top = 1.0
	movement.anchor_right = 0.0
	movement.anchor_bottom = 1.0
	movement.position = Vector2(18, -92)
	layer.add_child(movement)
	_add_hold_button(movement, "◀", "left")
	_add_hold_button(movement, "▲", "forward")
	_add_hold_button(movement, "▼", "back")
	_add_hold_button(movement, "▶", "right")

	var actions := VBoxContainer.new()
	actions.anchor_left = 1.0
	actions.anchor_right = 1.0
	actions.anchor_top = 0.5
	actions.anchor_bottom = 0.5
	actions.position = Vector2(-205, -150)
	layer.add_child(actions)
	_add_action_button(actions, "КАМЕРА", _toggle_camera)
	_add_action_button(actions, "ОСМОТР", _inspect)
	_add_action_button(actions, "КУПИТЬ", _buy)
	_add_action_button(actions, "ПРОДАТЬ", _sell)
	_add_action_button(actions, "СОХРАНИТЬ", _save_with_notice)

func _add_hold_button(parent: Control, caption: String, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(66, 62)
	button.add_theme_font_size_override("font_size", 24)
	button.button_down.connect(func(): _set_move(direction, true))
	button.button_up.connect(func(): _set_move(direction, false))
	parent.add_child(button)

func _add_action_button(parent: Control, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(178, 48)
	button.pressed.connect(callback)
	parent.add_child(button)

func _set_move(direction: String, pressed: bool) -> void:
	var vector: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "forward": Vector2.UP, "back": Vector2.DOWN}[direction]
	if pressed:
		touch_move += vector
	else:
		touch_move -= vector

func _physics_process(delta: float) -> void:
	var input := touch_move
	if Input.is_key_pressed(KEY_W): input.y -= 1
	if Input.is_key_pressed(KEY_S): input.y += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	var direction := Vector3(input.x, 0, input.y).normalized()
	player.velocity.x = direction.x * 5.0
	player.velocity.z = direction.z * 5.0
	player.velocity.y = -9.8
	player.move_and_slide()
	if direction.length() > 0.1:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), delta * 8.0)

func _toggle_camera() -> void:
	camera_first_person = not camera_first_person
	if camera_first_person:
		camera.position = Vector3(0, 1.55, -0.05)
		camera.rotation_degrees = Vector3.ZERO
		status = "Камера от первого лица."
	else:
		camera.position = Vector3(0, 3.0, 6.5)
		camera.rotation_degrees = Vector3(-18, 0, 0)
		status = "Камера от третьего лица."
	_refresh_ui()

func _nearest_car() -> int:
	var best := -1
	var distance := 999.0
	for i in range(cars.size()):
		if is_instance_valid(cars[i]):
			var current_distance := player.global_position.distance_to(cars[i].global_position)
			if current_distance < distance:
				distance = current_distance
				best = i
	return best if distance < 8.0 else -1

func _inspect() -> void:
	var index := _nearest_car()
	if index < 0:
		status = "Подойди ближе к автомобилю."
	elif owned == index:
		status = "Это твой автомобиль. Его можно выставить на продажу."
	else:
		status = "%s. Цена продавца: %s ₽. Ориентир рынка: %s ₽. Осмотри кузов и технику." % [CAR_NAMES[index], _fmt(ASKING[index]), _fmt(MARKET[index])]
	_refresh_ui()

func _buy() -> void:
	var index := _nearest_car()
	if index < 0:
		status = "Подойди к машине, чтобы начать сделку."
	elif owned >= 0:
		status = "Сначала продай автомобиль, который уже принадлежит тебе."
	elif money < ASKING[index]:
		status = "Не хватает денег на покупку."
	else:
		money -= ASKING[index]
		owned = index
		status = "Сделка состоялась. Автомобиль теперь твой. Подготовь его к продаже."
	_save_game()
	_refresh_ui()

func _sell() -> void:
	if owned < 0:
		status = "У тебя пока нет автомобиля на продажу."
	else:
		var profit := MARKET[owned] - ASKING[owned]
		money += MARKET[owned]
		status = "Автомобиль продан за %s ₽. Валовая разница: %s ₽." % [_fmt(MARKET[owned]), _fmt(profit)]
		cars[owned].visible = false
		if not sold_cars.has(owned):
			sold_cars.append(owned)
		owned = -1
	_save_game()
	_refresh_ui()

func _fmt(value: int) -> String:
	return "%s" % value

func _refresh_ui() -> void:
	money_label.text = "КАПИТАЛ: %s ₽   •   ДЕНЬ %d" % [_fmt(money), day]
	info_label.text = status

func _save_with_notice() -> void:
	_save_game()
	status = "Прогресс сохранён на устройстве."
	_refresh_ui()

func _save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("career", "money", money)
	config.set_value("career", "day", day)
	config.set_value("career", "owned", owned)
	config.set_value("career", "garage_level", garage_level)
	config.set_value("career", "sold_cars", sold_cars)
	config.save(SAVE_PATH)

func _load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		money = int(config.get_value("career", "money", 500000))
		day = int(config.get_value("career", "day", 1))
		owned = int(config.get_value("career", "owned", -1))
		garage_level = int(config.get_value("career", "garage_level", 1))
		sold_cars.assign(config.get_value("career", "sold_cars", []))
