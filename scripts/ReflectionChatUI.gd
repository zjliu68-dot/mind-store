class_name ReflectionChatUI
extends Node

signal finished

var _panel: PanelContainer
var _history: RichTextLabel
var _input: TextEdit
var _send: Button
var _next: Button
var _status: Label
var _scenario: Dictionary = {}
var _messages: Array[Dictionary] = []
var _choices: Array[Dictionary] = []
var _used_ids: Array[String] = []
var _busy := false

func _ready() -> void:
	_build_ui()

func open(choices: Array[Dictionary]) -> void:
	_choices = choices
	_panel.visible = true
	_show_next_scenario()
	await finished
	_panel.visible = false

func _show_next_scenario() -> void:
	_scenario = TrainingBank.select_scenario(_choices, _used_ids)
	_messages.clear()
	_history.clear()
	if _scenario.is_empty():
		_status.text = "题库中的场景已经练完了。"
		_send.disabled = true
		_next.disabled = true
		return
	_used_ids.append(str(_scenario["id"]))
	_append_line("场景 · " + str(_scenario.get("title", "")))
	_append_line(str(_scenario["situation"]))
	_append_line("阿朵：" + str(_scenario["question"]))
	_messages.append({"role": "assistant", "content": str(_scenario["question"])})
	_status.text = "" if AIManager.is_configured() else "AI 服务未配置，暂时无法发送消息。"
	_send.disabled = not AIManager.is_configured()
	_next.disabled = _used_ids.size() >= TrainingBank.load_scenarios().size()
	_input.text = ""
	_focus_input()

func _focus_input() -> void:
	_input.grab_focus()
	DisplayServer.window_set_ime_active(true)

func _on_send() -> void:
	var message := _input.text.strip_edges().left(500)
	if message.is_empty() or _busy:
		return
	_busy = true
	_send.disabled = true
	_next.disabled = true
	_input.text = ""
	_append_line("你：" + message)
	_messages.append({"role": "user", "content": message})
	_status.text = "阿朵正在回复…"
	var reply: String = await AIManager.send_training_reply(_scenario, _messages)
	_append_line("阿朵：" + reply)
	_messages.append({"role": "assistant", "content": reply})
	_busy = false
	_status.text = "" if reply != AIManager.UNAVAILABLE_REPLY else "连接失败，可重试。"
	_send.disabled = false
	_next.disabled = _used_ids.size() >= TrainingBank.load_scenarios().size()
	_focus_input()

func _append_line(value: String) -> void:
	if not _history.text.is_empty():
		_history.text += "\n\n"
	_history.text += value
	_history.scroll_to_line(_history.get_line_count() - 1)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 75
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(110, 60)
	_panel.custom_minimum_size = Vector2(740, 480)
	_panel.visible = false
	layer.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)
	var heading := Label.new()
	heading.text = "和阿朵聊聊"
	heading.add_theme_font_size_override("font_size", 23)
	content.add_child(heading)
	_history = RichTextLabel.new()
	_history.custom_minimum_size = Vector2(690, 245)
	_history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history.scroll_active = true
	content.add_child(_history)
	_input = TextEdit.new()
	_input.custom_minimum_size.y = 72
	_input.placeholder_text = "写下你的想法"
	content.add_child(_input)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	content.add_child(actions)
	_send = Button.new()
	_send.text = "发送"
	_send.pressed.connect(_on_send)
	actions.add_child(_send)
	_next = Button.new()
	_next.text = "换个场景"
	_next.pressed.connect(_show_next_scenario)
	actions.add_child(_next)
	var end_button := Button.new()
	end_button.text = "结束练习"
	end_button.pressed.connect(func(): finished.emit())
	actions.add_child(end_button)
	_status = Label.new()
	content.add_child(_status)
