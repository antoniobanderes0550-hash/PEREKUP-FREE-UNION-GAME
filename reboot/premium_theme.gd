extends RefCounted

static func panel(fill: Color, edge: Color, radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s

static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	var ink := Color("#edf2f7")
	var accent := Color("#d9b778")
	var edge := Color("#34404e")
	t.set_color("font_color", "Label", ink)
	t.set_color("font_color", "Button", ink)
	t.set_color("font_hover_color", "Button", accent)
	t.set_color("font_pressed_color", "Button", Color("#10151c"))
	t.set_stylebox("normal", "Button", panel(Color("#202a36"), edge))
	t.set_stylebox("hover", "Button", panel(Color("#303e4d"), accent))
	t.set_stylebox("pressed", "Button", panel(accent, accent))
	t.set_stylebox("disabled", "Button", panel(Color("#171d25"), Color("#252c35")))
	t.set_stylebox("focus", "Button", panel(Color(0, 0, 0, 0), accent))
	t.set_stylebox("panel", "PanelContainer", panel(Color("#19212b"), edge))
	t.set_stylebox("normal", "LineEdit", panel(Color("#101820"), edge))
	t.set_color("font_color", "LineEdit", ink)
	t.set_constant("separation", "VBoxContainer", 16)
	t.set_constant("separation", "HBoxContainer", 12)
	t.set_type_variation("HeroTitle", "Label")
	t.set_font_size("font_size", "HeroTitle", 42)
	t.set_type_variation("MutedLabel", "Label")
	t.set_color("font_color", "MutedLabel", Color("#a2afbd"))
	return t

static func reveal(control: Control) -> void:
	control.modulate.a = 0.0
	var tween := control.create_tween()
	tween.tween_property(control, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
