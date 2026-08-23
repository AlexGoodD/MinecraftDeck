extends Control

const FLATPAK_PATH := "/usr/bin/flatpak"
const PRISM_FLATPAK_APP_ID := "org.prismlauncher.PrismLauncher"

@export var instance_card_scene: PackedScene

@onready var cards_scroll: ScrollContainer = get_node_or_null("%CardsScroll") as ScrollContainer
@onready var cards_row: HBoxContainer = get_node_or_null("%CardsRow") as HBoxContainer
@onready var status_label: Label = get_node_or_null("%StatusLabel") as Label

var prism_root: String = ""
var prism_repository: PrismRepository
var active_process_id: int = -1


func _ready() -> void:
	if not _validate_required_nodes():
		return

	prism_root = PrismRepository.find_root(OS.get_environment("HOME"))

	if prism_root.is_empty():
		set_status("No se encontró Prism Launcher.")
		return

	prism_repository = PrismRepository.new(prism_root)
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


func load_prism_instances() -> void:
	if cards_row == null or prism_repository == null:
		return

	clear_cards()

	for instance_data: Dictionary in prism_repository.load_instances():
		add_instance_card(instance_data)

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
