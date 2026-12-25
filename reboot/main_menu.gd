extends Control
const Premium = preload("res://reboot/premium_theme.gd")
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
	nav.custom_minimum_size.x = 290
	root.add_child(nav)
	var logo := Label.new()
	logo.text = "ПЕРЕКУП\nFREE UNION"
	logo.theme_type_variation = "HeroTitle"
	nav.add_child(logo)
	for name_text in ["Главная", "Авторынок", "Аукцион", "Мой гараж", "Сервис и ремонт", "Бизнес и развитие", "Настройки"]:
		var b := Button.new()
		b.text = name_text
		b.custom_minimum_size.y = 58
		b.pressed.connect(_navigate.bind(name_text))
		nav.add_child(b)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var hud := Label.new()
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
	preview = SubViewportContainer.new()
	preview.stretch = true
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(preview)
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
	page.text = destination
	preview.visible = destination == "Главная" or destination == "Мой гараж"
	var descriptions := {"Главная": "Добро пожаловать. 3D-площадка ожидает автомобиль.", "Авторынок": "Каталог объявлений готовится к подключению.", "Аукцион": "Торги пока недоступны.", "Мой гараж": "Ваш автопарк пока пуст.", "Сервис и ремонт": "Модуль сервиса пока не подключён.", "Бизнес и развитие": "Статистика бизнеса пока недоступна.", "Настройки": "Настройки будут добавлены в следующей версии."}
	detail.text = descriptions.get(destination, "")
	Premium.reveal(detail)
