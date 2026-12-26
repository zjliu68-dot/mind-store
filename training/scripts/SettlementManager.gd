class_name SettlementManager
extends Node2D

signal reflection_submitted

const REFLECTION_OPTIONS := [
	"我觉得和刚才不太一样了。",
	"我还是觉得对方可能是故意的。",
	"也许不是故意的，但我还是会生气。",
	"我还没想清楚。",
	"我想用自己的话说。",
]
const OFFLINE_REPLY := "阿朵把你说的话轻轻记在本子上，没有急着评价。"

var _shade: ColorRect
var _panel: PanelContainer
var _choice_box: VBoxContainer
var _reason_box: VBoxContainer
var _reason_input: TextEdit
var _record_button: Button
var _voice_button: Button
var _status: Label
var _selected_choice := ""
var _reason_text := ""
var _reason_type := "skipped"
var _voice_path := ""
var _recorder: AudioEffectRecord
var _mic_player: AudioStreamPlayer
var _recording := false
var _input_purpose := ""
var _asr_busy := false
var _submitted := false
var _settlement_finished := false
var journey := false
const Journal = preload("res://training/scripts/JourneyUI.gd")

func _ready() -> void:
	_build_ui()

func start_settlement(story_name: String, story_data: Dictionary, initial_choice: String, final_choice_node: String = "", scored_choices: Array[Dictionary] = []) -> void:
	GameManager.set_input_locked(true)
	var monologue := InnerMonologueUI.new()
	add_child(monologue)
	if journey:
		monologue._panel.position = Vector2(56,320)
		monologue._panel.size = Vector2(848,246)
		monologue._panel.add_theme_stylebox_override("panel",Journal.tile(Journal.CREAM,Journal.INK,4,4))
		monologue._label.size = Vector2(788,157)
		monologue._label.add_theme_color_override("default_color",Journal.INK)
		monologue._label.add_theme_font_size_override("normal_font_size",19)
		var advance := Button.new()
		advance.text = "点击继续   ›"
		advance.position = Vector2(666,188)
		advance.size = Vector2(154,42)
		Journal.dress(advance,true)
		monologue.enable_continue(advance)
	await _fade_to(0.25 if journey else 0.95)
	var perspective := str(story_data.get("perspective", ""))
	var perspective_by_choice: Dictionary = story_data.get("perspective_by_choice", {})
	if not final_choice_node.is_empty() and perspective_by_choice.has(final_choice_node):
		perspective = str(perspective_by_choice[final_choice_node])
	var perspective_started_ms := Time.get_ticks_msec()
	var player_perspective := str(story_data.get("player_perspective", ""))
	if not player_perspective.is_empty():
		await monologue.show_monologue("%s的视角\n%s" % [story_name, player_perspective])
	var other_name := "妈妈" if story_name == "方瑶" else "孙浩"
	var heading := GameManager.student_name("我")+"的手记" if journey else other_name + "的视角"
	var entry := str(story_data.get("diary", perspective)) if journey else perspective
	await monologue.show_monologue("%s\n%s" % [heading, entry])
	var perspective_duration_seconds := snappedf(float(Time.get_ticks_msec() - perspective_started_ms) / 1000.0, 0.01)
	await _fade_to(0.0)
	await monologue.show_monologue("阿朵\n%s" % str(story_data.get("reflection_prompt", "刚才的想法有变化吗？")))
	_panel.visible = true
	await reflection_submitted
	_panel.visible = false
	var record := {
		"story": story_name,
		"recorded_at": Time.get_datetime_string_from_system(true),
		"initial_choice": initial_choice,
		"perspective_seen": true,
		"perspective_experience": perspective,
		"perspective_duration_seconds": perspective_duration_seconds,
		"reflection_choice": _selected_choice,
		"reason_type": _reason_type,
		"reason_text": _reason_text,
		"voice_path": _voice_path,
		"scored_choices": scored_choices,
	}
	if journey:
		record["training_choices"] = record["scored_choices"]
		record.erase("scored_choices")
		record["mode"] = "training_v2"
		record["diary"] = entry
	if not GameManager.save_reflection_record(record):
		await monologue.show_monologue("记录暂时没有保存成功。请检查存储空间后重新体验。")
		GameManager.change_scene_with_fade("res://shared/scenes/Main.tscn", true)
		return
	# AI is an optional layer: when it is not configured the core reflection flow
	# still reads as a complete scene instead of showing a connection error.
	var ado_reply := OFFLINE_REPLY
	if AIManager.is_configured():
		ado_reply = await AIManager.send_guided_reflection(story_name, perspective, initial_choice, _selected_choice, _reason_text)
		if ado_reply.is_empty() or ado_reply == AIManager.UNAVAILABLE_REPLY:
			ado_reply = OFFLINE_REPLY
	await monologue.show_monologue("阿朵\n%s" % ado_reply)
	if AIManager.is_configured():
		var chat := ReflectionChatUI.new()
		add_child(chat)
		var practice: Array[Dictionary] = []
		if journey:
			# Pick a related exercise without assigning a psychological score.
			practice.append({"dimension": scored_choices.back()["dimension"]})
		await chat.open(practice if journey else scored_choices)
		chat.queue_free()
	var ending := str(story_data.get("ending", ""))
	if not ending.is_empty():
		await monologue.show_monologue("阿朵\n%s" % ending)
	if not _settlement_finished:
		_settlement_finished = true
		if journey:
			if not GameManager.training_stamps.has(story_name):
				GameManager.training_stamps.append(story_name)
			var chapter := GameManager.TRAINING_TITLES.find(story_name)
			if chapter >= 0 and story_data.has("echo"):
				GameManager.campus_echoes[chapter] = story_data.echo
				GameManager.friends.remember(GameManager.Friends.BASE[chapter])
			GameManager.save_game()
		else:
			GameManager.mark_story_completed(story_name)
			GameManager.unlock_story(story_name)
		GameManager.change_scene_with_fade("res://shared/scenes/Main.tscn", true)

func _fade_to(alpha: float) -> void:
	_shade.visible = true
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", alpha, 0.5)
	await tween.finished
	if alpha == 0.0:
		_shade.visible = false

func _on_choice_selected(choice: String) -> void:
	if not _selected_choice.is_empty():
		return
	_selected_choice = choice
	_choice_box.visible = false
	_reason_box.visible = true
	_reason_input.grab_focus()
	DisplayServer.window_set_ime_active(true)

func _on_submit(skip: bool = false) -> void:
	if _asr_busy:
		_status.text = "正在识别，请稍等。"
		return
	if _recording and _input_purpose == "asr":
		_status.text = "请先停止语音输入。"
		return
	if _submitted:
		return
	_submitted = true
	if _recording:
		_stop_recording()
	if skip and not _voice_path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_voice_path))
		_voice_path = ""
	_reason_text = "" if skip else _reason_input.text.strip_edges().left(500)
	if skip or (_reason_text.is_empty() and _voice_path.is_empty()):
		_reason_type = "skipped"
	elif not _reason_text.is_empty() and not _voice_path.is_empty():
		_reason_type = "text_and_voice"
	elif not _voice_path.is_empty():
		_reason_type = "voice"
	else:
		_reason_type = "text"
	reflection_submitted.emit()

func _on_record_pressed() -> void:
	if _asr_busy:
		return
	if _recording:
		if _input_purpose == "asr":
			return
		_stop_recording()
		return
	if not _voice_path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_voice_path))
		_voice_path = ""
	_begin_capture("record")


func _on_voice_input_pressed() -> void:
	if _asr_busy:
		return
	if _recording:
		if _input_purpose == "asr":
			_stop_recording()
		else:
			_status.text = "正在录音。请先停止录音，再使用语音输入。"
		return
	if not ASRManager.is_configured():
		_status.text = ASRManager.NOT_CONFIGURED
		return
	_begin_capture("asr")


func _begin_capture(purpose: String) -> void:
	if AudioServer.get_input_device_list().is_empty():
		_status.text = "没有可用的麦克风。可以打字或跳过。"
		return
	var bus_index := AudioServer.get_bus_index("ReflectionMic")
	if bus_index < 0:
		bus_index = AudioServer.bus_count
		AudioServer.add_bus(bus_index)
		AudioServer.set_bus_name(bus_index, "ReflectionMic")
		AudioServer.set_bus_mute(bus_index, true)
		_recorder = AudioEffectRecord.new()
		AudioServer.add_bus_effect(bus_index, _recorder)
	else:
		_recorder = AudioServer.get_bus_effect(bus_index, 0) as AudioEffectRecord
	if _recorder == null:
		_status.text = "录音暂时不可用。可以打字或跳过。"
		return
	_mic_player = AudioStreamPlayer.new()
	_mic_player.stream = AudioStreamMicrophone.new()
	_mic_player.bus = "ReflectionMic"
	add_child(_mic_player)
	_recorder.set_recording_active(true)
	_mic_player.play()
	_recording = true
	_input_purpose = purpose
	if purpose == "asr":
		_voice_button.text = "停止语音输入"
		_record_button.disabled = true
		_status.text = "正在听你说……说完再点一次。"
	else:
		_record_button.text = "停止录音"
		_voice_button.disabled = true
		_status.text = "正在录音"


func _stop_recording() -> void:
	var purpose := _input_purpose
	if _recorder:
		_recorder.set_recording_active(false)
	if is_instance_valid(_mic_player):
		_mic_player.stop()
		_mic_player.queue_free()
	_mic_player = null
	_recording = false
	_input_purpose = ""
	_record_button.text = "录下原因"
	_record_button.disabled = false
	_voice_button.text = "语音输入"
	_voice_button.disabled = false
	if _recorder == null:
		_status.text = "录音未保存。可以重录、打字或跳过。"
		return
	var audio := _recorder.get_recording()
	if audio == null:
		_status.text = "录音未保存。可以重录、打字或跳过。"
		return
	var path := _save_capture(audio, "asr" if purpose == "asr" else "reason")
	if path.is_empty():
		_status.text = "录音未保存。可以重录、打字或跳过。"
		return
	if purpose == "asr":
		_voice_button.text = "识别中…"
		_voice_button.disabled = true
		_record_button.disabled = true
		_status.text = "正在识别…"
		_start_transcription(path)
	else:
		_voice_path = path
		_status.text = "录音已保存"


func _save_capture(audio: AudioStreamWAV, prefix: String) -> String:
	var directory := ProjectSettings.globalize_path("user://recordings")
	DirAccess.make_dir_recursive_absolute(directory)
	var path := "user://recordings/%s_%s_%s.wav" % [prefix, Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	if audio.save_to_wav(ProjectSettings.globalize_path(path)) != OK:
		return ""
	return path


func _start_transcription(path: String) -> void:
	_asr_busy = true
	var result: Dictionary = await ASRManager.transcribe_file(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_asr_busy = false
	if not is_inside_tree():
		return
	_voice_button.text = "语音输入"
	_voice_button.disabled = false
	_record_button.disabled = false
	if bool(result.get("success", false)):
		_append_transcript(str(result.get("text", "")))
		_status.text = "已转成文字，可以修改后再继续。"
	else:
		_status.text = str(result.get("error", ASRManager.UNAVAILABLE))


func _append_transcript(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty():
		return
	var existing := _reason_input.text.strip_edges()
	_reason_input.text = clean if existing.is_empty() else existing + "\n" + clean
	_reason_input.grab_focus()
	var line := _reason_input.get_line_count() - 1
	_reason_input.set_caret_line(line)
	_reason_input.set_caret_column(_reason_input.get_line(line).length())

func _exit_tree() -> void:
	if _recording and _recorder:
		_recorder.set_recording_active(false)
	if is_instance_valid(_mic_player):
		_mic_player.stop()

func _build_ui() -> void:
	var shade_layer := CanvasLayer.new()
	shade_layer.layer = 50
	add_child(shade_layer)
	_shade = ColorRect.new()
	_shade.color = Color(0.04, 0.05, 0.06, 0.0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	shade_layer.add_child(_shade)
	var form_layer := CanvasLayer.new()
	form_layer.layer = 70
	add_child(form_layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(150, 95)
	_panel.custom_minimum_size = Vector2(660, 410)
	_panel.visible = false
	form_layer.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	_panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	var heading := Label.new()
	heading.text = "再想一次"
	heading.add_theme_font_size_override("font_size", 23)
	content.add_child(heading)
	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 8)
	content.add_child(_choice_box)
	var question := Label.new()
	question.text = "如果现在重新面对这件事，你还会怎么想？"
	_choice_box.add_child(question)
	var options := REFLECTION_OPTIONS
	if journey:
		options = ["我愿意再试一次刚才的做法。", "我想换一种说法。", "我想先听听对方的想法。", "我还需要一点时间。", "我想用自己的话说。"]
	for option in options:
		var button := Button.new()
		button.text = option
		button.pressed.connect(_on_choice_selected.bind(option))
		_choice_box.add_child(button)
	_reason_box = VBoxContainer.new()
	_reason_box.visible = false
	_reason_box.add_theme_constant_override("separation", 10)
	content.add_child(_reason_box)
	var reason_label := Label.new()
	reason_label.text = "愿意说说为什么吗？可以打字、语音输入，也可以直接跳过。"
	_reason_box.add_child(reason_label)
	_reason_input = TextEdit.new()
	_reason_input.custom_minimum_size = Vector2(600, 130)
	_reason_input.placeholder_text = "写下或说出你的想法"
	_reason_box.add_child(_reason_input)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	_reason_box.add_child(actions)
	_voice_button = Button.new()
	_voice_button.text = "语音输入"
	_voice_button.tooltip_text = "把说的话转成文字；音频会发送到语音识别服务。"
	_voice_button.pressed.connect(_on_voice_input_pressed)
	actions.add_child(_voice_button)
	_record_button = Button.new()
	_record_button.text = "录下原因"
	_record_button.pressed.connect(_on_record_pressed)
	actions.add_child(_record_button)
	var submit := Button.new()
	submit.text = "继续"
	submit.pressed.connect(_on_submit)
	actions.add_child(submit)
	var skip := Button.new()
	skip.text = "跳过"
	skip.pressed.connect(_on_submit.bind(true))
	actions.add_child(skip)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(600, 32)
	_reason_box.add_child(_status)
	if journey:
		_panel.add_theme_stylebox_override("panel",Journal.tile(Journal.CREAM,Journal.INK,4,4))
		for l in [heading,question,reason_label,_status]:
			l.add_theme_color_override("font_color",Journal.INK)
		for b in _choice_box.get_children()+actions.get_children():
			if b is Button:
				Journal.dress(b,b == submit)
				b.custom_minimum_size.y = 44
		_reason_input.add_theme_stylebox_override("normal",Journal.tile(Color("fffaf0"),Color("bc8859")))
		_reason_input.add_theme_color_override("font_color",Journal.INK)
		_reason_input.add_theme_color_override("caret_color",Journal.INK)
		_reason_input.add_theme_color_override("font_placeholder_color",Color("836451"))
