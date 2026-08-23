class_name PrismRepository
extends RefCounted

const DEFAULT_ICON_PATH := "res://assets/icons/default_instance.png"
const DEFAULT_COVER_PATH := "res://assets/covers/default_cover.png"
const DEFAULT_METADATA := "Instancia de Prism"
const ICON_EXTENSIONS: Array[String] = ["png", "jpg", "jpeg", "webp"]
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

var root_path: String


func _init(prism_root_path: String) -> void:
	root_path = prism_root_path


static func find_root(home_path: String) -> String:
	if home_path.is_empty():
		return ""

	for suffix: String in PRISM_ROOT_SUFFIXES:
		var candidate := home_path.path_join(suffix)

		if DirAccess.dir_exists_absolute(candidate.path_join("instances")):
			return candidate

	return ""


func load_instances() -> Array[Dictionary]:
	var instances: Array[Dictionary] = []
	var instances_path := root_path.path_join("instances")

	if not DirAccess.dir_exists_absolute(instances_path):
		return instances

	var instance_ids := DirAccess.get_directories_at(instances_path)
	instance_ids.sort()

	for instance_id: String in instance_ids:
		var instance_path := instances_path.path_join(instance_id)
		var config := read_simple_config(instance_path.path_join("instance.cfg"))

		instances.append({
			"id": instance_id,
			"name": str(config.get("name", instance_id)),
			"metadata": read_pack_metadata(instance_path.path_join("mmc-pack.json")),
			"icon_path": find_instance_icon(str(config.get("iconKey", ""))),
			"cover_path": DEFAULT_COVER_PATH,
		})

	return instances


static func parse_simple_config(contents: String) -> Dictionary:
	var result: Dictionary = {}

	for raw_line: String in contents.split("\n"):
		var line := raw_line.strip_edges()

		if line.is_empty() or line.begins_with("#"):
			continue

		var separator_position := line.find("=")

		if separator_position <= 0:
			continue

		var key := line.substr(0, separator_position).strip_edges()
		var value := line.substr(separator_position + 1).strip_edges()

		result[key] = value

	return result


static func read_simple_config(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return {}

	return parse_simple_config(file.get_as_text())


static func parse_pack_metadata(contents: String) -> String:
	var parsed_data: Variant = JSON.parse_string(contents)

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


static func read_pack_metadata(path: String) -> String:
	if not FileAccess.file_exists(path):
		return DEFAULT_METADATA

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return DEFAULT_METADATA

	return parse_pack_metadata(file.get_as_text())


func find_instance_icon(icon_key: String) -> String:
	if icon_key.is_empty():
		return DEFAULT_ICON_PATH

	var icons_path := root_path.path_join("icons")
	var direct_path := icons_path.path_join(icon_key)

	if FileAccess.file_exists(direct_path):
		return direct_path

	for extension: String in ICON_EXTENSIONS:
		var candidate := icons_path.path_join("%s.%s" % [icon_key, extension])

		if FileAccess.file_exists(candidate):
			return candidate

	return DEFAULT_ICON_PATH
