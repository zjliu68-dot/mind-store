extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	# The audio toggle persists settings, so protect the player's real save.
	var had_save := FileAccess.file_exists(GameManager.SAVE_PATH)
	var save_backup := PackedByteArray()
	if had_save:
		save_backup = FileAccess.get_file_as_bytes(GameManager.SAVE_PATH)
	GameManager.set_audio_enabled(true)
	assert(GameManager._music_player.stream is AudioStreamMP3)
	assert(GameManager._music_player.stream.loop)
	assert(GameManager._doorbell_player.stream is AudioStreamWAV)
	GameManager.play_doorbell()
	assert(GameManager._doorbell_player.playing)
	GameManager.set_audio_enabled(false)
	assert(not GameManager._music_player.playing)
	assert(not GameManager._doorbell_player.playing)
	GameManager.set_audio_enabled(true)
	assert(GameManager._music_player.playing)
	for path in ["res://training/data/xulele_dialogue.json", "res://training/data/fangyao_dialogue.json"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert(data is Dictionary)
		assert(not str(data.get("perspective", "")).is_empty())
		assert(not str(data.get("reflection_prompt", "")).is_empty())
		var nodes: Dictionary = data["nodes"]
		var entry_id := str(data["start"])
		var choices: Array = nodes[entry_id]["choices"]
		assert(choices.size() == 3)
		assert(not str(data.get("opening", "")).is_empty())
		assert(not str(data.get("player_perspective", "")).is_empty())
		for node in nodes.values():
			for choice in node.get("choices", []):
				assert(nodes.has(choice["next"]))
			if node.has("next"):
				assert(nodes.has(node["next"]))
	var fangyao: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://training/data/fangyao_dialogue.json"))
	for index in range(1, 6):
		assert(fangyao["nodes"].has("m%d" % index))
		assert(fangyao["nodes"]["m%d" % index]["choices"].size() == 3)
	var settlement := SettlementManager.new()
	add_child(settlement)
	settlement._on_choice_selected(SettlementManager.REFLECTION_OPTIONS[2])
	settlement._reason_input.text = "我还会生气，但现在知道她也有难处。"
	settlement._on_submit()
	assert(settlement._reason_type == "text")
	assert(not settlement._reason_text.is_empty())
	# Keep the automated suite offline-safe: the configured-key live check is manual.
	var saved_url := AIManager.api_url
	var saved_key := AIManager.api_key
	var saved_model := AIManager.api_model
	AIManager.api_url = ""
	AIManager.api_key = ""
	AIManager.api_model = ""
	var reply: String = await AIManager.send_guided_reflection("测试", "对方也有难处", "没有留意", settlement._selected_choice, settlement._reason_text)
	assert(reply == AIManager.UNAVAILABLE_REPLY)
	AIManager.api_url = saved_url
	AIManager.api_key = saved_key
	AIManager.api_model = saved_model
	var weak_choices: Array[Dictionary] = [{"dimension": "empathy", "score": 0}, {"dimension": "emotion_regulation", "score": 2}]
	assert(TrainingBank.weakest_dimension(weak_choices) == "empathy")
	assert(TrainingBank.select_scenario(weak_choices).get("dimension") == "empathy")
	var chat := ReflectionChatUI.new()
	add_child(chat)
	chat.open(weak_choices)
	assert(chat._panel.visible)
	assert(chat._scenario.get("dimension") == "empathy")
	chat.finished.emit()
	await get_tree().process_frame
	assert(not chat._panel.visible)
	chat.queue_free()
	var record := {"story": "测试", "initial_choice": "第一次", "perspective_seen": true, "reflection_choice": settlement._selected_choice, "reason_text": settlement._reason_text}
	var test_path := "user://reflection_contract_test.json"
	assert(GameManager.save_reflection_record_to(test_path, record))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	assert(saved is Array and saved.back()["initial_choice"] == "第一次")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var story_data = JSON.parse_string(FileAccess.get_file_as_string("res://training/data/xulele_dialogue.json"))
	var flow := SettlementManager.new()
	add_child(flow)
	flow.start_settlement("许乐乐", story_data, "他可能是故意不理我的。")
	await get_tree().create_timer(1.0).timeout
	var monologue := flow.get_child(flow.get_child_count() - 1) as InnerMonologueUI
	assert(monologue != null and monologue._panel.visible)
	monologue.dismissed.emit()
	await get_tree().create_timer(1.2).timeout
	assert(monologue._panel.visible)
	monologue.dismissed.emit()
	await get_tree().create_timer(1.2).timeout
	assert(monologue._panel.visible)
	monologue.dismissed.emit()
	await get_tree().create_timer(0.5).timeout
	assert(flow._panel.visible)
	assert(GameManager.is_input_locked)
	flow.queue_free()
	GameManager.set_input_locked(false)
	if had_save:
		var file := FileAccess.open(GameManager.SAVE_PATH, FileAccess.WRITE)
		if file:
			file.store_buffer(save_backup)
			file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.SAVE_PATH))
	print("Reflection flow data test passed")
	get_tree().quit()
