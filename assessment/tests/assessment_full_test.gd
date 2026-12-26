extends Node

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var ids := ["excursion", "teamwork", "moving", "festival", "birthday"]
	var counts := [6, 6, 7, 7, 7]
	var props := ["XuLeLe", "FangYao", "SunHao", "JiYunYue", "WangYiNuo"]
	var previous_mode := GameManager.experience_mode
	var previous_story := GameManager.selected_assessment_story
	var previous_offline := GameManager.offline_mode
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	GameManager.offline_mode = true
	var progress_path := "res://assessment/tests/.assessment_progress_roundtrip.json"
	var final_path := "res://assessment/tests/.assessment_final_roundtrip.json"
	var packed: PackedScene = load("res://assessment/scenes/AssessmentFull.tscn")
	assert(packed != null)
	for story_index in range(5):
		GameManager.selected_assessment_story = ids[story_index]
		var assessment = packed.instantiate()
		assessment._record_path_override = progress_path
		assessment._final_path_override = final_path
		add_child(assessment)
		await get_tree().process_frame
		assert(assessment._items.size() == counts[story_index])
		assessment._on_next_pressed()
		for item_index in range(counts[story_index]):
			assessment._on_option_pressed(0)
			assessment._on_next_pressed()
		assert(assessment._finished)
		assert(not assessment._back.disabled and not assessment._next.disabled)
		var progress := GameManager.load_assessment_progress(progress_path)
		assert(progress["stories"].size() == story_index + 1)
		assessment.queue_free()
		await get_tree().process_frame
	var final_records = JSON.parse_string(FileAccess.get_file_as_string(final_path))
	assert(final_records is Array and final_records.size() == 1)
	assert(final_records[0]["answers"].size() == 33)
	assert(final_records[0]["results"].has("understanding"))
	assert(final_records[0]["results"].has("regulation_assertiveness"))
	assert(final_records[0]["results"].has("consistency_d"))
	var store = load("res://shared/scenes/Main.tscn").instantiate()
	add_child(store)
	await get_tree().process_frame
	for i in range(5):
		var prop_name: String = props[i]
		var prop := store.get_node_or_null("StoryProps/" + prop_name) as InteractableArea
		assert(prop != null and prop.prompt_text.contains("测评"))
		assert(store.ASSESSMENT_STORIES[GameManager.STORY_NAMES[i]]["id"] == ids[i])
	store.queue_free()
	await get_tree().process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(progress_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(final_path))
	GameManager.offline_mode = previous_offline
	GameManager.selected_assessment_story = previous_story
	GameManager.set_experience_mode(previous_mode)
	print("Assessment full checks passed")
	get_tree().quit(0)
