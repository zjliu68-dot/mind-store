extends CanvasLayer

@onready var panel: Panel = $Panel
@onready var label: Label = $Panel/Label

var _toast: Label
var _toast_tween: Tween


func _ready() -> void:
	panel.visible = false
	GameManager.interaction_prompt_requested.connect(show_prompt)
	GameManager.interaction_prompt_hidden.connect(hide_prompt)
	GameManager.toast_requested.connect(show_toast)
	_build_toast()


func _build_toast() -> void:
	_toast = Label.new()
	_toast.position = Vector2(280, 494)
	_toast.size = Vector2(400, 28)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 14)
	_toast.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	_toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_toast.add_theme_constant_override("shadow_offset_x", 1)
	_toast.add_theme_constant_override("shadow_offset_y", 1)
	_toast.visible = false
	add_child(_toast)


func show_prompt(text: String) -> void:
	label.text = text
	panel.visible = true


func hide_prompt() -> void:
	panel.visible = false


## A single transient line above the prompt bar. Pressing again replaces it.
func show_toast(text: String) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.2)
	_toast_tween.tween_callback(_hide_toast)


func _hide_toast() -> void:
	_toast.visible = false
