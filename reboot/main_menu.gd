extends Control
const Premium = preload("res://reboot/premium_theme.gd")
const CarStage = preload("res://reboot/car_stage.gd")
const GOLD = Color("#e5b959")
const INK = Color("#f4f1e9")
const MUTED = Color("#a4a9b0")
const PAGES = ["Главная", "Авторынок", "Аукцион", "Мой гараж", "Сервис и ремонт", "Бизнес и развитие", "Задания", "Настройки"]
const ICONS = ["▶", "▰", "◆", "▣", "⚙", "▤", "☷", "⚙"]
var save_path := "user://perekup_progress.json"
var cash: int = 500000
var inventory: Array = []
var listings: Array = [
	{"name":"BMW 320i E46","price":290000,"value":350000,"condition":72},
	{"name":"Mercedes-Benz C180 W203","price":245000,"value":310000,"condition":65},
	{"name":"Toyota Corolla E120","price":180000,"value":230000,"condition":80},
	{"name":"Volkswagen Golf IV","price":145000,"value":195000,"condition":60}
]
var sold := 0
var trades := 0
var auto_rotate := true
var current_page := ""
var nav_buttons: Array[Button] = []
var hud_cash: Label
var hud_level: Label
var hud_day: Label
var hud_rep: Label
var hud_fleet: Label
var rep_bar: ProgressBar
var level_bar: ProgressBar
var hero: Control
var secondary: PanelContainer
var rows: VBoxContainer
var detail: Label
var title: Label
var stage: SubViewportContainer
var market_tile: Button

func _ready() -> void:
	_load_progress()
	theme = Premium.build()
	var background := ColorRect.new()
	background.color = Color("#0a0d12")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	# Main stage: genuinely interactive 3D, under the HUD.
	hero = Control.new()
	hero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero)
	stage = CarStage.new()
	_place(hero, stage, Rect2(338, 0, 942, 720))
	stage.rotate_automatically = auto_rotate
	# Side navigation remains accessible on every screen.
	var nav_back := Panel.new()
	nav_back.add_theme_stylebox_override("panel", _box(Color("#101317"), Color("#524332"), 0))
	_place(self, nav_back, Rect2(0, 0, 338, 720))
	var rail := ColorRect.new()
	rail.color = Color("#b8904a")
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(self, rail, Rect2(337, 0, 1, 720))
	var brand := _label("ПЕРЕКУП", 43, INK, true)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(self, brand, Rect2(12, 24, 314, 57))
	var subbrand := _label("F R E E  U N I O N", 22, GOLD, true)
	subbrand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(self, subbrand, Rect2(12, 78, 314, 33))
	var tagline := _label("Симулятор автобизнеса", 15, MUTED)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(self, tagline, Rect2(12, 119, 314, 24))
	for i in range(PAGES.size()):
		var b := _button("%s    %s" % [ICONS[i], "Продолжить игру" if i == 0 else PAGES[i]], 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_press_nav.bind(PAGES[i]))
		_place(self, b, Rect2(18, 166 + i * 61, 302, 53))
		nav_buttons.append(b)
	_label_in(self, "ПЕРЕКУП • FREE UNION", Rect2(22, 678, 294, 20), 12, MUTED)
	# Screen HUD has real game values, never the example mockup values.
	hud_day = _stat(self, Rect2(356, 16, 235, 64), "День", "1")
	hud_cash = _stat(self, Rect2(602, 16, 357, 64), "Баланс", "500 000 ₽")
	hud_level = _stat(self, Rect2(970, 16, 294, 64), "Уровень", "1")
	level_bar = _progress(self, Rect2(984, 68, 266, 5))
	hud_fleet = _stat(hero, Rect2(1035, 102, 229, 65), "Мой автопарк", "0")
	hud_rep = _stat(hero, Rect2(1035, 178, 229, 70), "Репутация", "0%")
	rep_bar = _progress(hero, Rect2(1049, 235, 200, 5))
	var car_title := _label("BMW M5 F90", 22, INK, true)
	_place(hero, car_title, Rect2(360, 531, 310, 36))
	_label_in(hero, "Проведите по автомобилю для обзора 360°", Rect2(360, 565, 465, 28), 13, Color("#d9dbe0"))
	market_tile = _tile("Новые объявления", "4 предложения", Rect2(356, 608, 293, 91), "Авторынок")
	_tile("Динамика цен", "Капитал и статистика", Rect2(660, 608, 293, 91), "Бизнес и развитие")
	_tile("События и бонусы", "Развитие бизнеса", Rect2(964, 608, 300, 91), "Задания")
	secondary = PanelContainer.new()
	secondary.add_theme_stylebox_override("panel", _box(Color("#13181f"), Color("#343c49"), 16, 21))
	_place(self, secondary, Rect2(356, 96, 908, 604))
	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 14)
	secondary.add_child(container)
	title = _label("", 33, INK, true)
	container.add_child(title)
	detail = _label("", 18, MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(detail)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	container.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	scroll.add_child(rows)
	_navigate("Главная")

func _place(parent: Control, child: Control, r: Rect2) -> void:
	parent.add_child(child)
	child.anchor_left = r.position.x / 1280.0
	child.anchor_top = r.position.y / 720.0
	child.anchor_right = r.end.x / 1280.0
	child.anchor_bottom = r.end.y / 720.0
	child.offset_left = 0
	child.offset_right = 0
	child.offset_top = 0
	child.offset_bottom = 0

func _box(fill: Color, edge: Color, radius: int = 10, margin: int = 14) -> StyleBoxFlat:
	var style := Premium.panel(fill, edge, radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style

func _label(value: String, size: int, tint: Color, bold := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	if bold:
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Roboto", "Noto Sans", "DejaVu Sans"])
		font.font_weight = 700
		label.add_theme_font_override("font", font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _label_in(parent: Control, value: String, r: Rect2, size: int, tint: Color) -> Label:
	var label := _label(value, size, tint)
	_place(parent, label, r)
	return label

func _button(value: String, size: int) -> Button:
	var b := Button.new()
	b.text = value
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _box(Color("#171b21"), Color("#3a3e43")))
	b.add_theme_stylebox_override("hover", _box(Color("#2a2721"), GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color("#4b3920"), GOLD))
	b.add_theme_color_override("font_pressed_color", INK)
	return b

func _stat(parent: Control, r: Rect2, key: String, value: String) -> Label:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _box(Color("#101319e9"), Color("#73603f"), 10, 10))
	_place(parent, card, r)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	card.add_child(v)
	v.add_child(_label(key, 13, MUTED))
	var label := _label(value, 22, INK, true)
	v.add_child(label)
	return label

func _progress(parent: Control, r: Rect2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _box(Color("#2b3037"), Color("#2b3037"), 3, 0))
	bar.add_theme_stylebox_override("fill", _box(GOLD, GOLD, 3, 0))
	_place(parent, bar, r)
	return bar

func _tile(heading: String, subtitle: String, r: Rect2, target: String) -> Button:
	var b := _button("", 16)
	b.add_theme_stylebox_override("normal", _box(Color("#13171deF"), Color("#b08a4c"), 12))
	_place(hero, b, r)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 15
	v.offset_top = 13
	v.offset_right = -12
	v.add_theme_constant_override("separation", 4)
	b.add_child(v)
	v.add_child(_label(heading, 19, INK, true))
	v.add_child(_label(subtitle, 13, GOLD))
	b.pressed.connect(_navigate.bind(target))
	return b

func _money(amount: int) -> String:
	var raw := str(amount)
	var formatted := ""
	for i in range(raw.length()):
		if i > 0 and (raw.length() - i) % 3 == 0:
			formatted += " "
		formatted += raw[i]
	return formatted + " ₽"

func _update_hud() -> void:
	hud_cash.text = _money(cash)
	hud_level.text = str(1 + int(sold / 3.0))
	hud_day.text = str(1 + int(trades / 4.0))
	hud_fleet.text = str(inventory.size())
	hud_rep.text = "%s%%" % mini(sold * 10, 100)
	rep_bar.value = mini(sold * 10, 100)
	level_bar.value = (sold % 3) * 100.0 / 3.0
	var tile_v := market_tile.get_child(0)
	tile_v.get_child(1).text = "Предложений: %s" % listings.size()

func _press_nav(destination: String) -> void:
	if destination == "Главная" and current_page == "Главная":
		_navigate("Авторынок")
	else:
		_navigate(destination)

func _navigate(destination: String) -> void:
	current_page = destination
	nav_buttons[0].text = "▶    Продолжить игру" if destination == "Главная" else "◀    Главная"
	hero.visible = destination == "Главная"
	secondary.visible = destination != "Главная"
	for i in range(nav_buttons.size()):
		var selected: bool = PAGES[i] == destination
		nav_buttons[i].add_theme_stylebox_override("normal", _box(Color("#382b19") if selected else Color("#171b21"), GOLD if selected else Color("#3a3e43")))
		nav_buttons[i].add_theme_color_override("font_color", GOLD if selected else INK)
	_update_hud()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	detail.text = ""
	title.text = destination
	match destination:
		"Авторынок", "Аукцион":
			detail.text = "Выбирайте автомобили для перепродажи" if destination == "Авторынок" else "Моментальные ставки • скидка 5%"
			for car in listings:
				var cost: int = car.price if destination == "Авторынок" else int(car.price * 0.95)
				_action("%s   |   %s   |   Состояние %s%%" % [car.name, _money(cost), car.condition], _buy.bind(car, cost))
			if listings.is_empty():
				detail.text = "Все предложения выкуплены. Продайте машину, чтобы вернуть её на рынок."
		"Мой гараж", "Сервис и ремонт":
			detail.text = "Автомобилей в собственности: %s" % inventory.size()
			for car in inventory:
				if destination == "Мой гараж":
					_action("Продать %s   |   %s" % [car.name, _money(_sale_price(car))], _sell.bind(car))
				else:
					_action("Ремонт %s   |   20 000 ₽   |   %s%%" % [car.name, car.condition], _repair.bind(car))
			if inventory.is_empty():
				_action("Найти автомобиль", _navigate.bind("Авторынок"))
		"Бизнес и развитие":
			var net := cash
			for car in inventory:
				net += _sale_price(car)
			detail.text = "Капитал: %s   •   Продано: %s" % [_money(net), sold]
			_action("Открыть гараж", _navigate.bind("Мой гараж"))
		"Задания":
			detail.text = "Первая сделка — купите автомобиль." if trades == 0 else "Первая сделка совершена. Следующая цель — перепродажа с прибылью."
			_action("Открыть авторынок", _navigate.bind("Авторынок"))
		"Настройки":
			detail.text = "Игра работает автономно. Прогресс сохраняется после сделок.\n3D-модель BMW: Res1n, CC BY 4.0; оптимизирована для игры."
			_action("Автовращение автомобиля: %s" % ("Включено" if auto_rotate else "Выключено"), _toggle_rotation)
			_action("На главный экран", _navigate.bind("Главная"))

func _action(caption: String, callback: Callable) -> void:
	var button := _button(caption, 18)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 60
	button.pressed.connect(callback)
	rows.add_child(button)

func _toggle_rotation() -> void:
	auto_rotate = not auto_rotate
	stage.rotate_automatically = auto_rotate
	_save_progress()
	_navigate("Настройки")

func _buy(car: Dictionary, cost: int) -> void:
	if cash < cost:
		detail.text = "Недостаточно средств"
		return
	cash -= cost
	inventory.append(car.duplicate())
	listings.erase(car)
	trades += 1
	_save_progress()
	_navigate("Мой гараж")

func _sale_price(car: Dictionary) -> int:
	return int(car.value * (0.6 + float(car.condition) * 0.004))

func _sell(car: Dictionary) -> void:
	cash += _sale_price(car)
	inventory.erase(car)
	listings.append(car)
	sold += 1
	trades += 1
	_save_progress()
	_navigate("Мой гараж")

func _repair(car: Dictionary) -> void:
	if cash < 20000 or car.condition >= 100:
		detail.text = "Ремонт недоступен"
		return
	cash -= 20000
	car.condition = mini(100, car.condition + 25)
	_save_progress()
	_navigate("Сервис и ремонт")

func _save_progress() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"cash":cash,"inventory":inventory,"listings":listings,"sold":sold,"trades":trades,"auto_rotate":auto_rotate}))

func _load_progress() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if data is Dictionary and data.get("inventory") is Array and data.get("listings") is Array:
		cash = int(data.get("cash", cash))
		inventory = data["inventory"]
		listings = data["listings"]
		sold = int(data.get("sold", 0))
		trades = int(data.get("trades", 0))
		auto_rotate = bool(data.get("auto_rotate", true))
