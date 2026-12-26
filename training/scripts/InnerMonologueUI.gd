class_name InnerMonologueUI
extends CanvasLayer

signal dismissed
var _panel: Panel
var _label: RichTextLabel
var _dismiss_requested := false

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

func enable_continue(button: Button) -> void:
	# Receive clicks above the fade and scene controls, before unhandled input.
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_panel.gui_input.connect(_on_panel_input)
	_panel.add_child(button)
	button.pressed.connect(_request_dismiss)

func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_panel.accept_event()
		_request_dismiss()

func _request_dismiss() -> void:
	if _panel.visible and not _dismiss_requested:
		_dismiss_requested = true
		dismissed.emit()

func show_monologue(text: String) -> void:
	_dismiss_requested = false
	_label.text = text
	_panel.modulate.a = 0.0
	_panel.visible = true
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.35)
	await tween.finished
	if not _dismiss_requested:
		await dismissed
	var out := create_tween()
	out.tween_property(_panel, "modulate:a", 0.0, 0.25)
	await out.finished
	_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if _panel.visible and ((event is InputEventMouseButton and event.pressed) or event.is_action_pressed("interact")):
		_request_dismiss()
		get_viewport().set_input_as_handled()
