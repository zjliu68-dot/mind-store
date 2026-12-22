class_name InnerMonologueUI
extends CanvasLayer

signal dismissed
var _panel: Panel
var _label: RichTextLabel

func _ready() -> void:
	layer = 60
	_panel = Panel.new()
	_panel.position = Vector2(130, 125)
	_panel.size = Vector2(700, 350)
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = RichTextLabel.new()
	_label.position = Vector2(30, 30)
	_label.size = Vector2(640, 290)
	_label.scroll_active = true
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)

func show_monologue(text: String) -> void:
	_label.text = text
	_panel.modulate.a = 0.0
	_panel.visible = true
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.35)
	await tween.finished
	await dismissed
	var out := create_tween()
	out.tween_property(_panel, "modulate:a", 0.0, 0.25)
	await out.finished
	_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and ((event is InputEventMouseButton and event.pressed) or event.is_action_pressed("interact")):
		dismissed.emit()
		get_viewport().set_input_as_handled()
