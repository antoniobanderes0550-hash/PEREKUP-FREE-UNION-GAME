extends SubViewportContainer
## Isolated presentation scene. The car is a display model, not player inventory.
const CAR_PATH = "res://assets/cars/bmw_m5_f90.glb"
var turntable: Node3D
var viewport_3d: SubViewport
var dragging := false
var rotate_automatically := true
var idle_time := 0.0

func _ready() -> void:
	stretch = true
	stretch_shrink = 1
	mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_3d = SubViewport.new()
	viewport_3d.own_world_3d = true
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport_3d.msaa_3d = Viewport.MSAA_2X
	add_child(viewport_3d)
	var stage := Node3D.new()
	viewport_3d.add_child(stage)
	var env := Environment.new()
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = _studio_panorama()
	sky.sky_material = panorama
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111c2d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	var world := WorldEnvironment.new()
	world.environment = env
	stage.add_child(world)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(6.6, 2.5, 5.9)
	camera.fov = 39.0
	camera.look_at(Vector3(0.0, 0.88, 0.0))
	camera.current = true
	_light(stage, Vector3(-48, -35, 0), Color("#ffdfac"), 1.35, true)
	_light(stage, Vector3(-25, 150, 0), Color("#b9d9ff"), 1.65, false)
	_light(stage, Vector3(-68, 60, 0), Color("#f3f5fe"), 0.7, false)
	_room(stage)
	turntable = Node3D.new()
	stage.add_child(turntable)
	if ResourceLoader.exists(CAR_PATH):
		var packed := load(CAR_PATH) as PackedScene
		if packed:
			var car := packed.instantiate() as Node3D
			turntable.add_child(car)
			_finish_car(car)
	else:
		push_warning("BMW model not found: " + CAR_PATH)
	set_process(true)

func _studio_panorama() -> ImageTexture:
	# Equirectangular light rig for coherent metallic reflections in Compatibility.
	var img := Image.create(512, 256, false, Image.FORMAT_RGB8)
	for y in range(256):
		var h := float(y) / 255.0
		for x in range(512):
			var u := float(x) / 511.0
			var c := Color("#2e4056").lerp(Color("#121923"), h)
			if h > 0.51:
				c = Color("#24262c").lerp(Color("#14151a"), (h - 0.51) * 2.0)
			if h > 0.22 and h < 0.29 and (u < 0.23 or (u > 0.42 and u < 0.68)):
				c = Color("#ffe3b5")
			elif h > 0.33 and h < 0.49 and u > 0.73 and u < 0.91:
				c = Color("#a6c9ee")
			elif h > 0.39 and h < 0.43 and u > 0.10 and u < 0.39:
				c = Color("#ded7c8")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _finish_car(car: Node3D) -> void:
	for item in car.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		if "gauge_emissive_001" in mesh.name:
			# Export has a misplaced, nearly zero-width gauge extending 8m.
			mesh.hide()
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var old := mesh.get_active_material(surface)
			if old is StandardMaterial3D and old.resource_name == "Carpaint":
				var paint := old.duplicate() as StandardMaterial3D
				paint.albedo_texture = null
				paint.albedo_color = Color("#222831")
				paint.metallic = 0.82
				paint.roughness = 0.19
				paint.clearcoat_enabled = true
				paint.clearcoat = 0.9
				paint.clearcoat_roughness = 0.13
				mesh.set_surface_override_material(surface, paint)
	car.position.y = -0.015

func _light(parent: Node3D, angles: Vector3, tint: Color, energy: float, shadows: bool) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.shadow_enabled = shadows
	parent.add_child(lamp)

func _material(color: Color, metal := 0.0, roughness := 0.6, glow := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = roughness
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _box(parent: Node3D, pos: Vector3, dims: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dims
	node.mesh = shape
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node

func _room(stage: Node3D) -> void:
	var floor := _material(Color("#30353d"), 0.35, 0.27)
	_box(stage, Vector3(0, -0.09, 0), Vector3(24, 0.16, 20), floor)
	var seam := _material(Color("#22262c"), 0.0, 0.8)
	for x in range(-10, 12, 2):
		_box(stage, Vector3(x, 0.0, 0), Vector3(0.012, 0.006, 19), seam)
	for z in range(-8, 10, 2):
		_box(stage, Vector3(0, 0.0, z), Vector3(23, 0.006, 0.012), seam)
	var wall := _material(Color("#15191f"), 0.22, 0.75)
	var frame := _material(Color("#131820"), 0.35, 0.33)
	var warm := _material(Color("#f2c276"), 0.0, 0.4, true)
	var cool := _material(Color("#6387b4"), 0.0, 0.4, true)
	_box(stage, Vector3(-8.8, 3.1, 0), Vector3(0.3, 6.4, 20), wall)
	_box(stage, Vector3(0, 6.1, 0), Vector3(18, 0.25, 18), wall)
	_box(stage, Vector3(0, 0.23, -7.0), Vector3(18, 0.5, 0.3), wall)
	_box(stage, Vector3(0, 5.8, -7.0), Vector3(18, 0.6, 0.4), wall)
	for x in range(-9, 10, 3):
		_box(stage, Vector3(x, 3.0, -7), Vector3(0.15, 5.5, 0.35), frame)
	_box(stage, Vector3(0, 3.8, -7), Vector3(18, 0.1, 0.35), frame)
	for x in [-5.0, 0.0, 5.0]:
		_box(stage, Vector3(x, 5.8, -1.5), Vector3(0.14, 0.09, 7.5), warm)
	_box(stage, Vector3(-8.58, 3.7, 0), Vector3(0.04, 0.07, 13), warm)
	_box(stage, Vector3(-8.58, 0.12, 0), Vector3(0.08, 0.05, 14), warm)
	# Distant city silhouette, with deterministic rows of lit windows.
	var rng := RandomNumberGenerator.new()
	rng.seed = 141
	for i in range(14):
		var x := -23.0 + i * 3.5
		var h := rng.randf_range(3.2, 10.0)
		var z := -14.0 - rng.randf_range(0.0, 2.5)
		_box(stage, Vector3(x, h * 0.5 - 1.0, z), Vector3(2.8, h, 2.4), _material(Color("#202d42"), 0.0, 1.0, true))
		for row in range(int(h / 0.75)):
			for col in range(3):
				if rng.randf() > 0.54:
					_box(stage, Vector3(x - 0.85 + 0.85 * col, row * 0.75 - 0.4, z + 1.22), Vector3(0.22, 0.14, 0.025), warm if rng.randf() < 0.26 else cool)

func _process(delta: float) -> void:
	if turntable == null or not is_visible_in_tree():
		return
	if not dragging:
		idle_time += delta
		if rotate_automatically and idle_time > 2.0:
			turntable.rotate_y(delta * 0.12)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		idle_time = 0.0
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		turntable.rotate_y(-event.relative.x * 0.009)
		accept_event()
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		idle_time = 0.0
		accept_event()
	elif event is InputEventScreenDrag:
		turntable.rotate_y(-event.relative.x * 0.009)
		idle_time = 0.0
		accept_event()
