class_name InstanceCard
extends Button

signal play_requested(instance_id: String)

const DEFAULT_METADATA := "Instancia de Prism"
const UNFOCUSED_COLOR := Color(0.86, 0.89, 0.93, 1.0)
const FOCUSED_COLOR := Color.WHITE
const FOCUS_SCALE := Vector2(1.025, 1.025)
const ANIMATION_DURATION := 0.12

const CARD_STYLE_NORMAL_BG := Color("#101C28")
const CARD_STYLE_NORMAL_BORDER := Color("#304252")
const CARD_STYLE_HOVER_BG := Color("#142332")
const CARD_STYLE_HOVER_BORDER := Color("#50708A")
const CARD_STYLE_PRESSED_BG := Color("#0B1622")
const CARD_STYLE_PRESSED_BORDER := Color("#72C7F5")
const FOCUS_BORDER_COLOR := Color("#72C7F5")
const FOCUS_SHADOW_COLOR := Color(0.45, 0.78, 0.96, 0.30)
const CORNER_RADIUS := 16

@onready var cover_texture: TextureRect = %Cover
@onready var icon_texture: TextureRect = %Icon
@onready var title_label: Label = %TitleLabel
@onready var metadata_label: Label = %MetadataLabel

var instance_id: String = ""
var focus_tween: Tween


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	pressed.connect(_on_pressed)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	mouse_entered.connect(_on_mouse_entered)
	resized.connect(_update_pivot)

	_ignore_mouse_on_children(self)
	_apply_styles()

	modulate = UNFOCUSED_COLOR

	call_deferred("_update_pivot")


func setup(data: Dictionary) -> void:
	instance_id = str(data.get("id", ""))
	title_label.text = str(data.get("name", instance_id))
	metadata_label.text = str(data.get("metadata", DEFAULT_METADATA))

	var loaded_icon := _load_texture_from_path(str(data.get("icon_path", "")))

	if loaded_icon != null:
		icon_texture.texture = loaded_icon

	var loaded_cover := _load_texture_from_path(str(data.get("cover_path", "")))

	if loaded_cover != null:
		cover_texture.texture = loaded_cover


func _on_pressed() -> void:
	if instance_id.is_empty():
		push_warning("La tarjeta no tiene un instance_id asignado.")
		return

	play_requested.emit(instance_id)


func _on_focus_entered() -> void:
	z_index = 10
	_animate_card(FOCUS_SCALE, FOCUSED_COLOR)


func _on_focus_exited() -> void:
	z_index = 0
	_animate_card(Vector2.ONE, UNFOCUSED_COLOR)


func _on_mouse_entered() -> void:
	grab_focus()


func _animate_card(target_scale: Vector2, target_color: Color) -> void:
	if focus_tween != null:
		focus_tween.kill()

	focus_tween = create_tween()
	focus_tween.set_parallel(true)
	focus_tween.set_trans(Tween.TRANS_QUAD)
	focus_tween.set_ease(Tween.EASE_OUT)

	focus_tween.tween_property(self, "scale", target_scale, ANIMATION_DURATION)
	focus_tween.tween_property(self, "modulate", target_color, ANIMATION_DURATION)


func _update_pivot() -> void:
	pivot_offset = size / 2.0


func _apply_styles() -> void:
	add_theme_stylebox_override(
		"normal", _create_card_style(CARD_STYLE_NORMAL_BG, CARD_STYLE_NORMAL_BORDER, 1)
	)
	add_theme_stylebox_override(
		"hover", _create_card_style(CARD_STYLE_HOVER_BG, CARD_STYLE_HOVER_BORDER, 1)
	)
	add_theme_stylebox_override(
		"pressed", _create_card_style(CARD_STYLE_PRESSED_BG, CARD_STYLE_PRESSED_BORDER, 2)
	)
	add_theme_stylebox_override("focus", _create_focus_style())


func _create_card_style(
	background_color: Color, border_color: Color, border_width: int
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()

	style.bg_color = background_color
	style.border_color = border_color

	style.set_border_width_all(border_width)
	style.set_corner_radius_all(CORNER_RADIUS)

	style.shadow_color = Color(0, 0, 0, 0.40)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 5)

	return style


func _create_focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()

	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = FOCUS_BORDER_COLOR

	style.set_border_width_all(3)
	style.set_corner_radius_all(CORNER_RADIUS)

	style.shadow_color = FOCUS_SHADOW_COLOR
	style.shadow_size = 12

	return style


func _ignore_mouse_on_children(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_ignore_mouse_on_children(child)


func _load_texture_from_path(path: String) -> Texture2D:
	if path.is_empty():
		return null

	if path.begins_with("res://"):
		return load(path) as Texture2D

	var image := Image.new()

	if image.load(path) != OK:
		return null

	return ImageTexture.create_from_image(image)
