extends Node3D

const SAVE_PATH := "user://free_union_save.cfg"
const CAR_NAMES := ["ГАЗ-21 «Волга»", "ВАЗ-2101 «Жигули»", "LADA Priora", "BMW 5 Series E39", "Mercedes-Benz E-Class W210", "Haval Jolion"]
const CAR_YEARS := [1968, 1978, 2012, 2002, 2001, 2023]
const ASKING := [680000, 190000, 420000, 890000, 760000, 1850000]
const MARKET := [920000, 290000, 560000, 1120000, 980000, 2150000]
const CAR_MILEAGE := [85000, 168000, 142000, 235000, 248000, 39000]
const CAR_CONDITION := ["Хорошее для возраста", "Требует внимания", "Хорошее", "Хорошее", "Среднее", "Отличное"]
const CAR_COLORS := [Color("#263d52"), Color("#d1d0c9"), Color("#a72e35"), Color("#56616b"), Color("#181b20"), Color("#536b72")]
const LOCATIONS := ["СОБСТВЕННЫЙ ГАРАЖ", "АВТОСАЛОН", "АВТОАУКЦИОН", "ТЮНИНГ-АТЕЛЬЕ", "СЕРВИСНЫЙ ЦЕНТР", "МАГАЗИН ЗАПЧАСТЕЙ"]

var money := 500000
var day := 1
var owned_car := -1
var selected_car := 0
var current_location := 0
var garage_level := 1
var car_model: Node3D
var car_pedestal: MeshInstance3D
var camera: Camera3D
var money_label: Label
var location_label: Label
var car_title: Label
var car_details: Label
var status_label: Label
var action_panel: VBoxContainer
var nav_buttons: Array[Button] = []
var drag_active := false
var last_drag_x := 0.0
var auto_rotate := true
var car_bought := false
var owned_condition := 100
var service_done := false
var owned_delivered := false

func _ready() -> void:
	_load_game()
	_build_stage()
	_build_interface()
	_show_car()
	_refresh()

func _build_stage() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#101318")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.84)
	env.ambient_light_energy = 0.75
	env_node.environment = env
	add_child(env_node)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38, -28, 0)
	key_light.light_energy = 1.35
	add_child(key_light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-4, 4, 3)
	fill.light_color = Color("#bd303b")
	fill.light_energy = 2.2
	fill.omni_range = 12
	add_child(fill)
	var rim := OmniLight3D.new()
	rim.position = Vector3(4, 3, -3)
	rim.light_color = Color("#8da8ca")
	rim.light_energy = 1.8
	rim.omni_range = 10
	add_child(rim)

	_make_box("Пол шоурума", Vector3(0, -0.28, 0), Vector3(24, 0.5, 22), Color("#20242a"), 0.45)
	_make_box("Задняя панель", Vector3(0, 3.4, -7.8), Vector3(24, 7, 0.4), Color("#171a20"), 0.65)
	_make_box("Красная линия", Vector3(0, 0.02, -7.52), Vector3(24, 0.08, 0.08), Color("#c22d39"), 0.3)
	_make_box("Подиум", Vector3(0, 0.04, 0), Vector3(8.5, 0.24, 6.2), Color("#343940"), 0.28)
	_make_box("Подиум свет", Vector3(0, 0.17, 3.08), Vector3(8.3, 0.035, 0.06), Color("#d3323c"), 0.2)

	camera = Camera3D.new()
	camera.position = Vector3(0, 3.0, 10.5)
	camera.look_at(Vector3(0, 1.05, 0), Vector3.UP)
	camera.current = true
	add_child(camera)

func _make_box(label: String, pos: Vector3, size: Vector3, color: Color, roughness := 0.5) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.25
	mat.roughness = roughness
	node.material_override = mat
	add_child(node)
	return node

func _make_car(index: int) -> Node3D:
	var root := Node3D.new()
	root.name = "3D автомобиль"
	var paint := StandardMaterial3D.new()
	paint.albedo_color = CAR_COLORS[index]
	paint.metallic = 0.72
	paint.roughness = 0.24
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("#17232d")
	glass_mat.metallic = 0.4
	glass_mat.roughness = 0.13
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color("#111315")
	tire_mat.roughness = 0.85
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color("#aeb7bf")
	chrome.metallic = 0.85
	chrome.roughness = 0.2

	var body_mesh := SphereMesh.new()
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.scale = Vector3(1.28, 0.31, 2.28)
	body.position.y = 0.78
	body.material_override = paint
	root.add_child(body)

	var hood_mesh := SphereMesh.new()
	var hood := MeshInstance3D.new()
	hood.mesh = hood_mesh
	hood.scale = Vector3(1.19, 0.18, 0.78)
	hood.position = Vector3(0, 0.94, -1.42)
	hood.material_override = paint
	root.add_child(hood)

	var trunk_mesh := SphereMesh.new()
	var trunk := MeshInstance3D.new()
	trunk.mesh = trunk_mesh
	trunk.scale = Vector3(1.18, 0.17, 0.62)
	trunk.position = Vector3(0, 0.94, 1.58)
	trunk.material_override = paint
	root.add_child(trunk)

	var cabin_mesh := SphereMesh.new()
	var cabin := MeshInstance3D.new()
	cabin.mesh = cabin_mesh
	cabin.scale = Vector3(0.96, 0.39, 1.12)
	cabin.position = Vector3(0, 1.25, -0.02)
	cabin.material_override = glass_mat
	root.add_child(cabin)

	var roof_mesh := SphereMesh.new()
	var roof := MeshInstance3D.new()
	roof.mesh = roof_mesh
	roof.scale = Vector3(0.83, 0.075, 0.76)
	roof.position = Vector3(0, 1.61, 0.02)
	roof.material_override = paint
	root.add_child(roof)

	# Side window frames, mirrors and door trim.
	for side in [-1.0, 1.0]:
		var side_glass := _make_box_local(Vector3(0.035, 0.36, 1.42), Vector3(side * 0.91, 1.31, -0.02), Color("#101a24"))
		root.add_child(side_glass)
		var mirror := _make_box_local(Vector3(0.22, 0.12, 0.18), Vector3(side * 1.08, 1.24, -0.83), CAR_COLORS[index])
		root.add_child(mirror)
		var door_trim := _make_box_local(Vector3(0.025, 0.035, 1.25), Vector3(side * 1.275, 0.72, 0.05), Color("#aeb7bf"))
		root.add_child(door_trim)

	var windshield := _make_box_local(Vector3(1.58, 0.035, 0.48), Vector3(0, 1.39, -0.78), Color("#182630"))
	windshield.rotation.x = -0.34
	root.add_child(windshield)
	var rear_glass := _make_box_local(Vector3(1.52, 0.035, 0.42), Vector3(0, 1.38, 0.78), Color("#182630"))
	rear_glass.rotation.x = 0.34
	root.add_child(rear_glass)

	var front_grille := _make_box_local(Vector3(0.82, 0.20, 0.055), Vector3(0, 0.72, -2.25), Color("#171b20"))
	root.add_child(front_grille)
	var front_bumper := _make_box_local(Vector3(2.20, 0.13, 0.16), Vector3(0, 0.48, -2.25), chrome.albedo_color)
	root.add_child(front_bumper)
	var rear_bumper := _make_box_local(Vector3(2.20, 0.13, 0.16), Vector3(0, 0.48, 2.25), chrome.albedo_color)
	root.add_child(rear_bumper)

	for x in [-1.29, 1.29]:
		for z in [-1.48, 1.48]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.43
			wheel_mesh.bottom_radius = 0.43
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.48, z)
			wheel.material_override = tire_mat
			root.add_child(wheel)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.19
			hub_mesh.bottom_radius = 0.19
			hub_mesh.height = 0.25
			hub.mesh = hub_mesh
			hub.rotation_degrees.z = 90
			hub.position = Vector3(x * 1.01, 0.48, z)
			hub.material_override = chrome
			root.add_child(hub)

	var front_lights := _make_box_local(Vector3(0.48, 0.15, 0.08), Vector3(-0.82, 0.91, -2.18), Color("#f0ead3"))
	var front_light_right := _make_box_local(Vector3(0.48, 0.15, 0.08), Vector3(0.82, 0.91, -2.18), Color("#f0ead3"))
	root.add_child(front_light_right)
	root.add_child(front_lights)
	var rear_lights := _make_box_local(Vector3(0.48, 0.14, 0.08), Vector3(-0.82, 0.88, 2.18), Color("#b92530"))
	var rear_light_right := _make_box_local(Vector3(0.48, 0.14, 0.08), Vector3(0.82, 0.88, 2.18), Color("#b92530"))
	root.add_child(rear_light_right)
	root.add_child(rear_lights)
	return root

func _make_box_local(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.45
	node.material_override = mat
	return node

func _show_car() -> void:
	if is_instance_valid(car_model):
		car_model.queue_free()
	car_model = _make_car(selected_car)
	car_model.position = Vector3(0, 0.28, 0)
	add_child(car_model)
	car_model.rotation.y = -0.28
	car_title.text = "%s  •  %d" % [CAR_NAMES[selected_car], CAR_YEARS[selected_car]]
	var price: int = ASKING[selected_car]
	car_details.text = "ПРОБЕГ  %s км     СОСТОЯНИЕ  %s\nЦЕНА ПРОДАВЦА  %s ₽     РЫНОК  %s ₽" % [_format_number(CAR_MILEAGE[selected_car]), CAR_CONDITION[selected_car], _format_number(price), _format_number(MARKET[selected_car])]
	if current_location == 0:
		car_details.text = "АВТОМОБИЛЕЙ В ПАРКЕ: %s     УРОВЕНЬ ГАРАЖА: %d" % [("1" if owned_car >= 0 else "0"), garage_level]

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var header := PanelContainer.new()
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_top = 14
	header.offset_right = -18
	header.offset_bottom = 78
	root.add_child(header)
	_style_panel(header, Color("#11151b"), Color("#a72c36"))
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 22)
	header.add_child(header_row)
	var brand := Label.new()
	brand.text = "FREE UNION"
	brand.add_theme_font_size_override("font_size", 27)
	brand.add_theme_color_override("font_color", Color("#f34a52"))
	header_row.add_child(brand)
	var subtitle := Label.new()
	subtitle.text = "АВТОМОБИЛЬНЫЙ БИЗНЕС"
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color("#c5c9ce"))
	header_row.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)
	money_label = Label.new()
	money_label.add_theme_font_size_override("font_size", 23)
	money_label.add_theme_color_override("font_color", Color("#f3f3f3"))
	header_row.add_child(money_label)

	var nav := PanelContainer.new()
	nav.anchor_left = 0.0
	nav.anchor_top = 0.5
	nav.anchor_bottom = 0.5
	nav.offset_left = 18
	nav.offset_top = -190
	nav.offset_right = 230
	nav.offset_bottom = 190
	root.add_child(nav)
	_style_panel(nav, Color("#11151b"), Color("#343a43"))
	var nav_col := VBoxContainer.new()
	nav_col.add_theme_constant_override("separation", 8)
	nav.add_child(nav_col)
	for i in range(LOCATIONS.size()):
		var b := Button.new()
		b.text = LOCATIONS[i]
		b.custom_minimum_size = Vector2(190, 48)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_go_to_location.bind(i))
		nav_col.add_child(b)
		nav_buttons.append(b)

	var right := PanelContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 0.5
	right.anchor_bottom = 0.5
	right.offset_left = -360
	right.offset_top = -185
	right.offset_right = -18
	right.offset_bottom = 190
	root.add_child(right)
	_style_panel(right, Color("#11151b"), Color("#a72c36"))
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 12)
	right.add_child(right_col)
	location_label = Label.new()
	location_label.add_theme_font_size_override("font_size", 15)
	location_label.add_theme_color_override("font_color", Color("#ef555b"))
	right_col.add_child(location_label)
	car_title = Label.new()
	car_title.add_theme_font_size_override("font_size", 21)
	car_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(car_title)
	car_details = Label.new()
	car_details.add_theme_font_size_override("font_size", 14)
	car_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	car_details.custom_minimum_size = Vector2(300, 85)
	car_details.add_theme_color_override("font_color", Color("#c5c9ce"))
	right_col.add_child(car_details)
	var previous := Button.new()
	previous.text = "← ПРЕДЫДУЩИЙ АВТОМОБИЛЬ"
	previous.pressed.connect(_previous_car)
	right_col.add_child(previous)
	var next := Button.new()
	next.text = "СЛЕДУЮЩИЙ АВТОМОБИЛЬ →"
	next.pressed.connect(_next_car)
	right_col.add_child(next)
	var inspect := Button.new()
	inspect.text = "ОТКРЫТЬ КАРТОЧКУ И ДОКУМЕНТЫ"
	inspect.pressed.connect(_inspect_documents)
	right_col.add_child(inspect)
	var upgrade := Button.new()
	upgrade.text = "УЛУЧШИТЬ СОБСТВЕННЫЙ ГАРАЖ"
	upgrade.pressed.connect(_upgrade_garage)
	right_col.add_child(upgrade)
	var diagnose := Button.new()
	diagnose.text = "ДИАГНОСТИКА"
	diagnose.pressed.connect(_diagnose_car)
	right_col.add_child(diagnose)
	var repair := Button.new()
	repair.text = "РЕМОНТ"
	repair.pressed.connect(_repair_car)
	right_col.add_child(repair)
	action_panel = right_col

	var bottom := PanelContainer.new()
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = -270
	bottom.offset_top = -82
	bottom.offset_right = 270
	bottom.offset_bottom = -14
	root.add_child(bottom)
	_style_panel(bottom, Color("#11151b"), Color("#a72c36"))
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	bottom.add_child(bottom_row)
	_add_bottom_button(bottom_row, "КУПИТЬ", _buy_car)
	_add_bottom_button(bottom_row, "ПРОДАТЬ", _sell_car)
	_add_bottom_button(bottom_row, "ТАКСИ", _call_taxi)
	_add_bottom_button(bottom_row, "ЭВАКУАТОР", _call_tow)

	status_label = Label.new()
	status_label.anchor_left = 0.5
	status_label.anchor_right = 0.5
	status_label.anchor_top = 1.0
	status_label.anchor_bottom = 1.0
	status_label.offset_left = -330
	status_label.offset_top = -116
	status_label.offset_right = 330
	status_label.offset_bottom = -88
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("#f0d4d5"))
	root.add_child(status_label)

func _style_panel(panel: PanelContainer, bg: Color, border: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", style)

func _add_bottom_button(parent: HBoxContainer, caption: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(122, 48)
	b.pressed.connect(callback)
	parent.add_child(b)

func _go_to_location(index: int) -> void:
	current_location = index
	var colors := [Color("#101318"), Color("#111821"), Color("#17151a"), Color("#1a1216"), Color("#15191c"), Color("#17191b")]
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node and env_node.environment:
		env_node.environment.background_color = colors[index]
	location_label.text = LOCATIONS[index]
	match index:
		0: status_label.text = "ТВОЯ БАЗА. Здесь хранятся купленные автомобили и развивается компания."
		1: status_label.text = "АВТОСАЛОН. Выбирай машину из каталога и проверяй документы."
		2: status_label.text = "АУКЦИОН. Ставки, конкуренты и ограниченное время на покупку."
		3: status_label.text = "ТЮНИНГ-АТЕЛЬЕ. Внешний вид, колёса, окраска и доработки."
		4: status_label.text = "СЕРВИС. Диагностика, ремонт и оценка предстоящих расходов."
		5: status_label.text = "МАГАЗИН ЗАПЧАСТЕЙ. Подбор деталей под выбранный автомобиль."
	for i in range(nav_buttons.size()):
		nav_buttons[i].modulate = Color("#ff777d") if i == index else Color("#ffffff")
	_refresh()

func _previous_car() -> void:
	selected_car = (selected_car - 1 + CAR_NAMES.size()) % CAR_NAMES.size()
	_show_car()
	_refresh()

func _next_car() -> void:
	selected_car = (selected_car + 1) % CAR_NAMES.size()
	_show_car()
	_refresh()

func _inspect_documents() -> void:
	status_label.text = "ЭЛЕКТРОННОЕ ДОСЬЕ • %s • %d год • пробег %s км • ПТС: оригинал • владельцев: 2 • залог: не обнаружен (игровые данные)." % [CAR_NAMES[selected_car], CAR_YEARS[selected_car], _format_number(CAR_MILEAGE[selected_car])]

func _buy_car() -> void:
	if current_location == 0:
		status_label.text = "Это твоя база. Перейди в автосалон или на аукцион."
	elif current_location != 1 and current_location != 2:
		status_label.text = "Покупка доступна только в автосалоне или на аукционе."
	elif owned_car >= 0:
		status_label.text = "Сначала продай или отправь в ремонт автомобиль, который уже куплен."
	elif money < ASKING[selected_car]:
		status_label.text = "Недостаточно средств. Нужен капитал %s ₽." % _format_number(ASKING[selected_car])
	else:
		money -= ASKING[selected_car]
		owned_car = selected_car
		car_bought = true
		owned_condition = [78, 55, 72, 65, 60, 92][selected_car]
		owned_delivered = false
		service_done = false
		status_label.text = "СДЕЛКА ЗАКРЫТА. Автомобиль приобретён за %s ₽. Вызови эвакуатор, чтобы доставить его на базу." % _format_number(ASKING[selected_car])
	_save_game()
	_refresh()

func _sell_car() -> void:
	if owned_car < 0:
		status_label.text = "В гараже пока нет автомобиля для продажи."
	elif not owned_delivered:
		status_label.text = "Сначала доставь автомобиль на базу эвакуатором."
	else:
		var sale: int = int(MARKET[owned_car] * (0.55 + 0.45 * owned_condition / 100.0))
		money += sale
		status_label.text = "АВТОМОБИЛЬ ПРОДАН ЗА %s ₽. Сделка завершена." % _format_number(sale)
		owned_car = -1
		car_bought = false
		owned_delivered = false
		day += 1
	_save_game()
	_refresh()

func _diagnose_car() -> void:
	if current_location != 4 or owned_car < 0 or not owned_delivered:
		status_label.text = "Для диагностики доставь купленную машину и открой сервис."
		return
	var cost: int = (100 - owned_condition) * 1200
	status_label.text = "Состояние: %d%%. Полный ремонт: %s ₽." % [owned_condition, _format_number(cost)]

func _repair_car() -> void:
	if current_location != 4 or owned_car < 0 or not owned_delivered:
		status_label.text = "Ремонт доступен в сервисе после доставки машины."
		return
	if owned_condition >= 100:
		status_label.text = "Машина уже полностью исправна."
		return
	var cost: int = (100 - owned_condition) * 1200
	if money < cost:
		status_label.text = "Не хватает денег на ремонт: %s ₽." % _format_number(cost)
		return
	money -= cost
	owned_condition = 100
	day += 1
	status_label.text = "Ремонт завершён. Потрачено %s ₽." % _format_number(cost)
	_save_game()
	_refresh()

func _upgrade_garage() -> void:
	if current_location != 0:
		status_label.text = "Улучшать гараж можно только на собственной базе."
		return
	if garage_level >= 5:
		status_label.text = "Гараж уже достиг максимального, пятого уровня."
		return
	var upgrade_cost: int = garage_level * 150000
	if money < upgrade_cost:
		status_label.text = "Для улучшения гаража нужно %s ₽. Сейчас доступно %s ₽." % [_format_number(upgrade_cost), _format_number(money)]
		return
	money -= upgrade_cost
	garage_level += 1
	status_label.text = "ГАРАЖ УЛУЧШЕН ДО %d УРОВНЯ. Вместимость и престиж базы увеличены. Потрачено %s ₽." % [garage_level, _format_number(upgrade_cost)]
	_save_game()
	_show_car()
	_refresh()

func _call_taxi() -> void:
	if money < 700:
		status_label.text = "Недостаточно денег на такси. Поездка стоит 700 ₽."
		return
	money -= 700
	status_label.text = "Такси вызвано. Перемещение между локациями завершено. Списано 700 ₽."
	_save_game()
	_refresh()

func _call_tow() -> void:
	if owned_car < 0:
		status_label.text = "Эвакуатор вызывается только для перевозки купленного автомобиля."
		return
	if owned_delivered:
		status_label.text = "Автомобиль уже доставлен на базу."
		return
	if money < 4500:
		status_label.text = "Недостаточно денег на эвакуатор. Перевозка стоит 4 500 ₽."
		return
	money -= 4500
	owned_delivered = true
	status_label.text = "Эвакуатор доставил %s на базу FREE UNION. Списано 4 500 ₽." % CAR_NAMES[owned_car]
	current_location = 0
	_go_to_location(0)
	_save_game()
	_refresh()

func _process(delta: float) -> void:
	if is_instance_valid(car_model) and auto_rotate and not drag_active:
		car_model.rotate_y(delta * 0.22)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		drag_active = event.pressed
	elif event is InputEventScreenDrag and drag_active and is_instance_valid(car_model):
		car_model.rotate_y(event.relative.x * 0.008)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		drag_active = event.pressed
	elif event is InputEventMouseMotion and drag_active and is_instance_valid(car_model):
		car_model.rotate_y(event.relative.x * 0.008)

func _refresh() -> void:
	money_label.text = "КАПИТАЛ  %s ₽   •   ДЕНЬ %d" % [_format_number(money), day]
	if current_location == 0 and owned_car >= 0:
		car_title.text = "В ПАРКЕ: " + CAR_NAMES[owned_car]
		car_details.text = "СТАТУС  В СОБСТВЕННОСТИ\nОЦЕНОЧНАЯ ЦЕНА  %s ₽\nСОСТОЯНИЕ  %d%%" % [_format_number(MARKET[owned_car]), owned_condition]
	elif current_location != 0:
		location_label.text = LOCATIONS[current_location]

func _format_number(value: int) -> String:
	var raw := str(value)
	var formatted := ""
	for i in range(raw.length()):
		if i > 0 and (raw.length() - i) % 3 == 0:
			formatted += " "
		formatted += raw[i]
	return formatted

func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("career", "money", money)
	cfg.set_value("career", "day", day)
	cfg.set_value("career", "owned_car", owned_car)
	cfg.set_value("career", "garage_level", garage_level)
	cfg.set_value("career", "owned_condition", owned_condition)
	cfg.set_value("career", "owned_delivered", owned_delivered)
	cfg.save(SAVE_PATH)

func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		money = int(cfg.get_value("career", "money", 500000))
		day = int(cfg.get_value("career", "day", 1))
		owned_car = int(cfg.get_value("career", "owned_car", -1))
		garage_level = int(cfg.get_value("career", "garage_level", 1))
		owned_condition = int(cfg.get_value("career", "owned_condition", 100))
		owned_delivered = bool(cfg.get_value("career", "owned_delivered", owned_car >= 0))
