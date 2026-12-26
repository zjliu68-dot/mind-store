extends Control

const DATA_PATH := "res://assessment/data/dcsej_full.json"
const STORE_PATH := "res://shared/scenes/Main.tscn"
const STORY_BACKGROUNDS := ["res://assets/bg/assessment/01_holiday_discussion.png", "res://assets/bg/assessment/02_group_work.png", "res://assets/bg/assessment/03_moving_home.png", "res://assets/bg/assessment/04_arts_festival.png", "res://assets/bg/assessment/05_birthday_gift.png"]

var _data: Dictionary = {}
var _stories: Array = []
var _story: Dictionary = {}
var _story_index := 0
var _items: Array = []
var _answers: Array[Dictionary] = []
var _index := -1
var _selected_option := -1
var _item_started_ms := 0
var _finished := false
var _busy := false
var _started_at := ""
var _pending_record: Dictionary = {}
var _record_path_override := ""
var _final_path_override := ""
var _progress: Label
var _speaker: Label
var _portrait: TextureRect
var _prompt: RichTextLabel
var _option_scroll: ScrollContainer
var _options: VBoxContainer
var _next: Button
var _back: Button
var _background: TextureRect
var _story_stage: Control


func _ready() -> void:
	GameManager.set_input_locked(false)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("无法读取测评题")
		GameManager.change_scene_with_fade(STORE_PATH)
		return
	_data = parsed
	_stories = _data.get("stories", [])
	for story_index in range(_stories.size()):
		if str(_stories[story_index].get("id", "")) == GameManager.selected_assessment_story:
			_story_index = story_index
			_story = _stories[story_index]
	if not _story.is_empty():
		_items = _story.get("items", [])
	if _stories.size() != 5 or _items.size() not in [6, 7] or not _items.all(_valid_item):
		push_error("测评题格式错误")
		GameManager.change_scene_with_fade(STORE_PATH)
		return
	_background = get_node("Background") as TextureRect
	_background.texture = load(STORY_BACKGROUNDS[_story_index]) as Texture2D
	if _story_index < STORY_BACKGROUNDS.size():
		_background.visible = false
		(get_node("Shade") as CanvasItem).visible = false
		match _story.id:
			"excursion": _story_stage = preload("res://assessment/scripts/HolidayAssessmentStage.gd").new()
			"teamwork": _story_stage = preload("res://shared/scripts/TeamworkStage.gd").new()
			_: _story_stage = preload("res://assessment/scripts/StoryStage.gd").new(_story.id)
		_story_stage.position = Vector2.ZERO
		_story_stage.size = Vector2(960, 220)
		add_child(_story_stage)
	_build_ui()
	_show_intro()


func _valid_item(item: Variant) -> bool:
	return item is Dictionary and str(item.get("id", "")) != "" and item.get("options", []).size() == 5 and item.get("scores", []).size() == 5


func _build_ui() -> void:
	_back = Button.new()
	_back.position = Vector2(730, 27)
	_back.size = Vector2(130, 30)
	_back.text = "返回杂货店"
	_back.pressed.connect(_on_back_pressed)
	add_child(_back)

	var panel := Panel.new()
	panel.position = Vector2(100, 65)
	panel.size = Vector2(760, 490)

	add_child(panel)

	_progress = Label.new()
	_progress.position = Vector2(24, 14)
	_progress.size = Vector2(710, 22)
	_progress.add_theme_font_size_override("font_size", 14)
	panel.add_child(_progress)
	_speaker = Label.new()
	_speaker.position = Vector2(132, 43)
	_speaker.size = Vector2(600, 28)
	_speaker.add_theme_font_size_override("font_size", 22)
	panel.add_child(_speaker)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(20, 55)
	_portrait.size = Vector2(96, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(_portrait)
	_prompt = RichTextLabel.new()
	_prompt.position = Vector2(132, 78)
	_prompt.size = Vector2(600, 155)
	_prompt.scroll_active = true
	_prompt.add_theme_font_size_override("normal_font_size", 17)
	panel.add_child(_prompt)

	_option_scroll = ScrollContainer.new()
	_option_scroll.position = Vector2(132, 239)
	_option_scroll.size = Vector2(600, 194)
	_option_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_option_scroll)
	_options = VBoxContainer.new()
	_options.custom_minimum_size.x = 584
	_options.add_theme_constant_override("separation", 6)
	_option_scroll.add_child(_options)

	_next = Button.new()
	_next.position = Vector2(132, 441)
	_next.size = Vector2(600, 38)
	_next.pressed.connect(_on_next_pressed)
	panel.add_child(_next)
	if _story_index < STORY_BACKGROUNDS.size():
		panel.position = Vector2(100, 230)
		panel.size = Vector2(760, 325)
		_progress.position = Vector2(24, 8)
		_speaker.position = Vector2(24, 30)
		_prompt.position = Vector2(24, 62)
		_prompt.size = Vector2(712, 88)
		_option_scroll.position = Vector2(24, 156)
		_option_scroll.size = Vector2(712, 122)
		_options.custom_minimum_size.x = 696
		_next.position = Vector2(24, 286)
		_next.size = Vector2(712, 32)


func _show_intro() -> void:
	if _story_stage != null:
		_story_stage.call("show_beat", -1)
	_progress.text = "故事 %d/5 · 共%d题" % [_story_index+1,_items.size()]
	_speaker.text = "作答说明"
	_portrait.texture = load("res://assets/portraits/aduo_neutral.png") as Texture2D
	_portrait.visible = _story_stage == null
	_prompt.text = "请代入这个故事中的人物，选择最接近自己实际想法、感受或做法的回答。每题只能选择一个选项。这里没有统一的正确或错误答案。这个故事完成后会单独保存，你可以回到杂货店选择其他物品。"
	_option_scroll.visible = false
	_next.text = "开始故事"
	_next.disabled = false


func _show_item() -> void:
	var item: Dictionary = _items[_index]
	if _story_stage != null:
		_story_stage.call("show_beat", _index)
	_selected_option = -1
	_item_started_ms = Time.get_ticks_msec()
	_progress.text = "故事 %d/5 · 第%d/%d题" % [_story_index+1,_index+1,_items.size()]
	_speaker.hide()
	_prompt.position.y = 36
	_prompt.size.y = 108
	_portrait.visible = _story_stage == null and _portrait.texture != null
	_prompt.text = str(item["prompt"])
	_option_scroll.visible = true
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	for option_index in range(5):
		var button := Button.new()
		button.text = "%d. %s" % [option_index + 1, str(item["options"][option_index])]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(584, 46)
		button.pressed.connect(_on_option_pressed.bind(option_index))
		_options.add_child(button)
	_option_scroll.scroll_vertical = 0
	_next.text = "请选择一项（向下滚动可看全部5项）"
	_next.disabled = true


func _on_option_pressed(option_index: int) -> void:
	if _selected_option >= 0:
		return
	_selected_option = option_index
	var item: Dictionary = _items[_index]
	_answers.append({
		"item_id": str(item["id"]),
		"option_id": option_index + 1,
		"option_text": str(item["options"][option_index]),
		"item_score": float(item["scores"][option_index]),
		"response_seconds": snappedf(float(Time.get_ticks_msec() - _item_started_ms) / 1000.0, 0.01),
	})
	for child in _options.get_children():
		child.disabled = true
	_option_scroll.visible = false
	_prompt.text = "你选择了：%s\n\n%s" % [str(item["options"][option_index]), _transition_for_item(str(item["id"]))]
	_next.text = "保存并结束" if _index == _items.size() - 1 else "继续故事"
	_next.disabled = false


func _portrait_for_item(item_id: String) -> Texture2D:
	if item_id in ["Ex2", "Ex3"]:
		return load("res://assets/portraits/fangyao_neutral.png") as Texture2D
	if item_id == "Ex6":
		var portrait := AtlasTexture.new()
		portrait.atlas = load("res://assets/characters/sunhao.png") as Texture2D
		portrait.region = Rect2(0, 0, 16, 24)
		return portrait
	return null


func _transition_for_item(item_id: String) -> String:
	match item_id:
		"Ex1": return "大家开始讨论出游地点。"
		"Ex2": return "另一位同伴加入了谈话。"
		"Ex3": return "海边和露营两个提议都有人支持。"
		"Ex4": return "争论仍在继续。"
		"Ex5": return "最后，大家决定分成两组分别出游。"
		_: return "故事继续。"


func _on_next_pressed() -> void:
	if _busy:
		return
	if not _pending_record.is_empty():
		_retry_save()
		return
	if _finished:
		_return_to_store()
		return
	if _index >= 0:
		if _selected_option < 0:
			return
	else:
		_started_at = Time.get_datetime_string_from_system(true)
	_index += 1
	if _index < _items.size():
		_show_item()
	else:
		_finish_story()


func _finish_story() -> void:
	_speaker.show()
	_prompt.position.y = 62
	_prompt.size.y = 88
	_busy = true
	_next.disabled = true
	_option_scroll.visible = false
	_progress.text = "本故事%d题已作答 · 正在保存" % _items.size()
	_speaker.text = "故事完成"
	_prompt.text = "正在保存本故事的作答。"
	var record := {
		"instrument": "DCSE-J",
		"version": "localized_game_story",
		"story_id": str(_story["id"]),
		"story_title": str(_story["title"]),
		"started_at": _started_at,
		"completed_at": Time.get_datetime_string_from_system(true),
		"answers": _answers,
	}
	if not _save_record(record):
		_pending_record = record
		_progress.text = "保存失败"
		_prompt.text = "答案没有保存成功。请检查存储空间，然后点击重试。"
		_next.text = "重试保存"
		_next.disabled = false
		_busy = false
		return
	_show_saved()


func _show_saved() -> void:
	_pending_record = {}
	var progress_path := _record_path_override if not _record_path_override.is_empty() else GameManager.ASSESSMENT_PROGRESS_PATH
	var progress := GameManager.load_assessment_progress(progress_path)
	var completed_count: int = progress.get("stories", {}).size()
	_progress.text = "本故事已保存 · 已完成%d/5个故事" % completed_count
	_speaker.text = "故事完成"
	_portrait.texture = load("res://assets/portraits/aduo_neutral.png") as Texture2D
	_portrait.visible = _story_stage == null
	_prompt.text = "本故事的逐题答案已保存。" + ("五个故事均已完成，完整量表结果已计算并保存。" if completed_count == 5 else "返回杂货店，选择其他物品继续测评。")
	_finished = true
	_busy = false
	_back.disabled = false
	_next.text = "返回杂货店"
	_next.disabled = false


func _retry_save() -> void:
	if _save_record(_pending_record):
		_show_saved()
	else:
		_prompt.text = "仍未保存成功，请检查存储空间后重试。"


func _save_record(record: Dictionary) -> bool:
	if not _record_path_override.is_empty():
		return GameManager.save_assessment_story(record, _record_path_override, _final_path_override)
	return GameManager.save_assessment_story(record)


func _on_back_pressed() -> void:
	_return_to_store()


func _return_to_store() -> void:
	GameManager.change_scene_with_fade(STORE_PATH)
