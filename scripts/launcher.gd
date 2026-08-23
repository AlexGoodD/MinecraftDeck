extends Control

const DEFAULT_ICON_PATH := "res://assets/icons/default_instance.png"
const DEFAULT_COVER_PATH := "res://assets/covers/default_cover.png"
const ICON_EXTENSIONS: Array[String] = ["png", "jpg", "jpeg", "webp"]

const FLATPAK_PATH := "/usr/bin/flatpak"
const PRISM_FLATPAK_APP_ID := "org.prismlauncher.PrismLauncher"
const PRISM_ROOT_SUFFIXES: Array[String] = [
	".var/app/org.prismlauncher.PrismLauncher/data/PrismLauncher",
	".local/share/PrismLauncher",
]

const LOADER_NAMES_BY_UID: Dictionary[String, String] = {
	"net.fabricmc.fabric-loader": "Fabric",
	"net.minecraftforge": "Forge",
	"net.neoforged": "NeoForge",
	"org.quiltmc.quilt-loader": "Quilt",
}
const MINECRAFT_UID := "net.minecraft"
const DEFAULT_METADATA := "Instancia de Prism"

@export var instance_card_scene: PackedScene

@onready var cards_scroll: ScrollContainer = get_node_or_null("%CardsScroll") as ScrollContainer
@onready var cards_row: HBoxContainer = get_node_or_null("%CardsRow") as HBoxContainer
@onready var status_label: Label = get_node_or_null("%StatusLabel") as Label

var prism_root: String = ""
var active_process_id: int = -1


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


func _process(_delta: float) -> void:
	if active_process_id == -1:
		return

	if OS.is_process_running(active_process_id):
		return

	active_process_id = -1
	set_status("Selecciona una instancia.")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _validate_required_nodes() -> bool:
	var valid := true

	if cards_scroll == null:
		push_error("No se encontró %CardsScroll. Activa 'Access as Unique Name' en ese nodo.")
		valid = false

	if cards_row == null:
		push_error("No se encontró %CardsRow. Activa 'Access as Unique Name' en ese nodo.")
		valid = false

	if status_label == null:
		push_error("No se encontró %StatusLabel. Crea el nodo o activa 'Access as Unique Name'.")
		valid = false

	return valid


func set_status(message: String) -> void:
	if status_label == null:
		print(message)
		return

	status_label.text = message


func find_prism_root() -> String:
	var home := OS.get_environment("HOME")

	for suffix: String in PRISM_ROOT_SUFFIXES:
		var candidate := home.path_join(suffix)

		if DirAccess.dir_exists_absolute(candidate.path_join("instances")):
			return candidate

	return ""


func load_prism_instances() -> void:
	if cards_row == null:
		return

	clear_cards()

	var instances_path := prism_root.path_join("instances")

	if not DirAccess.dir_exists_absolute(instances_path):
		set_status("No se encontró la carpeta de instancias.")
		return

	var instance_ids := DirAccess.get_directories_at(instances_path)
	instance_ids.sort()

	for instance_id: String in instance_ids:
		var instance_path := instances_path.path_join(instance_id)
		var config := read_simple_config(instance_path.path_join("instance.cfg"))

		add_instance_card({
			"id": instance_id,
			"name": str(config.get("name", instance_id)),
			"metadata": read_pack_metadata(instance_path.path_join("mmc-pack.json")),
			"icon_path": find_instance_icon(str(config.get("iconKey", ""))),
			"cover_path": DEFAULT_COVER_PATH,
		})

	if cards_row.get_child_count() == 0:
		set_status("No se encontraron instancias.")
	else:
		set_status("%d instancias encontradas." % cards_row.get_child_count())


func add_instance_card(data: Dictionary) -> void:
	if cards_row == null:
		return

	if instance_card_scene == null:
		push_error("No se asignó Instance Card Scene en Launcher.")
		set_status("Falta asignar la escena de tarjeta.")
		return

	var new_node := instance_card_scene.instantiate()
	var card := new_node as InstanceCard

	if card == null:
		push_error("La escena asignada no utiliza InstanceCard.")
		new_node.queue_free()
		return

	cards_row.add_child(card)
	card.setup(data)

	card.play_requested.connect(on_instance_selected)
	card.focus_entered.connect(on_card_focused.bind(card))


func clear_cards() -> void:
	if cards_row == null:
		return

	for child in cards_row.get_children():
		child.queue_free()


func configure_card_navigation() -> void:
	if cards_row == null:
		return

	var cards: Array[Control] = []

	for child in cards_row.get_children():
		var control_child := child as Control

		if control_child != null:
			cards.append(control_child)

	if cards.is_empty():
		return

	var card_count := cards.size()

	for index in range(card_count):
		var current_card := cards[index]
		var left_card := cards[(index - 1 + card_count) % card_count]
		var right_card := cards[(index + 1) % card_count]

		current_card.focus_neighbor_left = current_card.get_path_to(left_card)
		current_card.focus_neighbor_right = current_card.get_path_to(right_card)


func focus_first_card() -> void:
	if cards_row == null or cards_row.get_child_count() == 0:
		return

	var first_card := cards_row.get_child(0) as Control

	if first_card != null:
		first_card.grab_focus()


func on_card_focused(card: Control) -> void:
	if cards_scroll == null:
		return

	await get_tree().process_frame
	cards_scroll.ensure_control_visible(card)


func on_instance_selected(instance_id: String) -> void:
	if instance_id.is_empty():
		set_status("La instancia no tiene un identificador válido.")
		return

	if active_process_id != -1 and OS.is_process_running(active_process_id):
		set_status("Ya hay una instancia ejecutándose.")
		return

	if not FileAccess.file_exists(FLATPAK_PATH):
		set_status("No se encontró Flatpak en %s." % FLATPAK_PATH)
		push_error("No se encontró el ejecutable: " + FLATPAK_PATH)
		return

	set_status("Iniciando %s..." % instance_id)

	active_process_id = OS.create_process(FLATPAK_PATH, [
		"run", PRISM_FLATPAK_APP_ID, "--launch", instance_id,
	])

	if active_process_id == -1:
		set_status("No se pudo iniciar Prism Launcher.")
		push_error("No se pudo iniciar la instancia: " + instance_id)
		return

	set_status("Minecraft se está iniciando...")
	print("Instancia iniciada: ", instance_id, " | PID: ", active_process_id)


func read_simple_config(path: String) -> Dictionary:
	var result: Dictionary = {}

	if not FileAccess.file_exists(path):
		return result

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return result

	while file.get_position() < file.get_length():
		var line := file.get_line().strip_edges()

		if line.is_empty() or line.begins_with("#"):
			continue

		var separator_position := line.find("=")

		if separator_position <= 0:
			continue

		var key := line.substr(0, separator_position).strip_edges()
		var value := line.substr(separator_position + 1).strip_edges()

		result[key] = value

	return result


func read_pack_metadata(path: String) -> String:
	if not FileAccess.file_exists(path):
		return DEFAULT_METADATA

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return DEFAULT_METADATA

	var parsed_data := JSON.parse_string(file.get_as_text())

	if typeof(parsed_data) != TYPE_DICTIONARY:
		return DEFAULT_METADATA

	var pack_data := parsed_data as Dictionary
	var components_value: Variant = pack_data.get("components", [])

	if typeof(components_value) != TYPE_ARRAY:
		return DEFAULT_METADATA

	var minecraft_version := ""
	var loader_name := ""

	for component_value: Variant in components_value as Array:
		if typeof(component_value) != TYPE_DICTIONARY:
			continue

		var component := component_value as Dictionary
		var uid := str(component.get("uid", ""))

		if uid == MINECRAFT_UID:
			minecraft_version = str(component.get("version", ""))
		elif LOADER_NAMES_BY_UID.has(uid):
			loader_name = LOADER_NAMES_BY_UID[uid]

	var parts := PackedStringArray()

	if not minecraft_version.is_empty():
		parts.append(minecraft_version)

	if not loader_name.is_empty():
		parts.append(loader_name)

	return " · ".join(parts) if not parts.is_empty() else DEFAULT_METADATA


func find_instance_icon(icon_key: String) -> String:
	if icon_key.is_empty():
		return DEFAULT_ICON_PATH

	var icons_path := prism_root.path_join("icons")
	var direct_path := icons_path.path_join(icon_key)

	if FileAccess.file_exists(direct_path):
		return direct_path

	for extension: String in ICON_EXTENSIONS:
		var candidate := icons_path.path_join("%s.%s" % [icon_key, extension])

		if FileAccess.file_exists(candidate):
			return candidate

	return DEFAULT_ICON_PATH
