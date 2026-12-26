extends Node

const Cast = preload("res://training/scripts/SchoolCast.gd")

signal dialogue_finished
signal dialogue_started
signal choice_selected(node_id: String, choice_text: String)

var _dialogue: Dictionary = {}
var _current_id := ""
var _story_name := ""
var _last_choice: Dictionary = {}
var _typing := false
var _full_text := ""
var _node_token := 0
var _panel: Panel
var _speaker: Label
var _portrait: TextureRect
var _text: RichTextLabel
var _choices: VBoxContainer

const SPEAKER_IDS := {"许乐乐": "xulele", "方瑶": "fangyao", "阿朵": "aduo"}

func _ready() -> void:
	_build_ui()

func load_dialogue_from_json(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		push_error("对话文件不存在: " + file_path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	return parsed if parsed is Dictionary else {}

func is_active() -> bool:
	return is_instance_valid(_panel) and _panel.visible


func start_dialogue(dialogue_data: Dictionary, story_name: String = "") -> void:
	if dialogue_data.is_empty() or not dialogue_data.has("nodes"):
		return
	if is_active():
		abort()
	_dialogue = dialogue_data
	_story_name = story_name
	_last_choice = {}
	_current_id = str(dialogue_data.get("start", dialogue_data["nodes"].keys()[0]))
	GameManager.set_input_locked(true)
	_panel.visible = true
	dialogue_started.emit()
	_show_node(_current_id)

func _show_node(node_id: String) -> void:
	var nodes: Dictionary = _dialogue.get("nodes", {})
	var node: Dictionary = nodes.get(node_id, {})
	if node.is_empty():
		_finish()
		return
	_node_token += 1
	var token := _node_token
	_current_id = node_id
	_typing = false
	_clear_choices()
	_speaker.text = str(node.get("speaker", ""))
	var portrait_id: String = SPEAKER_IDS.get(_speaker.text, "")
	var mood := str(node.get("mood", "neutral"))
	var portrait_path := "res://assets/portraits/%s_%s.png" % [portrait_id, mood]
	if GameManager.is_training_mode() and _speaker.text == "阿朵":
		_portrait.texture = Cast.bust("阿朵",Cast.MOODS.get(mood,Cast.CALM))
	else:
		_portrait.texture = load(portrait_path) as Texture2D if portrait_id != "" and ResourceLoader.exists(portrait_path) else null
	_portrait.visible = _portrait.texture != null
	var body := str(node.get("text", ""))
	if body.contains("{{aduo}}"):
		body = await _resolve_choice_feedback(node, body, token)
		if token != _node_token:
			return
	_full_text = body
	_typing = true
	_text.text = ""
	for character in _full_text:
		if token != _node_token:
			return
		if not _typing:
			_text.text = _full_text
			break
		_text.text += character
		await get_tree().create_timer(0.025).timeout
	if token != _node_token:
		return
	_typing = false
	_text.scroll_to_line(0)
	var choices: Array = node.get("choices", [])
	if choices.is_empty():
		var next_id := str(node.get("next", ""))
		if next_id == "":
			_finish()
		else:
			var continue_button := Button.new()
			continue_button.text = "继续"
			continue_button.pressed.connect(_on_choice_pressed.bind(next_id))
			_choices.add_child(continue_button)
	else:
		for choice in choices:
			var button := Button.new()
			button.text = str(choice.get("text", ""))
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.custom_minimum_size.y = 46
			button.pressed.connect(_on_choice_pressed.bind(str(choice.get("next", "")), str(choice.get("text", ""))))
			_choices.add_child(button)

func _resolve_choice_feedback(node: Dictionary, body: String, token: int) -> String:
	var base := str(node.get("feedback_base", "")).strip_edges()
	if base.is_empty():
		return body.replace("{{aduo}}", "")
	var polished := base
	if AIManager.is_configured():
		# Show a short pause instead of the previous line while the model polishes.
		_text.text = "阿朵想了一会儿…"
		polished = await AIManager.polish_choice_feedback(
			_story_name,
			_current_id,
			body,
			base,
			str(_last_choice.get("text", "")),
			int(_last_choice.get("score", 0)),
			str(_last_choice.get("dimension", ""))
		)
		if token != _node_token:
			return ""
	_last_choice = {}
	return body.replace("{{aduo}}", "阿朵：" + polished)


func _unhandled_input(event: InputEvent) -> void:
	if not is_active() or not event.is_action_pressed("interact"):
		return
	if _typing:
		_typing = false
		_text.text = _full_text

func _on_choice_pressed(next_id: String, choice_text: String = "") -> void:
	for child in _choices.get_children():
		if child is Button:
			child.disabled = true
	if not choice_text.is_empty():
		var node: Dictionary = _dialogue.get("nodes", {}).get(_current_id, {})
		for choice in node.get("choices", []):
			if choice is Dictionary and str(choice.get("text", "")) == choice_text:
				_last_choice = choice
				break
		choice_selected.emit(_current_id, choice_text)
	if next_id == "":
		_finish()
	else:
		_show_node(next_id)

func _finish() -> void:
	_node_token += 1
	_typing = false
	_panel.visible = false
	_clear_choices()
	GameManager.set_input_locked(false)
	dialogue_finished.emit()

## Hide the dialogue without emitting dialogue_finished (used when leaving a scene
## halfway through, so the next scene does not inherit a locked input or a panel).
func abort() -> void:
	_node_token += 1
	_typing = false
	_current_id = ""
	_last_choice = {}
	if is_instance_valid(_panel):
		_panel.visible = false
	if is_instance_valid(_choices):
		_clear_choices()
	if is_inside_tree():
		GameManager.set_input_locked(false)

func _clear_choices() -> void:
	for child in _choices.get_children():
		child.queue_free()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_panel = Panel.new()
	_panel.name = "DialoguePanel"
	_panel.position = Vector2(100, 65)
	_panel.size = Vector2(760, 490)
	_panel.visible = false
	layer.add_child(_panel)
	_speaker = Label.new()
	_speaker.position = Vector2(24, 16)
	_speaker.add_theme_font_size_override("font_size", 22)
	_panel.add_child(_speaker)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(20, 52)
	_portrait.size = Vector2(96, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.add_child(_portrait)
	_text = RichTextLabel.new()
	_text.position = Vector2(132, 55)
	_text.size = Vector2(600, 225)
	_text.scroll_active = true
	_panel.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.position = Vector2(132, 290)
	_choices.size = Vector2(600, 180)
	_panel.add_child(_choices)
