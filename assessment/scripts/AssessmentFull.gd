extends Control

const BEAT_SECONDS := {"Ex1":1.45,"Ex2":6.4,"Ex6":2.9,"T3":1.4,"T4":1.5,"Ci5":2.9,"F5":4.95,"Co7":2.0}
const DATA_PATH := "res://assessment/data/dcsej_full.json"
const STORE_PATH := "res://assessment/scenes/Town.tscn"
const STORY_BACKGROUNDS := ["res://assets/bg/assessment/01_holiday_discussion.png", "res://assets/bg/assessment/02_group_work.png", "res://assets/bg/assessment/03_moving_home.png", "res://assets/bg/assessment/04_arts_festival.png", "res://assets/bg/assessment/05_birthday_gift.png"]

var _data: Dictionary = {}
var _stories: Array = []
var _story: Dictionary = {}
var _story_index := 0
var _items: Array = []
var _answers: Array[Dictionary] = []
var _index := -1
var _selected_option := -1
var _item_started_ms := -1
var _finished := false
var _busy := false
var _started_at := ""
var _pending_record: Dictionary = {}
var _record_path_override := ""
var _final_path_override := ""
var _progress: Label
var _speaker: Label
const UI = preload("res://assessment/scripts/StoryUI.gd")
var memory := preload("res://assessment/scripts/StoryReply.gd").new()
var panel: Panel
var badge: Panel
var _stamp := 0
var _motion: Tween
var _confirm: ColorRect
var _mini: TextureRect
var _toggle: Button
var _delay: Timer
var _prompt: RichTextLabel
var _option_scroll: ScrollContainer
var _options: Control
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
		_story_stage.position = Vector2(-160,96)
		_story_stage.scale = Vector2.ONE * (4.0/3.0)
		_story_stage.size = Vector2(960, 220)
		add_child(_story_stage)
		_story_stage.clip_contents = false
	_build_ui()
	_show_intro()


func _valid_item(item: Variant) -> bool:
	return item is Dictionary and str(item.get("id", "")) != "" and item.get("options", []).size() == 5 and item.get("scores", []).size() == 5


func _build_ui() -> void:
	var title := UI.panel(self,Rect2(14,12,0,34),Color("263d36eb"))
	var heading := UI.label(title,Rect2(10,0,0,34),UI.TITLES[_story_index],15,UI.PAPER)
	title.size.x = heading.get_minimum_size().x+30
	heading.size.x = title.size.x-20
	_progress = UI.label(self,Rect2(344,13,272,34),"",15,UI.PAPER)
	_progress.add_theme_stylebox_override("normal",UI.box(Color("243731dc"),UI.INK,0))
	_back = UI.button(self,Rect2(832,12,114,34),"‹  回到小镇",_on_back_pressed)
	_toggle = UI.button(self,Rect2(816,544,125,39),"查看问题",_toggle_panel)
	_toggle.hide()
	_delay = Timer.new()
	_delay.one_shot = true
	_delay.timeout.connect(_reveal)
	add_child(_delay)
	panel = UI.panel(self,Rect2(140,399,680,181))
	badge = UI.panel(panel,Rect2(16,-15,104,30),UI.RUST)
	_speaker = UI.label(badge,Rect2(0,0,104,30),"",15,UI.PAPER)
	var collapse := UI.button(panel,Rect2(590,-14,74,29),"收起  ﹀",_toggle_panel)
	collapse.add_theme_font_size_override("font_size",14)
	collapse.name = "Collapse"
	_prompt = RichTextLabel.new()
	_prompt.add_theme_font_size_override("normal_font_size",16)
	_prompt.add_theme_color_override("default_color",UI.INK)
	_prompt.add_theme_constant_override("line_separation",2)
	UI.place(panel,_prompt,Rect2(18,21,644,74))
	_option_scroll = ScrollContainer.new()
	_option_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_option_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_option_scroll.follow_focus = true
	UI.place(panel,_option_scroll,Rect2(18,82,644,102))
	var bar := _option_scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 13
	bar.add_theme_stylebox_override("scroll",UI.box(Color("ebdaba"),Color.TRANSPARENT,0))
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		bar.add_theme_stylebox_override(state,UI.box(Color("ac855a"),Color.TRANSPARENT,0))
	_options = Control.new() if has_method("invite") else VBoxContainer.new()
	_options.custom_minimum_size.x = 622
	if _options is VBoxContainer:
		_options.add_theme_constant_override("separation",4)
	_option_scroll.add_child(_options)
	_mini = TextureRect.new()
	_mini.texture_filter = TEXTURE_FILTER_NEAREST
	UI.place(panel,_mini,Rect2(16,22,48,72))
	_mini.hide()
	_next = UI.button(panel,Rect2(515,97,147,34),"开始故事  ›",_on_next_pressed)

func _layout(compact: bool) -> void:
	_delay.stop()
	_toggle.hide()
	_mini.visible = compact
	_prompt.position.x = 78 if compact else 18
	_prompt.size = Vector2(584,64) if compact else Vector2(644,86)
	_prompt.get_v_scroll_bar().value = 0
	panel.size.y = 135 if compact else 159
	_next.position.y = panel.size.y-46

func _toggle_panel() -> void:
	if _confirm:
		return
	if panel.visible:
		panel.hide()
		_toggle.text = "查看问题" if _option_scroll.visible else "查看对话"
		_toggle.show()
	else:
		_reveal()

func _set_actor(id: String) -> void:
	var tex: Texture2D = GameManager.assessment_avatar if GameManager.assessment_avatar else UI.BOY
	match id:
		"Ex2","Ci2": tex = preload("res://assets/characters/fangyao.png")
		"Ex6","T3": tex = preload("res://assets/characters/sunhao.png")
		"Ci5","Co3": tex = preload("res://assets/characters/xulele.png") if tex == UI.GIRL else UI.GIRL
		"F1","F6": tex = preload("res://assets/characters/wangyinuo.png")
	var region := AtlasTexture.new()
	region.atlas = tex
	region.region = Rect2(0,0,16,24)
	_mini.texture = region

func _reveal() -> void:
	if _motion:
		_motion.kill()
	_delay.stop()
	_toggle.hide()
	panel.show()
	if _option_scroll.visible and _item_started_ms < 0:
		_item_started_ms = Time.get_ticks_msec()
	var y := 582.0-panel.size.y
	if _option_scroll.visible and _story_index==3 and _index in [3,4,5]:
		y = 38.0
	panel.position.y = y+24
	panel.modulate.a = 0.25
	_motion = create_tween().set_parallel()
	_motion.tween_property(panel,"position:y",y,0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(panel,"modulate:a",1.0,0.17)

func _show_intro() -> void:
	_layout(false)
	_story_stage.call("show_beat",-1)
	_progress.text = "故事 %d / 5    ·    共 %d 题" % [_story_index+1,_items.size()]
	_speaker.text = "故事开始"
	_prompt.text = "请代入这个故事中的人物，选择最接近自己实际想法、感受或做法的回答。每题只能选择一个选项。这里没有统一的正确或错误答案。这个故事完成后会单独保存，你可以回到小镇继续探索。"
	_option_scroll.hide()
	_reveal()

func _show_item() -> void:
	_layout(false)
	_stamp += 1
	var item: Dictionary = _items[_index]
	if _story_stage.has_method("show_beat"):
		_story_stage.call("show_beat",_index)
	_selected_option = -1
	_item_started_ms = -1
	_progress.text = "%d / %d" % [_index+1,_items.size()]
	_progress.size.x = 76
	_progress.position.x = 442
	_speaker.text = "此刻的你"
	_prompt.text = str(item.prompt)
	_prompt.size.y = clampf(_prompt.get_content_height()+3,23,94)
	var top := _prompt.position.y+_prompt.size.y+6
	_option_scroll.position.y = top
	_option_scroll.size.y = 102
	panel.size.y = top+114
	_option_scroll.show()
	_next.hide()
	_next.disabled = true
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	for i in range(5):
		var b := UI.button(_options,Rect2(0,0,622,38),"",_on_option_pressed.bind(i),true)
		b.custom_minimum_size.x = 622
		var tag := UI.panel(b,Rect2(8,6,26,26),UI.HONEY)
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		tag.add_theme_stylebox_override("panel",UI.box(Color("f4dfb6"),UI.PAPER,0,5))
		UI.label(tag,Rect2(0,0,26,26),str(i+1),16)
		var line := UI.label(b,Rect2(45,7,566,24),str(item.options[i]),16)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = maxf(38,line.get_minimum_size().y+14)
		b.accessibility_name = str(item.options[i])
	_option_scroll.scroll_vertical = 0
	panel.hide()
	_toggle.text = "查看问题"
	_toggle.show()
	# Leave the stage unobstructed for story-specific animated beats.
	var seconds := float(BEAT_SECONDS.get(item.id,1.1))
	_delay.start(seconds)

func story_ai_enabled() -> bool:
	var args = OS.get_cmdline_user_args()
	var explicit_demo = "--town-demo" in args and "--v3-ai" in args
	return (_record_path_override.is_empty() or explicit_demo) and AIManager.is_configured()

func _on_option_pressed(option_index: int) -> void:
	if _selected_option >= 0 or _index < 0 or _index >= _items.size() or _confirm:
		return
	_selected_option = option_index
	var item: Dictionary = _items[_index]
	_answers.append({
		"item_id": str(item["id"]),
		"option_id": option_index + 1,
		"option_text": str(item["options"][option_index]),
		"item_score": float(item["scores"][option_index]),
		"response_seconds": snappedf(float(Time.get_ticks_msec() - _item_started_ms) / 1000.0, 0.01) if _item_started_ms >= 0 else 0.0,
	})
	for child in _options.get_children():
		child.disabled = true
	_option_scroll.visible = false
	_next.show()
	_next.text = "保存并结束" if _index == _items.size() - 1 else "继续故事  ›"
	_next.disabled = false
	_delay.stop()
	var event := memory.observe(str(item.id),option_index)
	_layout(true)
	_set_actor("" if event.is_empty() else str(item.id))
	if event.is_empty():
		_speaker.text = "你的选择"
		_prompt.text = str(item.options[option_index])
		var transition := _transition_for_item(str(item.id))
		if transition != "故事继续。":
			_prompt.text += "\n\n"+transition
	else:
		_speaker.text = event.speaker
		if str(item.id) == "Ex2":
			if _story_stage.has_method("end_imagination"):
				_story_stage.call("end_imagination")
		_prompt.text = event.fallback
		if story_ai_enabled() and not (item.id=="Ex2" and option_index==0):
			_prompt.text = "……"
			_request_line(event,_stamp)
			get_tree().create_timer(4.0).timeout.connect(_timeout.bind(event,_stamp))
	_reveal()

func _timeout(event: Dictionary, stamp: int) -> void:
	if stamp == _stamp and _prompt.text == "……":
		_prompt.text = event.fallback
		_stamp += 1

func _request_line(event: Dictionary, stamp: int) -> void:
	var line := await memory.generate(event)
	if stamp == _stamp and is_inside_tree():
		_prompt.text = line

func _transition_for_item(item_id: String) -> String:
	match item_id:
		"Ex1": return "大家开始讨论出游地点。"
		"Ex2": return "另一位同伴加入了谈话。"
		"Ex3": return "海边和露营两个提议都有人支持。"
		"Ex4": return "争论仍在继续。"
		"Ex5": return "最后，大家决定分成两组分别出游。"
		_: return "故事继续。"


func _on_next_pressed() -> void:
	if _busy or _confirm:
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
	_stamp += 1
	_index += 1
	if _index < _items.size():
		_show_item()
	else:
		_finish_story()


func _finish_story() -> void:
	_layout(false)
	_reveal()
	_speaker.show()
	_progress.position.x = 344
	_progress.size.x = 272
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
		_next.show()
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
	_prompt.text = "本故事的逐题答案已保存。" + ("五个故事均已完成，完整量表结果已计算并保存。" if completed_count == 5 else "回到小镇，去找下一段故事吧。")
	_finished = true
	_busy = false
	_back.disabled = false
	_next.text = "回到小镇"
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
	if _finished or _index < 0:
		_return_to_store()
		return
	if _confirm:
		return
	_confirm = ColorRect.new()
	_confirm.color = Color("19162199")
	UI.place(self,_confirm,Rect2(0,0,960,600))
	var p := UI.panel(_confirm,Rect2(240,208,480,184))
	UI.label(p,Rect2(0,25,480,60),"离开后，本篇未保存的回答会丢失。",19)
	UI.button(p,Rect2(40,105,185,44),"离开",_return_to_store,true)
	UI.button(p,Rect2(255,105,185,44),"留下继续",_stay)

func _stay() -> void:
	_confirm.queue_free()
	_confirm = null

func _return_to_store() -> void:
	_delay.stop()
	_stamp += 1
	_busy = true
	GameManager.change_scene_with_fade(STORE_PATH)
