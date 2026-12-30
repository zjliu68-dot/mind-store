extends Control

const HOME_ART := preload("res://主界面/心境_首页_设计稿_v1.png")
const TOPIC_ART := preload("res://主界面/心境_主题选择_设计稿_v2.png")
const STORE_SCENE := "res://shared/scenes/Main.tscn"
const ART_SIZE := Vector2(320, 180)

var _frame: Control
var _home: Control
var _mode_select: Control
var _topics: Control
var _mine: Control
var _topic_mode_label: Label
var _record_list: VBoxContainer
var _progress: Label
var _current_page := "home"
var _api_gate: Control
var _api_status: Label
var _api_url_input: LineEdit
var _api_key_input: LineEdit
var _api_model_input: LineEdit
var _api_test_button: Button
var _api_ready := false
var _offline_mode := false
var _offline_button: Button
var _offline_badge: Label
var _reset_dialog: ConfirmationDialog
var _asr_gate: Control
var _asr_status: Label
var _asr_url_input: LineEdit
var _asr_key_input: LineEdit
var _asr_model_input: LineEdit
var _asr_language_input: LineEdit


func _ready() -> void:
	_build_menu()
	_build_api_gate()
	_build_asr_gate()
	resized.connect(_layout_frame)
	_layout_frame()
	_show_page("home")
	_offline_mode = GameManager.offline_mode
	if _offline_mode:
		_api_gate.visible = false
		_offline_badge.visible = true
	else:
		_api_status.text = "请检查配置后点击重新测试"


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _asr_gate and _asr_gate.visible:
		_asr_gate.visible = false
		get_viewport().set_input_as_handled()
		return
	if _current_page != "home":
		_show_page("home")
		get_viewport().set_input_as_handled()


func _build_menu() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#101123")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_frame = Control.new()
	_frame.size = ART_SIZE
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_frame)

	_home = _make_page(HOME_ART)
	_add_hotspot(_home, Rect2(36, 92, 113, 23), "开始游戏", _on_start_pressed)
	_add_hotspot(_home, Rect2(36, 118, 113, 21), "我的", _on_mine_pressed)

	_build_mode_page()

	_topics = _make_page(TOPIC_ART)
	_add_hotspot(_topics, Rect2(12, 7, 35, 20), "返回首页", _on_back_pressed)
	_add_hotspot(_topics, Rect2(12, 28, 297, 81), "进入心灵便利店", _on_store_pressed)
	var heading_cover := ColorRect.new()
	heading_cover.position = Vector2(240, 8)
	heading_cover.size = Vector2(72, 20)
	heading_cover.color = Color("#101123")
	heading_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_topics.add_child(heading_cover)
	_topic_mode_label = _make_label("", Vector2(190, 8), Vector2(116, 16), 8, Color("#f4eee4"))
	_topic_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_topics.add_child(_topic_mode_label)

	_build_mine_page()

	_offline_badge = _make_label("离线体验中 · 阿朵的 AI 对话已关闭", Vector2(8, 166), Vector2(304, 12), 8, Color("#f2a2bb"))
	_offline_badge.visible = false
	_frame.add_child(_offline_badge)

	_reset_dialog = ConfirmationDialog.new()
	_reset_dialog.title = "重置进度"
	_reset_dialog.dialog_text = "会清空故事进度、学生证、装扮、星星和纪念架，反思记录保留。确定重置吗？"
	_reset_dialog.ok_button_text = "重置"
	_reset_dialog.cancel_button_text = "取消"
	_reset_dialog.confirmed.connect(_on_reset_confirmed)
	add_child(_reset_dialog)


func _build_mode_page() -> void:
	_mode_select = Control.new()
	_mode_select.size = ART_SIZE
	_frame.add_child(_mode_select)
	var shade := ColorRect.new()
	shade.size = ART_SIZE
	shade.color = Color(0.03, 0.04, 0.09, 0.92)
	_mode_select.add_child(shade)
	var panel := Panel.new()
	panel.position = Vector2(34, 18)
	panel.size = Vector2(252, 144)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#f4eee4")
	panel_style.border_color = Color("#292125")
	panel_style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", panel_style)
	_mode_select.add_child(panel)
	var title := _make_label("选择体验模式", Vector2(16, 10), Vector2(220, 19), 13, Color("#292125"))
	panel.add_child(title)
	var hint := _make_label("选择你想体验的模式", Vector2(16, 31), Vector2(220, 14), 8, Color("#655d57"))
	panel.add_child(hint)
	var assessment := Button.new()
	assessment.text = "测评模式"
	assessment.tooltip_text = ""
	assessment.position = Vector2(16, 53)
	assessment.size = Vector2(220, 22)
	assessment.add_theme_font_size_override("font_size", 10)
	assessment.pressed.connect(_on_assessment_mode_pressed)
	panel.add_child(assessment)
	var training := Button.new()
	training.text = "训练模式"
	training.tooltip_text = ""
	training.position = Vector2(16, 85)
	training.size = Vector2(220, 22)
	training.add_theme_font_size_override("font_size", 10)
	training.pressed.connect(_on_training_mode_pressed)
	panel.add_child(training)
	var back := Button.new()
	back.text = "返回"
	back.position = Vector2(16, 116)
	back.size = Vector2(52, 18)
	back.add_theme_font_size_override("font_size", 8)
	back.pressed.connect(_on_back_pressed)
	panel.add_child(back)
	for mode_button in [assessment, training, back]:
		for state in ["normal", "hover", "pressed", "focus"]:
			var button_style := StyleBoxFlat.new()
			button_style.bg_color = Color("#716e68") if state == "normal" else Color("#8a8175")
			button_style.content_margin_left = 6
			button_style.content_margin_right = 6
			button_style.content_margin_top = 2
			button_style.content_margin_bottom = 2
			button_style.set_corner_radius_all(2)
			mode_button.add_theme_stylebox_override(state, button_style)
		mode_button.custom_minimum_size = Vector2.ZERO
	assessment.size = Vector2(220, 22)
	training.size = Vector2(220, 22)
	back.size = Vector2(52, 18)


func _make_page(art: Texture2D) -> Control:
	var page := Control.new()
	page.size = ART_SIZE
	_frame.add_child(page)
	var image := TextureRect.new()
	image.texture = art
	image.size = ART_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(image)
	return page


func _add_hotspot(parent: Control, rect: Rect2, hint: String, callback: Callable) -> void:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.tooltip_text = ""
	button.focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 1, 1, 0.0 if state == "normal" or state == "focus" else 0.10)
		if state == "focus":
			style.border_color = Color("#f2a2bb")
			style.set_border_width_all(1)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(callback)
	parent.add_child(button)


func _build_mine_page() -> void:
	_mine = Control.new()
	_mine.size = ART_SIZE
	_frame.add_child(_mine)
	var shade := ColorRect.new()
	shade.size = ART_SIZE
	shade.color = Color(0.03, 0.04, 0.09, 0.86)
	_mine.add_child(shade)
	var panel := Panel.new()
	panel.position = Vector2(30, 16)
	panel.size = Vector2(260, 148)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#f4eee4")
	panel_style.border_color = Color("#292125")
	panel_style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", panel_style)
	_mine.add_child(panel)
	var accent := ColorRect.new()
	accent.color = Color("#f2a2bb")
	accent.size = Vector2(3, 148)
	panel.add_child(accent)
	var heading := _make_label("我的", Vector2(13, 8), Vector2(100, 18), 13, Color("#292125"))
	panel.add_child(heading)
	var audio_toggle := CheckButton.new()
	audio_toggle.text = "声音"
	audio_toggle.position = Vector2(124, 7)
	audio_toggle.size = Vector2(82, 20)
	audio_toggle.add_theme_font_size_override("font_size", 9)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		audio_toggle.add_theme_color_override(state, Color("#292125"))
	audio_toggle.button_pressed = GameManager.audio_enabled
	audio_toggle.toggled.connect(GameManager.set_audio_enabled)
	panel.add_child(audio_toggle)
	var back := Button.new()
	back.text = "返回"
	back.position = Vector2(212, 7)
	back.size = Vector2(39, 18)
	back.add_theme_font_size_override("font_size", 9)
	back.pressed.connect(_on_back_pressed)
	panel.add_child(back)

	_progress = _make_label("", Vector2(13, 33), Vector2(234, 15), 9, Color("#655d57"))
	panel.add_child(_progress)
	var separator := ColorRect.new()
	separator.position = Vector2(13, 54)
	separator.size = Vector2(234, 1)
	separator.color = Color("#bdb3a8")
	panel.add_child(separator)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(13, 61)
	scroll.size = Vector2(234, 61)
	panel.add_child(scroll)
	_record_list = VBoxContainer.new()
	_record_list.custom_minimum_size.x = 226
	_record_list.add_theme_constant_override("separation", 5)
	scroll.add_child(_record_list)
	var reset_button := Button.new()
	reset_button.text = "重置进度"
	reset_button.position = Vector2(13, 126)
	reset_button.size = Vector2(68, 18)
	reset_button.add_theme_font_size_override("font_size", 8)
	reset_button.pressed.connect(_on_reset_pressed)
	panel.add_child(reset_button)
	var api_button := Button.new()
	api_button.text = "AI 连接"
	api_button.position = Vector2(89, 126)
	api_button.size = Vector2(58, 18)
	api_button.add_theme_font_size_override("font_size", 8)
	api_button.pressed.connect(_on_api_settings_pressed)
	panel.add_child(api_button)
	var asr_button := Button.new()
	asr_button.text = "语音输入"
	asr_button.position = Vector2(155, 126)
	asr_button.size = Vector2(58, 18)
	asr_button.add_theme_font_size_override("font_size", 8)
	asr_button.pressed.connect(_on_asr_settings_pressed)
	panel.add_child(asr_button)


func _build_api_gate() -> void:
	_api_gate = Control.new()
	_api_gate.size = ART_SIZE
	_api_gate.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.add_child(_api_gate)
	var shade := ColorRect.new()
	shade.size = ART_SIZE
	shade.color = Color(0.03, 0.04, 0.09, 0.92)
	_api_gate.add_child(shade)
	var panel := Panel.new()
	panel.position = Vector2(12, 7)
	panel.size = Vector2(296, 166)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#f4eee4")
	panel_style.border_color = Color("#292125")
	panel_style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", panel_style)
	_api_gate.add_child(panel)
	var title := _make_label("AI 连接检查", Vector2(12, 7), Vector2(270, 16), 12, Color("#292125"))
	panel.add_child(title)
	var hint := _make_label("连接阿朵 AI，或先离线体验", Vector2(12, 25), Vector2(270, 14), 8, Color("#655d57"))
	panel.add_child(hint)
	_api_status = _make_label("正在测试 API...", Vector2(12, 42), Vector2(270, 14), 8, Color("#655d57"))
	panel.add_child(_api_status)
	_api_url_input = _make_input("API URL", Vector2(12, 61), Vector2(272, 19), AIManager.api_url)
	panel.add_child(_api_url_input)
	_api_key_input = _make_input("API Key", Vector2(12, 84), Vector2(272, 19), AIManager.api_key)
	_api_key_input.secret = true
	panel.add_child(_api_key_input)
	_api_model_input = _make_input("模型名", Vector2(12, 107), Vector2(120, 19), AIManager.api_model)
	panel.add_child(_api_model_input)
	_api_test_button = Button.new()
	_api_test_button.text = "重新测试"
	_api_test_button.position = Vector2(180, 106)
	_api_test_button.size = Vector2(104, 21)
	_api_test_button.add_theme_font_size_override("font_size", 9)
	_api_test_button.pressed.connect(_on_api_test_pressed)
	panel.add_child(_api_test_button)
	_offline_button = Button.new()
	_offline_button.text = "先离线体验"
	_offline_button.position = Vector2(12, 132)
	_offline_button.size = Vector2(120, 22)
	_offline_button.add_theme_font_size_override("font_size", 9)
	_offline_button.pressed.connect(_on_offline_pressed)
	panel.add_child(_offline_button)
	var asr_settings := Button.new()
	asr_settings.text = "语音输入设置"
	asr_settings.position = Vector2(140, 132)
	asr_settings.size = Vector2(148, 22)
	asr_settings.add_theme_font_size_override("font_size", 9)
	asr_settings.pressed.connect(_on_asr_settings_pressed)
	panel.add_child(asr_settings)
	for field in [_api_url_input, _api_key_input, _api_model_input, _api_test_button, _offline_button, asr_settings]:
		var target_size: Vector2 = Vector2(field.size.x, 19 if field is LineEdit else 21)
		for state in ["normal", "hover", "pressed", "focus", "disabled", "read_only"]:
			var compact_style := StyleBoxFlat.new()
			compact_style.bg_color = Color("#716e68") if state != "hover" else Color("#8a8175")
			compact_style.content_margin_left = 4
			compact_style.content_margin_right = 4
			compact_style.content_margin_top = 2
			compact_style.content_margin_bottom = 2
			compact_style.set_corner_radius_all(2)
			field.add_theme_stylebox_override(state, compact_style)
		field.custom_minimum_size = Vector2.ZERO
		field.size = target_size


func _build_asr_gate() -> void:
	_asr_gate = Control.new()
	_asr_gate.size = ART_SIZE
	_asr_gate.mouse_filter = Control.MOUSE_FILTER_STOP
	_asr_gate.visible = false
	_frame.add_child(_asr_gate)
	var shade := ColorRect.new()
	shade.size = ART_SIZE
	shade.color = Color(0.03, 0.04, 0.09, 0.92)
	_asr_gate.add_child(shade)
	var panel := Panel.new()
	panel.position = Vector2(12, 7)
	panel.size = Vector2(296, 166)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#f4eee4")
	panel_style.border_color = Color("#292125")
	panel_style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", panel_style)
	_asr_gate.add_child(panel)
	var title := _make_label("语音输入设置", Vector2(12, 7), Vector2(270, 16), 12, Color("#292125"))
	panel.add_child(title)
	var hint := _make_label("把麦克风录音转成文字", Vector2(12, 25), Vector2(270, 14), 8, Color("#655d57"))
	panel.add_child(hint)
	_asr_status = _make_label("", Vector2(12, 42), Vector2(270, 14), 8, Color("#655d57"))
	panel.add_child(_asr_status)
	_asr_url_input = _make_input("语音识别 URL", Vector2(12, 61), Vector2(272, 19), ASRManager.api_url)
	panel.add_child(_asr_url_input)
	_asr_key_input = _make_input("Key（本地服务可留空）", Vector2(12, 84), Vector2(272, 19), ASRManager.api_key)
	_asr_key_input.secret = true
	panel.add_child(_asr_key_input)
	_asr_model_input = _make_input("模型", Vector2(12, 107), Vector2(120, 19), ASRManager.api_model)
	panel.add_child(_asr_model_input)
	_asr_language_input = _make_input("语言", Vector2(144, 107), Vector2(80, 19), ASRManager.language)
	panel.add_child(_asr_language_input)
	var save_button := Button.new()
	save_button.text = "保存"
	save_button.position = Vector2(232, 106)
	save_button.size = Vector2(52, 21)
	save_button.add_theme_font_size_override("font_size", 9)
	save_button.pressed.connect(_on_asr_save_pressed)
	panel.add_child(save_button)
	var back_button := Button.new()
	back_button.text = "返回"
	back_button.position = Vector2(12, 132)
	back_button.size = Vector2(80, 22)
	back_button.add_theme_font_size_override("font_size", 9)
	back_button.pressed.connect(_on_asr_back_pressed)
	panel.add_child(back_button)
	var privacy := _make_label("音频会发送到该服务", Vector2(100, 136), Vector2(196, 16), 7, Color("#655d57"))
	panel.add_child(privacy)
	_refresh_asr_status()


func _refresh_asr_status() -> void:
	if ASRManager.is_configured():
		_asr_status.text = "已配置 · " + ASRManager.api_model
		_asr_status.add_theme_color_override("font_color", Color("#26734d"))
	else:
		_asr_status.text = "未配置 · 填写 URL 和 Key 后可用"
		_asr_status.add_theme_color_override("font_color", Color("#a04b42"))


func _on_asr_settings_pressed() -> void:
	_asr_url_input.text = ASRManager.api_url
	_asr_key_input.text = ASRManager.api_key
	_asr_model_input.text = ASRManager.api_model
	_asr_language_input.text = ASRManager.language
	_refresh_asr_status()
	_asr_gate.visible = true


func _on_asr_save_pressed() -> void:
	var saved := ASRManager.save_config(
		_asr_url_input.text,
		_asr_key_input.text,
		_asr_model_input.text,
		_asr_language_input.text
	)
	_asr_url_input.text = ASRManager.api_url
	_asr_key_input.text = ASRManager.api_key
	_asr_model_input.text = ASRManager.api_model
	_asr_language_input.text = ASRManager.language
	if not saved:
		_asr_status.text = "保存失败，请检查存储空间"
		_asr_status.add_theme_color_override("font_color", Color("#a04b42"))
		return
	if ASRManager.is_configured():
		_asr_status.text = "已保存 · 可以使用语音输入"
		_asr_status.add_theme_color_override("font_color", Color("#26734d"))
	else:
		_asr_status.text = "已保存 · 还缺少地址或 Key"
		_asr_status.add_theme_color_override("font_color", Color("#a04b42"))


func _on_asr_back_pressed() -> void:
	_asr_gate.visible = false


func _make_input(placeholder: String, at: Vector2, bounds: Vector2, value: String) -> LineEdit:
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.text = value
	input.position = at
	input.size = bounds
	input.add_theme_font_size_override("font_size", 8)
	return input


func _start_api_test() -> void:
	_api_test_button.disabled = true
	_api_status.text = "正在测试 API..."
	_api_status.add_theme_color_override("font_color", Color("#655d57"))
	var result: Dictionary = await AIManager.test_api()
	_finish_api_test(result)


func _on_api_test_pressed() -> void:
	if _api_test_button.disabled:
		return
	_offline_mode = false
	GameManager.offline_mode = false
	_offline_badge.visible = false
	AIManager.api_url = _api_url_input.text.strip_edges()
	AIManager.api_key = _normalize_api_key_input(_api_key_input.text)
	AIManager.api_model = _api_model_input.text.strip_edges()
	if AIManager.api_model.is_empty():
		AIManager.api_model = "deepseek-chat"
		_api_model_input.text = AIManager.api_model
	AIManager.save_config(_api_url_input.text, _api_key_input.text, AIManager.api_model)
	_start_api_test()

func _normalize_api_key_input(value: String) -> String:
	var key := value.strip_edges()
	if key.to_lower().begins_with("bearer "):
		return key.substr(7).strip_edges()
	return key


func _finish_api_test(result: Dictionary) -> void:
	_api_test_button.disabled = false
	if bool(result.get("success", false)):
		_api_status.text = "连接成功，可以开始游戏"
		_api_status.add_theme_color_override("font_color", Color("#26734d"))
		_api_ready = true
		_offline_mode = false
		GameManager.offline_mode = false
		_offline_badge.visible = false
		_api_gate.visible = false
		return
	_api_ready = false
	_api_status.text = str(result.get("message", "API 连接失败"))
	_api_status.add_theme_color_override("font_color", Color("#a04b42"))
	if not _offline_mode:
		_api_gate.visible = true


func _can_start() -> bool:
	return _api_ready or _offline_mode


func _on_offline_pressed() -> void:
	_offline_mode = true
	GameManager.offline_mode = true
	_api_gate.visible = false
	_offline_badge.visible = true


func _on_api_settings_pressed() -> void:
	_offline_mode = false
	GameManager.offline_mode = false
	_offline_badge.visible = false
	_api_gate.visible = true
	_api_status.text = "请检查配置后点击重新测试"


func _on_reset_pressed() -> void:
	_reset_dialog.popup_centered()


func _on_reset_confirmed() -> void:
	GameManager.reset_progress()
	_refresh_records()
	_api_status.text = "进度已重置"
	_api_status.add_theme_color_override("font_color", Color("#655d57"))


func _make_label(value: String, at: Vector2, bounds: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = at
	label.size = bounds
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _layout_frame() -> void:
	var zoom: float = minf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	_frame.scale = Vector2.ONE * zoom
	_frame.position = (size - ART_SIZE * zoom) / 2.0


func _show_page(page: String) -> void:
	_current_page = page
	_home.visible = page == "home"
	_mode_select.visible = page == "mode"
	_topics.visible = page == "topics"
	_mine.visible = page == "mine"
	if page == "topics":
		_refresh_mode_badge()
	if page == "mine":
		_refresh_records()


func _refresh_mode_badge() -> void:
	if _topic_mode_label:
		_topic_mode_label.text = GameManager.get_experience_mode_label()


func _refresh_records() -> void:
	for child in _record_list.get_children():
		child.queue_free()
	var completed := GameManager.training_stamps.size()
	var records: Array = []
	if FileAccess.file_exists(GameManager.REFLECTION_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameManager.REFLECTION_PATH))
		if parsed is Array:
			records = parsed
		else:
			_add_record_line("记录暂时无法读取")
	_progress.text = "训练印章 %d / 5    反思 %d" % [completed, records.size()]
	if records.is_empty():
		if not FileAccess.file_exists(GameManager.REFLECTION_PATH):
			_add_record_line("还没有反思记录")
		return
	for index in range(records.size() - 1, maxi(-1, records.size() - 21), -1):
		var record: Variant = records[index]
		if record is Dictionary:
			var title := "%s  %s" % [str(record.get("story", "故事")), str(record.get("recorded_at", "")).left(10)]
			_add_record_line(title)
			var choice := str(record.get("reflection_choice", ""))
			if not choice.is_empty():
				_add_record_line("  " + choice.left(27), Color("#716861"))


func _add_record_line(value: String, color: Color = Color("#292125")) -> void:
	var label := _make_label(value, Vector2.ZERO, Vector2(220, 13), 8, color)
	label.custom_minimum_size = Vector2(220, 13)
	label.clip_text = true
	_record_list.add_child(label)


func _on_start_pressed() -> void:
	if not _can_start():
		_api_gate.visible = true
		return
	_show_page("mode")


func _on_assessment_mode_pressed() -> void:
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	GameManager.assessment_avatar = null
	GameManager.change_scene_with_fade("res://assessment/scenes/Town.tscn")


func _on_training_mode_pressed() -> void:
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	_show_page("topics")


func _on_mine_pressed() -> void:
	_show_page("mine")


func _on_back_pressed() -> void:
	_show_page("home")


func _on_store_pressed() -> void:
	if not _can_start():
		_api_gate.visible = true
		return
	if GameManager.is_training_mode() and GameManager.student.is_empty():
		GameManager.change_scene_with_fade(GameManager.FITTING_ROOM)
		return
	if GameManager.opening_seen:
		GameManager.play_doorbell()
	var destination := STORE_SCENE if GameManager.opening_seen else "res://shared/scenes/Opening.tscn"
	GameManager.change_scene_with_fade(destination)
