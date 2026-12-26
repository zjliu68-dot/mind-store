extends Node

signal story_unlocked_changed(story_name: String, unlocked: bool)
signal story_completed_changed(story_name: String, completed: bool)
signal interaction_prompt_requested(text: String)
signal interaction_prompt_hidden
signal toast_requested(text: String)
signal progress_reset
signal experience_mode_changed(mode: String)

var is_input_locked := false
var pending_settlement_text := ""
var opening_seen := false
var audio_enabled := true
## Session-only choice: remembering it keeps returning to Home from re-asking
## for AI on a machine where the story is being played offline.
var offline_mode := false

const MODE_ASSESSMENT := "assessment"
const MODE_TRAINING := "training"
## Session-only mode switch. Training remains the default so existing saves and
## the original project flow keep working until the assessment stories arrive.
var experience_mode := MODE_TRAINING

const SAVE_PATH := "user://story_save.cfg"
const REFLECTION_PATH := "user://reflection_records.json"
const ASSESSMENT_PATH := "user://assessment_records.json"
const ASSESSMENT_PROGRESS_PATH := "user://assessment_progress.json"
const ASSESSMENT_STORY_IDS := ["excursion", "teamwork", "moving", "festival", "birthday"]
var assessment_origin := Vector2.INF
const TRAINING_TITLES := ["校园日常", "家庭经历", "同伴矛盾", "关心他人", "社交选择"]
const KEEPSAKES := ["暖心糖","妈妈的信","小模型","星空画","薄荷糖"]
var display_slots: Array[int] = [-1,-1,-1,-1,-1]
var campus_stars: Array[int] = []
var campus_echoes: Dictionary = {}
const Student = preload("res://training/scripts/StudentAvatar.gd")
const FITTING_ROOM := "res://training/scenes/StudentRoom.tscn"
var student: Dictionary = {}
var _training_sprite: Texture2D
const Friends = preload("res://training/scripts/PartnerData.gd")
var friends := Friends.new()
var partner_destination := -1
var partner_save_path := ""
signal partner_added(id: int)

func meet_partner(id: int, path := "") -> void:
	if is_training_mode() and friends.meet(id):
		save_game(partner_save_path if path.is_empty() else path)
		partner_added.emit(id)

func remember_partner(key: String, path := "") -> void:
	if is_training_mode() and friends.remember(key):
		save_game(partner_save_path if path.is_empty() else path)

var training_index := 0
var training_stamps: Array[String] = []
var selected_assessment_story := "excursion"
const BGM_STREAM := preload("res://assets/audio/bgm.mp3")
const DOORBELL_STREAM := preload("res://assets/audio/doorbell.wav")
const STORY_NAMES := ["许乐乐", "方瑶", "孙浩", "纪云月", "王一诺"]
const MAIN_STORY_NAMES := ["许乐乐", "方瑶"]
const SAVE_VERSION := 2

var story_unlocked: Dictionary = {
	"许乐乐": true,
	"方瑶": false,
	"孙浩": false,
	"纪云月": false,
	"王一诺": false,
}
var story_completed: Dictionary = {
	"许乐乐": false,
	"方瑶": false,
	"孙浩": false,
	"纪云月": false,
	"王一诺": false,
}
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _music_player: AudioStreamPlayer
var _doorbell_player: AudioStreamPlayer
var _transitioning := false


func _ready() -> void:
	load_game()
	_setup_audio()


func _setup_audio() -> void:
	_music_player = AudioStreamPlayer.new()
	var looped_music := BGM_STREAM.duplicate() as AudioStreamMP3
	looped_music.loop = true
	_music_player.stream = looped_music
	_music_player.volume_db = -18.0
	add_child(_music_player)
	_doorbell_player = AudioStreamPlayer.new()
	_doorbell_player.stream = DOORBELL_STREAM
	_doorbell_player.volume_db = -9.0
	add_child(_doorbell_player)
	if audio_enabled:
		_music_player.play()


func set_experience_mode(mode: String) -> void:
	if mode not in [MODE_ASSESSMENT, MODE_TRAINING]:
		push_warning("未知体验模式: " + mode)
		return
	if experience_mode == mode:
		return
	experience_mode = mode
	experience_mode_changed.emit(mode)


func student_name(fallback := "你") -> String:
	return student.get("name",fallback) if is_training_mode() else fallback

func student_texture() -> Texture2D:
	if not is_training_mode():
		return preload("res://assets/characters/player.png")
	if _training_sprite == null:
		_training_sprite = Student.new().sheet(Student.DEFAULT if student.is_empty() else student)
	return _training_sprite

func register_student(data: Dictionary, path := "") -> bool:
	var next := Student.restore(data,TRAINING_TITLES,training_stamps,campus_stars)
	if not is_training_mode() or next.is_empty():
		return false
	var old := student
	student = next
	if not save_game(path):
		student = old
		return false
	_training_sprite = null
	return true

func is_assessment_mode() -> bool:
	return experience_mode == MODE_ASSESSMENT


func is_training_mode() -> bool:
	return experience_mode == MODE_TRAINING


func get_experience_mode_label() -> String:
	return "测评模式" if is_assessment_mode() else "训练模式"


func play_doorbell() -> void:
	if audio_enabled:
		_doorbell_player.stop()
		_doorbell_player.play()


func set_audio_enabled(enabled: bool) -> void:
	if audio_enabled == enabled:
		return
	audio_enabled = enabled
	if enabled:
		_music_player.play()
	else:
		_music_player.stop()
		_doorbell_player.stop()
	save_game()


func change_scene_with_fade(scene_path: String, unlock_after: bool = false) -> void:
	if _transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("找不到场景: " + scene_path)
		return
	_transitioning = true
	_ensure_fade_nodes()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_in := create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 1.0, 0.5)
	await fade_in.finished
	var change_error := get_tree().change_scene_to_file(scene_path)
	if change_error != OK:
		push_error("切换场景失败: %s (%s)" % [scene_path, change_error])
	await get_tree().process_frame
	var fade_out := create_tween()
	fade_out.tween_property(_fade_rect, "color:a", 0.0, 0.5)
	await fade_out.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unlock_after:
		set_input_locked(false)
	_transitioning = false


func is_story_unlocked(story_name: String) -> bool:
	return bool(story_unlocked.get(story_name, false))


func is_story_completed(story_name: String) -> bool:
	return bool(story_completed.get(story_name, false))


func unlock_story(story_name: String) -> void:
	if not story_unlocked.has(story_name):
		push_warning("未知故事: " + story_name)
		return
	if story_name == "许乐乐" and not story_unlocked["方瑶"]:
		story_unlocked["方瑶"] = true
		story_unlocked_changed.emit("方瑶", true)
	elif not story_unlocked[story_name]:
		story_unlocked[story_name] = true
		story_unlocked_changed.emit(story_name, true)
	save_game()


func mark_story_completed(story_name: String) -> void:
	if not story_completed.has(story_name):
		push_warning("未知故事: " + story_name)
		return
	if not story_unlocked.get(story_name, false):
		story_unlocked[story_name] = true
		story_unlocked_changed.emit(story_name, true)
	if not story_completed[story_name]:
		story_completed[story_name] = true
		story_completed_changed.emit(story_name, true)
	save_game()


func are_main_stories_completed() -> bool:
	for story_name in MAIN_STORY_NAMES:
		if not bool(story_completed.get(story_name, false)):
			return false
	return true


## The finale is available only after both core stories have been finished.
func is_finale_available() -> bool:
	return are_main_stories_completed()


func save_game(path: String = "") -> bool:
	if path.is_empty():
		path = SAVE_PATH
	var config := ConfigFile.new()
	config.set_value("progress", "version", SAVE_VERSION)
	config.set_value("training_v2", "stamps", training_stamps)
	config.set_value("training_v2","partners",friends.snapshot())
	if not student.is_empty():
		config.set_value("training_v2","student",student)
	config.set_value("training_v2", "display", display_slots)
	config.set_value("training_v2", "stars", campus_stars)
	config.set_value("training_v2", "echoes", campus_echoes)
	config.set_value("progress", "campus_opening_seen", opening_seen)
	config.set_value("settings", "audio_enabled", audio_enabled)
	for story_name in STORY_NAMES:
		config.set_value("stories", story_name, bool(story_unlocked.get(story_name, false)))
		config.set_value("completed", story_name, bool(story_completed.get(story_name, false)))
	var error := config.save(path)
	if error != OK:
		push_error("存档失败，错误码: %s" % error)
	return error == OK


func save_reflection_record(record: Dictionary) -> bool:
	return save_reflection_record_to(REFLECTION_PATH, record)


func save_assessment_record(record: Dictionary) -> bool:
	return save_reflection_record_to(ASSESSMENT_PATH, record)


func load_assessment_progress(path: String = ASSESSMENT_PROGRESS_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"stories": {}}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary and parsed.get("stories", {}) is Dictionary else {"stories": {}}


func save_assessment_story(record: Dictionary, progress_path: String = ASSESSMENT_PROGRESS_PATH, final_path: String = ASSESSMENT_PATH) -> bool:
	var story_id := str(record.get("story_id", ""))
	if story_id not in ASSESSMENT_STORY_IDS:
		return false
	var progress := load_assessment_progress(progress_path)
	var stories: Dictionary = progress.get("stories", {})
	stories[story_id] = record
	progress["stories"] = stories
	var file := FileAccess.open(progress_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(progress, "\t"))
	file.flush()
	if file.get_error() != OK:
		return false
	if stories.size() != 5:
		return true
	var all_answers: Array[Dictionary] = []
	for id in ASSESSMENT_STORY_IDS:
		if not stories.has(id):
			return true
		for answer in stories[id].get("answers", []):
			all_answers.append(answer)
	var scoring = load("res://assessment/scripts/AssessmentScoring.gd")
	var results: Dictionary = scoring.calculate(all_answers)
	if results.is_empty():
		return false
	var final_record := {"instrument": "DCSE-J", "version": "localized_game_33_items", "stories": stories, "answers": all_answers, "results": results, "complete_scale": true, "completed_at": Time.get_datetime_string_from_system(true)}
	return save_reflection_record_to(final_path, final_record)


func save_reflection_record_to(path: String, record: Dictionary) -> bool:
	var records: Array = []
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Array:
			push_error("反思记录文件格式错误，未覆盖原文件")
			return false
		records = parsed
	records.append(record)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("无法保存反思记录，错误码: %s" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(records, "\t"))
	file.flush()
	return file.get_error() == OK


func load_game(path: String = "") -> void:
	if path.is_empty():
		path = SAVE_PATH
	_reset_runtime_state()
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var saved_stamps = config.get_value("training_v2","stamps",[])
	if saved_stamps is Array or saved_stamps is PackedStringArray:
		for title in TRAINING_TITLES:
			if title in saved_stamps:
				training_stamps.append(title)
	var slots = config.get_value("training_v2","display",[])
	if slots is Array:
		for j in mini(5,slots.size()):
			var id = slots[j]
			if id is int and id >= 0 and id < 5 and TRAINING_TITLES[id] in training_stamps and id not in display_slots:
				display_slots[j] = id
	var stars = config.get_value("training_v2","stars",[])
	if stars is Array:
		for id in [6,7,8]:
			if id in stars:
				campus_stars.append(id)
	student = Student.restore(config.get_value("training_v2","student",{}),TRAINING_TITLES,training_stamps,campus_stars)
	var echoes = config.get_value("training_v2","echoes",{})
	if echoes is Dictionary:
		for id in 5:
			if TRAINING_TITLES[id] in training_stamps and echoes.get(id) is String:
				campus_echoes[id] = echoes[id].left(72)
	friends.restore(config.get_value("training_v2","partners",{}),training_stamps,TRAINING_TITLES,campus_echoes,campus_stars)
	opening_seen = bool(config.get_value("progress", "campus_opening_seen", false))
	audio_enabled = bool(config.get_value("settings", "audio_enabled", true))
	for story_name in STORY_NAMES:
		if config.has_section_key("stories", story_name):
			story_unlocked[story_name] = bool(config.get_value("stories", story_name))
		if config.has_section_key("completed", story_name):
			story_completed[story_name] = bool(config.get_value("completed", story_name))
	# Compatibility with the older save that used the working name 周小萌.
	if config.has_section_key("stories", "周小萌") and not config.has_section_key("stories", "纪云月"):
		story_unlocked["纪云月"] = bool(config.get_value("stories", "周小萌"))
	# Older builds unlocked 方瑶 at the end of 许乐乐's settlement without storing
	# a completion flag. 方瑶 can only be unlocked that way, so infer the flag.
	if story_unlocked.get("方瑶", false) and not story_completed.get("许乐乐", false):
		story_completed["许乐乐"] = true


func _reset_runtime_state() -> void:
	friends = Friends.new()
	partner_destination = -1
	student = {}
	_training_sprite = null
	training_stamps.clear()
	display_slots.fill(-1)
	campus_stars.clear()
	campus_echoes.clear()
	training_index = 0
	opening_seen = false
	audio_enabled = true
	pending_settlement_text = ""
	for story_name in STORY_NAMES:
		story_unlocked[story_name] = story_name == "许乐乐"
		story_completed[story_name] = false


func reset_progress() -> void:
	# Resetting progress must not silently change the player's audio setting.
	var keep_audio := audio_enabled
	_reset_runtime_state()
	audio_enabled = keep_audio
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	save_game()
	progress_reset.emit()
	for story_name in STORY_NAMES:
		story_unlocked_changed.emit(story_name, bool(story_unlocked[story_name]))
		story_completed_changed.emit(story_name, false)


func show_interaction_prompt(text: String) -> void:
	interaction_prompt_requested.emit(text)


func hide_interaction_prompt() -> void:
	interaction_prompt_hidden.emit()


func show_toast(text: String) -> void:
	toast_requested.emit(text)


func set_input_locked(locked: bool) -> void:
	is_input_locked = locked


func _ensure_fade_nodes() -> void:
	if is_instance_valid(_fade_layer):
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	_fade_layer.name = "SceneFadeLayer"
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)
