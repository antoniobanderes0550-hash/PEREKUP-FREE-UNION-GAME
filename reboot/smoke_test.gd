extends SceneTree
func _initialize():
	call_deferred("_run")

func _run():
	var scene = load("res://reboot/main.tscn").instantiate()
	scene.save_path = "user://perekup_smoke_test.json"
	if FileAccess.file_exists(scene.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	root.add_child(scene)
	await process_frame
	await process_frame
	assert(scene.current_page == "Главная")
	assert(scene.stage.turntable.get_child_count() == 1)
	var car = scene.stage.turntable.get_child(0)
	var meshes = car.find_children("*", "MeshInstance3D", true, false)
	assert(meshes.size() > 100)
	var bounds := AABB()
	var first := true
	for mesh in meshes:
		if not mesh.visible:
			continue
		var b: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
	print("Car meshes: ", meshes.size(), " / bounds: ", bounds)
	assert(bounds.size.x > 4.5 and bounds.size.x < 5.5)
	assert(scene.hero.visible)
	for p in scene.PAGES:
		scene._navigate(p)
		await process_frame
		assert(scene.current_page == p)
		assert(scene.hero.visible == (p == "Главная"))
	scene._navigate("Авторынок")
	var listing: Dictionary = scene.listings[0]
	var price: int = listing.price
	var before: int = scene.cash
	scene._buy(listing, price)
	assert(scene.cash == before-price and scene.inventory.size()==1)
	scene._repair(scene.inventory[0])
	assert(scene.cash == before-price-20000 and scene.inventory[0].condition == 97)
	var sale: int = scene._sale_price(scene.inventory[0])
	scene._sell(scene.inventory[0])
	assert(scene.cash == before-price-20000+sale and scene.inventory.is_empty())
	assert(FileAccess.file_exists(scene.save_path))
	var test_cash: int = scene.cash
	scene.cash = 0
	scene._load_progress()
	assert(scene.cash == test_cash)
	scene._navigate("Главная")
	await process_frame
	print("PASS: all tabs, loaded 3D BMW, buy/repair/sell, persistence")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.save_path))
	quit()
