extends Control

@export var instance_card_scene: PackedScene

@onready var cards_scroll: ScrollContainer = get_node_or_null(
	"%CardsScroll"
) as ScrollContainer

@onready var cards_row: HBoxContainer = get_node_or_null(
	"%CardsRow"
) as HBoxContainer

@onready var status_label: Label = get_node_or_null(
	"%StatusLabel"
) as Label

var prism_root: String = ""

var active_process_id: int = -1

func _process(_delta: float) -> void:
	if active_process_id == -1:
		return

	if OS.is_process_running(active_process_id):
		return

	active_process_id = -1
	set_status("Selecciona una instancia.")
	
func _ready() -> void:
	if not _validate_required_nodes():
		return

	prism_root = find_prism_root()

	if prism_root.is_empty():
		set_status("No se encontró Prism Launcher.")
		return

	load_prism_instances()

	await get_tree().process_frame

	configure_card_navigation()
	focus_first_card()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()

func _validate_required_nodes() -> bool:
	var valid: bool = true

	if cards_scroll == null:
		push_error(
			"No se encontró %CardsScroll. "
			+ "Activa 'Access as Unique Name' en ese nodo."
		)
		valid = false

	if cards_row == null:
		push_error(
			"No se encontró %CardsRow. "
			+ "Activa 'Access as Unique Name' en ese nodo."
		)
		valid = false

	if status_label == null:
		push_error(
			"No se encontró %StatusLabel. "
			+ "Crea el nodo o activa 'Access as Unique Name'."
		)
		valid = false

	return valid

func set_status(message: String) -> void:
	if status_label == null:
		print(message)
		return

	status_label.text = message

func find_prism_root() -> String:
	var home: String = OS.get_environment("HOME")

	var candidates: Array[String] = [
		home.path_join(
			".var/app/org.prismlauncher.PrismLauncher/"
			+ "data/PrismLauncher"
		),
		home.path_join(".local/share/PrismLauncher")
	]

	for candidate: String in candidates:
		var instances_path: String = candidate.path_join(
			"instances"
		)

		if DirAccess.dir_exists_absolute(instances_path):
			return candidate

	return ""

func load_prism_instances() -> void:
	if cards_row == null:
		return

	clear_cards()

	var instances_path: String = prism_root.path_join(
		"instances"
	)

	if not DirAccess.dir_exists_absolute(instances_path):
		set_status("No se encontró la carpeta de instancias.")
		return

	var instance_ids: PackedStringArray = (
		DirAccess.get_directories_at(instances_path)
	)

	instance_ids.sort()

	for instance_id: String in instance_ids:
		var instance_path: String = instances_path.path_join(
			instance_id
		)

		var config: Dictionary = read_simple_config(
			instance_path.path_join("instance.cfg")
		)

		var display_name: String = str(
			config.get("name", instance_id)
		)

		var icon_key: String = str(
			config.get("iconKey", "")
		)

		var metadata: String = read_pack_metadata(
			instance_path.path_join("mmc-pack.json")
		)

		var icon_path: String = find_instance_icon(
			icon_key
		)

		add_instance_card({
			"id": instance_id,
			"name": display_name,
			"metadata": metadata,
			"icon_path": icon_path,
			"cover_path": (
				"res://assets/covers/default_cover.png"
			)
		})

	if cards_row.get_child_count() == 0:
		set_status("No se encontraron instancias.")
	else:
		set_status(
			"%d instancias encontradas."
			% cards_row.get_child_count()
		)

func add_instance_card(data: Dictionary) -> void:
	if cards_row == null:
		return

	if instance_card_scene == null:
		push_error(
			"No se asignó Instance Card Scene en Launcher."
		)
		set_status("Falta asignar la escena de tarjeta.")
		return

	var new_node: Node = instance_card_scene.instantiate()
	var card: InstanceCard = new_node as InstanceCard

	if card == null:
		push_error(
			"La escena asignada no utiliza InstanceCard."
		)
		new_node.queue_free()
		return

	cards_row.add_child(card)
	card.setup(data)

	card.play_requested.connect(
		on_instance_selected
	)

	card.focus_entered.connect(
		on_card_focused.bind(card)
	)

func clear_cards() -> void:
	if cards_row == null:
		return

	for child: Node in cards_row.get_children():
		child.queue_free()

func configure_card_navigation() -> void:
	if cards_row == null:
		return

	var cards: Array[Control] = []

	for child: Node in cards_row.get_children():
		var control_child: Control = child as Control

		if control_child != null:
			cards.append(control_child)

	if cards.is_empty():
		return

	var card_count: int = cards.size()

	for index: int in range(card_count):
		var current_card: Control = cards[index]

		var left_index: int = (
			index - 1 + card_count
		) % card_count

		var right_index: int = (
			index + 1
		) % card_count

		var left_card: Control = cards[left_index]
		var right_card: Control = cards[right_index]

		current_card.focus_neighbor_left = (
			current_card.get_path_to(left_card)
		)

		current_card.focus_neighbor_right = (
			current_card.get_path_to(right_card)
		)

func focus_first_card() -> void:
	if cards_row == null:
		return

	if cards_row.get_child_count() == 0:
		return

	var first_node: Node = cards_row.get_child(0)
	var first_card: Control = first_node as Control

	if first_card != null:
		first_card.grab_focus()

func on_card_focused(card: Control) -> void:
	if cards_scroll == null:
		return

	await get_tree().process_frame
	cards_scroll.ensure_control_visible(card)

func on_instance_selected(instance_id: String) -> void:
	if instance_id.is_empty():
		set_status(
			"La instancia no tiene un identificador válido."
		)
		return

	if active_process_id != -1:
		if OS.is_process_running(active_process_id):
			set_status(
				"Ya hay una instancia ejecutándose."
			)
			return

	var flatpak_path: String = "/usr/bin/flatpak"

	if not FileAccess.file_exists(flatpak_path):
		set_status(
			"No se encontró Flatpak en /usr/bin/flatpak."
		)

		push_error(
			"No se encontró el ejecutable: "
			+ flatpak_path
		)
		return

	var arguments: PackedStringArray = PackedStringArray([
		"run",
		"org.prismlauncher.PrismLauncher",
		"--launch",
		instance_id
	])

	set_status(
		"Iniciando %s..." % instance_id
	)

	active_process_id = OS.create_process(
		flatpak_path,
		arguments
	)

	if active_process_id == -1:
		set_status(
			"No se pudo iniciar Prism Launcher."
		)

		push_error(
			"No se pudo iniciar la instancia: "
			+ instance_id
		)
		return

	set_status(
		"Minecraft se está iniciando..."
	)

	print(
		"Instancia iniciada: ",
		instance_id,
		" | PID: ",
		active_process_id
	)

func read_simple_config(path: String) -> Dictionary:
	var result: Dictionary = {}

	if not FileAccess.file_exists(path):
		return result

	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:
		return result

	while file.get_position() < file.get_length():
		var line: String = file.get_line().strip_edges()

		if line.is_empty():
			continue

		if line.begins_with("#"):
			continue

		var separator_position: int = line.find("=")

		if separator_position <= 0:
			continue

		var key: String = line.substr(
			0,
			separator_position
		).strip_edges()

		var value: String = line.substr(
			separator_position + 1
		).strip_edges()

		result[key] = value

	return result

func read_pack_metadata(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "Instancia de Prism"

	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:
		return "Instancia de Prism"

	var parsed_data: Variant = JSON.parse_string(
		file.get_as_text()
	)

	if typeof(parsed_data) != TYPE_DICTIONARY:
		return "Instancia de Prism"

	var pack_data: Dictionary = parsed_data as Dictionary

	var minecraft_version: String = ""
	var loader_name: String = ""

	var components_value: Variant = pack_data.get(
		"components",
		[]
	)

	if typeof(components_value) != TYPE_ARRAY:
		return "Instancia de Prism"

	var components: Array = components_value as Array

	for component_value: Variant in components:
		if typeof(component_value) != TYPE_DICTIONARY:
			continue

		var component: Dictionary = (
			component_value as Dictionary
		)

		var uid: String = str(
			component.get("uid", "")
		)

		var version: String = str(
			component.get("version", "")
		)

		match uid:
			"net.minecraft":
				minecraft_version = version

			"net.fabricmc.fabric-loader":
				loader_name = "Fabric"

			"net.minecraftforge":
				loader_name = "Forge"

			"net.neoforged":
				loader_name = "NeoForge"

			"org.quiltmc.quilt-loader":
				loader_name = "Quilt"

	var parts: PackedStringArray = PackedStringArray()

	if not minecraft_version.is_empty():
		parts.append(minecraft_version)

	if not loader_name.is_empty():
		parts.append(loader_name)

	if parts.is_empty():
		return "Instancia de Prism"

	return " · ".join(parts)

func find_instance_icon(icon_key: String) -> String:
	var fallback: String = (
		"res://assets/icons/default_instance.png"
	)

	if icon_key.is_empty():
		return fallback

	var icons_path: String = prism_root.path_join(
		"icons"
	)

	var direct_path: String = icons_path.path_join(
		icon_key
	)

	if FileAccess.file_exists(direct_path):
		return direct_path

	var extensions: Array[String] = [
		"png",
		"jpg",
		"jpeg",
		"webp"
	]

	for extension: String in extensions:
		var candidate: String = icons_path.path_join(
			"%s.%s" % [icon_key, extension]
		)

		if FileAccess.file_exists(candidate):
			return candidate

	return fallback
