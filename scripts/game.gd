extends Node3D

const CAR_NAMES = ["Седан 2008 года", "Городской хэтчбек", "Семейный универсал"]
const ASKING = [420000, 510000, 630000]
const MARKET = [520000, 620000, 760000]

var money := 1500000
var owned := -1
var day := 1
var status := "Осмотрись на площадке и выбери автомобиль."
var player: CharacterBody3D
var cars: Array[Node3D] = []
var camera_pivot: Node3D
var yaw := 0.0
var pitch := -0.28
var touch_move := Vector2.ZERO
var hud: Label
var info: Label
var money_label: Label
var action_button: Button

func _ready() -> void:
	_build_world()
	_build_player()
	_build_ui()
	_refresh_ui()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8aa4b5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.84)
	env.ambient_light_energy = 0.8
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.35
	add_child(sun)
	_box("Асфальт", Vector3(0,-0.18,0), Vector3(34,0.3,34), Color("#39434a"))
	_box("Площадка", Vector3(0,0.0,0), Vector3(30,0.05,28), Color("#515b60"))
	for x in [-8.0,-3.0,2.0,7.0]:
		_box("Разметка", Vector3(x,0.04,-5), Vector3(0.12,0.025,8), Color("#d8d1a8"))
	for i in range(3):
		var car := _make_car(i)
		car.position = Vector3(-6.0 + i*6.0, 0.12, -3.0)
		add_child(car)
		cars.append(car)
	_box("Офис", Vector3(0,1.5,-13), Vector3(10,3,3), Color("#283c49"))
	_box("Крыша", Vector3(0,3.2,-13), Vector3(10.5,0.35,3.5), Color("#b85d36"))
	_box("Дорога", Vector3(0,-0.02,8), Vector3(34,0.08,5), Color("#252b30"))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	node.material_override = mat
	add_child(node)
	return node

func _make_car(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Автомобиль_%d" % index
	var colors := [Color("#b84238"), Color("#d0d4d2"), Color("#315f83")]
	var body := BoxMesh.new()
	body.size = Vector3(2.4,0.65,4.2)
	var shell := MeshInstance3D.new()
	shell.mesh = body
	shell.position.y = 0.65
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colors[index]
	mat.metallic = 0.35
	mat.roughness = 0.42
	shell.material_override = mat
	root.add_child(shell)
	var cabin := BoxMesh.new()
	cabin.size = Vector3(1.85,0.7,2.1)
	var glass := MeshInstance3D.new()
	glass.mesh = cabin
	glass.position = Vector3(0,1.28,-0.15)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#263943")
	gm.metallic = 0.25
	glass.material_override = gm
	root.add_child(glass)
	for x in [-1.22,1.22]:
		for z in [-1.35,1.35]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x,0.42,z)
			var wm := StandardMaterial3D.new()
			wm.albedo_color = Color("#17191b")
			wheel.material_override = wm
			root.add_child(wheel)
	return root

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0,0.15,5)
	add_child(player)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 1.7
	var avatar := MeshInstance3D.new()
	avatar.mesh = capsule
	avatar.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#d7a16c")
	avatar.material_override = mat
	player.add_child(avatar)
	var pivot := Node3D.new()
	pivot.position.y = 1.4
	player.add_child(pivot)
	camera_pivot = pivot
	var camera := Camera3D.new()
	camera.position = Vector3(0,3.0,6.5)
	camera.rotation_degrees = Vector3(-18,0,0)
	camera.current = true
	pivot.add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18,18)
	panel.custom_minimum_size = Vector2(390,132)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size",24)
	column.add_child(money_label)
	hud = Label.new()
	hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hud)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(360,48)
	column.add_child(info)
	var controls := HBoxContainer.new()
	controls.anchor_left = 0.5
	controls.anchor_top = 1.0
	controls.anchor_right = 0.5
	controls.anchor_bottom = 1.0
	controls.position = Vector2(-190,-88)
	layer.add_child(controls)
	for pair in [["◀","left"],["▲","forward"],["▼","back"],["▶","right"]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(78,64)
		b.button_down.connect(func(): _set_move(pair[1], true))
		b.button_up.connect(func(): _set_move(pair[1], false))
		controls.add_child(b)
	var actions := VBoxContainer.new()
	actions.anchor_left = 1.0
	actions.anchor_right = 1.0
	actions.anchor_top = 0.5
	actions.anchor_bottom = 0.5
	actions.position = Vector2(-210,-100)
	layer.add_child(actions)
	for spec in [["ОСМОТР",_inspect],["КУПИТЬ",_buy],["ПРОДАТЬ",_sell],["НОВЫЙ ДЕНЬ",_next_day]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(185,52)
		b.pressed.connect(spec[1])
		actions.add_child(b)
	action_button = Button.new()

func _set_move(direction: String, pressed: bool) -> void:
	var v: Vector2 = {"left":Vector2.LEFT,"right":Vector2.RIGHT,"forward":Vector2.UP,"back":Vector2.DOWN}[direction]
	if pressed:
		touch_move += v
	else:
		touch_move -= v

func _physics_process(delta: float) -> void:
	var input := touch_move
	if Input.is_key_pressed(KEY_W): input.y -= 1
	if Input.is_key_pressed(KEY_S): input.y += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	var dir := Vector3(input.x,0,input.y).normalized()
	player.velocity.x = dir.x * 5.0
	player.velocity.z = dir.z * 5.0
	player.velocity.y = -9.8
	player.move_and_slide()
	if dir.length() > 0.1:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-dir.x,-dir.z), delta*8.0)

func _nearest_car() -> int:
	var best := -1
	var distance := 999.0
	for i in range(cars.size()):
		if is_instance_valid(cars[i]):
			var d := player.global_position.distance_to(cars[i].global_position)
			if d < distance:
				distance = d
				best = i
	return best if distance < 8.0 else -1

func _inspect() -> void:
	var i := _nearest_car()
	if i < 0:
		status = "Подойди ближе к автомобилю."
	elif owned == i:
		status = "Твой автомобиль. Можно выставить на продажу."
	else:
		status = "%s\nЦена продавца: %s ₽. Рынок: %s ₽. Проверь документы и кузов." % [CAR_NAMES[i], _fmt(ASKING[i]), _fmt(MARKET[i])]
	_refresh_ui()

func _buy() -> void:
	var i := _nearest_car()
	if i < 0:
		status = "Подойди к машине, чтобы договориться с продавцом."
	elif owned >= 0:
		status = "Сначала продай автомобиль из своего гаража."
	elif money < ASKING[i]:
		status = "Не хватает денег на покупку."
	else:
		money -= ASKING[i]
		owned = i
		status = "Сделка состоялась! Машина теперь твоя. Осмотри её и подготовь к продаже."
	_refresh_ui()

func _sell() -> void:
	if owned < 0:
		status = "У тебя пока нет автомобиля на продажу."
	else:
		money += MARKET[owned]
		status = "Автомобиль продан за %s ₽. Прибыль: %s ₽." % [_fmt(MARKET[owned]), _fmt(MARKET[owned]-ASKING[owned])]
		cars[owned].queue_free()
		cars[owned] = null
		owned = -1
	_refresh_ui()

func _next_day() -> void:
	day += 1
	status = "День %d. На площадке появляются новые предложения. Ищи выгодную сделку!" % day
	_refresh_ui()

func _fmt(value: int) -> String:
	return "%s" % value

func _refresh_ui() -> void:
	money_label.text = "КАПИТАЛ: %s ₽   |   ДЕНЬ %d" % [_fmt(money), day]
	hud.text = "ПЕРЕКУП  •  FREE UNION"
	info.text = status
