extends SceneTree

const TEST_ROOT := "res://.godot/test_runtime"
const PrismRepositoryClass := preload("res://scripts/prism_repository.gd")

var failures := 0
var assertions := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_project_resources_load()
	_test_simple_config_parser()
	_test_pack_metadata_parser()
	_test_prism_root_detection()
	_test_instance_loading()
	_remove_test_tree()

	if failures == 0:
		print("Pruebas completadas: %d aserciones correctas." % assertions)
	else:
		push_error("Pruebas fallidas: %d de %d aserciones." % [failures, assertions])

	quit(failures)


func _test_project_resources_load() -> void:
	_assert_not_null(load("res://scripts/prism_repository.gd"), "carga el repositorio de Prism")
	_assert_not_null(load("res://scripts/launcher.gd"), "carga el script del launcher")
	_assert_not_null(load("res://scripts/instance_card.gd"), "carga el script de tarjeta")
	_assert_not_null(load("res://scenes/Launcher.tscn"), "carga la escena principal")
	_assert_not_null(load("res://components/InstanceCard.tscn"), "carga la escena de tarjeta")


func _test_simple_config_parser() -> void:
	var config: Dictionary = PrismRepositoryClass.parse_simple_config(
		"# comentario\nname = Vanilla Plus\niconKey=pack=icon\nlinea-invalida\n"
	)

	_assert_equal(config.get("name"), "Vanilla Plus", "lee valores con espacios")
	_assert_equal(config.get("iconKey"), "pack=icon", "conserva signos igual en valores")
	_assert_equal(config.size(), 2, "ignora comentarios y líneas inválidas")


func _test_pack_metadata_parser() -> void:
	var fabric_pack := (
		'{"components":['
		+ '{"uid":"net.minecraft","version":"1.21.1"},'
		+ '{"uid":"net.fabricmc.fabric-loader","version":"0.16.0"}'
		+ "]}"
	)
	var vanilla_pack := '{"components":[{"uid":"net.minecraft","version":"1.20.4"}]}'

	_assert_equal(
		PrismRepositoryClass.parse_pack_metadata(fabric_pack),
		"1.21.1 · Fabric",
		"combina la versión de Minecraft y el loader"
	)
	_assert_equal(
		PrismRepositoryClass.parse_pack_metadata(vanilla_pack),
		"1.20.4",
		"muestra una instancia sin loader"
	)
	_assert_equal(
		PrismRepositoryClass.parse_pack_metadata("[]"),
		PrismRepositoryClass.DEFAULT_METADATA,
		"usa metadata predeterminada para estructuras inválidas"
	)


func _test_prism_root_detection() -> void:
	_remove_test_tree()
	var home_path := ProjectSettings.globalize_path(TEST_ROOT.path_join("home"))
	var prism_path := home_path.path_join(".local/share/PrismLauncher")
	DirAccess.make_dir_recursive_absolute(prism_path.path_join("instances"))

	_assert_equal(
		PrismRepositoryClass.find_root(home_path),
		prism_path,
		"detecta la instalación local de Prism Launcher"
	)
	_assert_equal(PrismRepositoryClass.find_root(""), "", "rechaza una ruta HOME vacía")


func _test_instance_loading() -> void:
	_remove_test_tree()
	var root_path := ProjectSettings.globalize_path(TEST_ROOT.path_join("prism"))
	var alpha_path := root_path.path_join("instances/alpha")
	var beta_path := root_path.path_join("instances/beta")
	DirAccess.make_dir_recursive_absolute(alpha_path)
	DirAccess.make_dir_recursive_absolute(beta_path)
	DirAccess.make_dir_recursive_absolute(root_path.path_join("icons"))

	_write_file(alpha_path.path_join("instance.cfg"), "name=Alpha Pack\niconKey=alpha\n")
	_write_file(
		alpha_path.path_join("mmc-pack.json"),
		'{"components":[{"uid":"net.minecraft","version":"1.21.1"},'
		+ '{"uid":"net.neoforged","version":"21.1.0"}]}'
	)
	_write_file(beta_path.path_join("instance.cfg"), "name=Beta Pack\n")
	_write_file(root_path.path_join("icons/alpha.png"), "icon")

	var repository: RefCounted = PrismRepositoryClass.new(root_path)
	var instances: Array[Dictionary] = repository.load_instances()

	_assert_equal(instances.size(), 2, "carga todas las instancias")
	_assert_equal(instances[0].get("id"), "alpha", "ordena instancias por identificador")
	_assert_equal(instances[0].get("name"), "Alpha Pack", "usa el nombre configurado")
	_assert_equal(instances[0].get("metadata"), "1.21.1 · NeoForge", "lee metadata del pack")
	_assert_equal(
		instances[0].get("icon_path"),
		root_path.path_join("icons/alpha.png"),
		"encuentra iconos con extensión"
	)
	_assert_equal(
		instances[1].get("metadata"),
		PrismRepositoryClass.DEFAULT_METADATA,
		"usa metadata predeterminada cuando falta el pack"
	)
	_assert_equal(
		instances[1].get("icon_path"),
		PrismRepositoryClass.DEFAULT_ICON_PATH,
		"usa el icono predeterminado cuando falta uno personalizado"
	)


func _write_file(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)

	if file == null:
		failures += 1
		push_error("No se pudo crear el fixture: " + path)
		return

	file.store_string(contents)


func _remove_test_tree() -> void:
	var absolute_path := ProjectSettings.globalize_path(TEST_ROOT)

	if not absolute_path.ends_with("/.godot/test_runtime"):
		push_error("Se rechazó una ruta de limpieza insegura: " + absolute_path)
		failures += 1
		return

	_remove_directory_recursive(absolute_path)


func _remove_directory_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return

	var directory := DirAccess.open(path)

	if directory == null:
		return

	directory.list_dir_begin()
	var entry_name := directory.get_next()

	while not entry_name.is_empty():
		var entry_path := path.path_join(entry_name)

		if directory.current_is_dir():
			_remove_directory_recursive(entry_path)
		else:
			DirAccess.remove_absolute(entry_path)

		entry_name = directory.get_next()

	directory.list_dir_end()
	DirAccess.remove_absolute(path)


func _assert_equal(actual: Variant, expected: Variant, description: String) -> void:
	assertions += 1

	if actual == expected:
		return

	failures += 1
	push_error("%s: se esperaba %s y se obtuvo %s" % [description, expected, actual])


func _assert_not_null(actual: Variant, description: String) -> void:
	assertions += 1

	if actual != null:
		return

	failures += 1
	push_error(description + ": se obtuvo un valor nulo")
