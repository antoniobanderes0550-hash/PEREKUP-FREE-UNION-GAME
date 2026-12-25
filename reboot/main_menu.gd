extends Control
const Premium = preload("res://reboot/premium_theme.gd")
var cash: int = 500000
var hud: Label
var inventory: Array = []
var listings: Array = [
	{"name":"BMW 320i E46","price":290000,"value":350000,"condition":72},
	{"name":"Mercedes-Benz C180 W203","price":245000,"value":310000,"condition":65},
	{"name":"Toyota Corolla E120","price":180000,"value":230000,"condition":80},
	{"name":"Volkswagen Golf IV","price":145000,"value":195000,"condition":60}
]
var rows: VBoxContainer
var current_page: String
var dashboard: HBoxContainer
var stats: VBoxContainer
var page: Label
var detail: Label
var preview: SubViewportContainer

func _ready() -> void:
	theme = Premium.build()
	var bg := ColorRect.new()
	bg.color = Color("#10151c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 24
	root.offset_bottom = -24
	add_child(root)
	var nav := VBoxContainer.new()
	nav.custom_minimum_size.x = 330
	nav.add_theme_constant_override("separation", 7)
	root.add_child(nav)
	var logo := Label.new()
	logo.text = "ПЕРЕКУП\nFREE UNION\nСимулятор автобизнеса"
	logo.theme_type_variation = "HeroTitle"
	nav.add_child(logo)
	for name_text in ["Главная", "Авторынок", "Аукцион", "Мой гараж", "Сервис и ремонт", "Бизнес и развитие", "Задания", "Настройки"]:
		var b := Button.new()
		b.text = "Продолжить игру" if name_text == "Главная" else name_text
		b.custom_minimum_size.y = 58
		b.pressed.connect(_navigate.bind(name_text))
		nav.add_child(b)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	hud = Label.new()
	hud.text = "День 1     •     Баланс: 500 000 ₽     •     Уровень 1"
	body.add_child(hud)
	page = Label.new()
	page.theme_type_variation = "HeroTitle"
	body.add_child(page)
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(frame)
	var content := VBoxContainer.new()
	frame.add_child(content)
	detail = Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(detail)
	rows = VBoxContainer.new()
	content.add_child(rows)
	preview = SubViewportContainer.new()
	preview.stretch = true
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(preview)
	stats = VBoxContainer.new()
	content.add_child(stats)
	dashboard = HBoxContainer.new()
	body.add_child(dashboard)
	for entry in [["Новые объявления", "Авторынок"], ["Динамика цен", "Бизнес и развитие"], ["События и бонусы", "Задания"]]:
		var tile := Button.new()
		tile.text = entry[0]
		tile.custom_minimum_size.y = 80
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.pressed.connect(_navigate.bind(entry[1]))
		dashboard.add_child(tile)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(5, 3, 7)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var light := DirectionalLight3D.new()
	stage.add_child(light)
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.5
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#303b47")
	mat.metallic = 0.5
	floor_mesh.material_override = mat
	stage.add_child(floor_mesh)
	_navigate("Главная")

func _navigate(destination: String) -> void:
	current_page = destination
	page.text = destination
	hud.text = "Баланс: %s ₽     •     Автомобилей: %s" % [cash, inventory.size()]
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	preview.visible = destination == "Главная"
	dashboard.visible = destination == "Главная"
	stats.visible = destination == "Главная"
	for child in stats.get_children():
		stats.remove_child(child)
		child.queue_free()
	if destination == "Главная":
		var summary := Label.new()
		summary.text = "Мой автопарк: %s   •   Репутация: 0%%" % inventory.size()
		stats.add_child(summary)
	detail.text = ""
	match destination:
		"Главная":
			detail.text = "Ваш бизнес • Покупайте, ремонтируйте и продавайте автомобили."

		"Авторынок", "Аукцион":
			detail.text = "Доступные объявления" if destination == "Авторынок" else "Моментальные ставки • скидка 5%"
			for car in listings:
				var cost: int = car.price if destination == "Авторынок" else int(car.price * 0.95)
				_action("%s | %s ₽ | состояние %s%%" % [car.name, cost, car.condition], _buy.bind(car, cost))
		"Мой гараж", "Сервис и ремонт":
			detail.text = "Автомобилей в собственности: %s" % inventory.size()
			for car in inventory:
				if destination == "Мой гараж":
					_action("Продать %s за %s ₽" % [car.name, _sale_price(car)], _sell.bind(car))
				else:
					_action("Ремонт %s | 20 000 ₽ | %s%%" % [car.name, car.condition], _repair.bind(car))
		"Бизнес и развитие":
			detail.text = "Капитал: %s ₽ • Автопарк: %s" % [cash, inventory.size()]
		"Задания":
			detail.text = "Первый автомобиль: купите машину на авторынке."
			_action("Открыть авторынок", _navigate.bind("Авторынок"))
		"Настройки":
			detail.text = "Автономный режим • Русский язык"

func _action(caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 60
	button.pressed.connect(callback)
	rows.add_child(button)

func _buy(car: Dictionary, cost: int) -> void:
	if cash < cost:
		detail.text = "Недостаточно средств"
		return
	cash -= cost
	inventory.append(car.duplicate())
	listings.erase(car)
	_navigate("Мой гараж")

func _sale_price(car: Dictionary) -> int:
	return int(car.value * (0.6 + float(car.condition) * 0.004))

func _sell(car: Dictionary) -> void:
	cash += _sale_price(car)
	inventory.erase(car)
	listings.append(car)
	_navigate("Мой гараж")

func _repair(car: Dictionary) -> void:
	if cash < 20000 or car.condition >= 100:
		detail.text = "Ремонт недоступен"
		return
	cash -= 20000
	car.condition = mini(100, car.condition + 25)
	_navigate("Сервис и ремонт")
