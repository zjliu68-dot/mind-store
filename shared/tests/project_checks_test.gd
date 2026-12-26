extends Node

## Project-wide checks that do not need a display server:
## data graphs, final choice wiring, Aduo layers, training bank, save state,
## the finale scene, and the store prop states.

const STORY_FILES := ["res://training/data/xulele_dialogue.json", "res://training/data/fangyao_dialogue.json"]
const DIMENSIONS := ["emotion_recognition", "emotion_regulation", "emotion_understanding", "emotion_expression", "empathy"]
const SAVE_VERSION := 2

var _failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("checks: story data")
	_test_story_data()
	print("checks: assessment pilot")
	_test_assessment_pilot()
	print("checks: aduo data")
	_test_aduo_data()
	print("checks: finale data")
	_test_finale_data()
	print("checks: training bank")
	_test_training_bank()
	print("checks: offline ai")
	await _test_offline_ai_contract()
	print("checks: asr helpers")
	await _test_asr_helpers()
	print("checks: asr config")
	_test_asr_config_preservation()
	print("checks: settlement voice")
	await _test_settlement_voice_ui()
	print("checks: layer selection")
	_test_layer_selection()
	print("checks: dialogue engine")
	await _test_dialogue_engine()
	print("checks: progress roundtrip")
	_test_progress_roundtrip()
	print("checks: reset progress")
	_test_reset_progress()
	print("checks: experience modes")
	_test_experience_modes()
	print("checks: home offline gate")
	await _test_home_offline_gate()
	print("checks: finale scene")
	await _test_finale_scene()
	print("checks: store props")
	await _test_store_props()
	if _failures.is_empty():
		print("Project checks passed")
		get_tree().quit(0)
	else:
		print("Project checks FAILED: %d" % _failures.size())
		for failure in _failures:
			print(" - " + failure)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	_failures.append(message)
	push_error("CHECK FAILED: " + message)


func _load_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _test_assessment_pilot() -> void:
	var data := _load_json("res://assessment/data/dcsej_full.json")
	var stories: Array = data.get("stories", [])
	_check(stories.size() == 5, "测评应有5个故事")
	if stories.size() != 5:
		return
	var counts := [6, 6, 7, 7, 7]
	for i in range(5):
		var items: Array = stories[i].get("items", [])
		_check(items.size() == counts[i], "测评故事题数不正确")
		for item in items:
			_check(item.get("options", []).size() == 5, "测评题应保留5个选项")
			_check(item.get("scores", []).size() == 5, "测评题应保留5个对应分值")
	_check(stories[0]["items"][0]["scores"] == [0, 3, 0, 5, 1], "Ex1评分表改变")
	_check(ResourceLoader.exists("res://assessment/scenes/AssessmentFull.tscn"), "完整测评场景缺失")


func _test_story_data() -> void:
	for path in STORY_FILES:
		var data := _load_json(path)
		_check(not data.is_empty(), "%s 不是合法 JSON" % path)
		if data.is_empty():
			continue
		var nodes: Dictionary = data.get("nodes", {})
		var start := str(data.get("start", ""))
		_check(nodes.has(start), "%s 的 start 节点不存在" % path)
		for key in ["opening", "player_perspective", "perspective", "reflection_prompt", "ending"]:
			_check(not str(data.get(key, "")).strip_edges().is_empty(), "%s 缺少 %s" % [path, key])
		for node_id in nodes:
			var node: Variant = nodes[node_id]
			_check(node is Dictionary, "%s 节点 %s 不是对象" % [path, node_id])
			if not node is Dictionary:
				continue
			_check(not str(node.get("text", "")).strip_edges().is_empty(), "%s 节点 %s 没有正文" % [path, node_id])
			var body := str(node.get("text", ""))
			if node.has("feedback_base"):
				_check(not str(node["feedback_base"]).strip_edges().is_empty(), "%s 节点 %s 的 feedback_base 为空" % [path, node_id])
				_check(body.contains("{{aduo}}"), "%s 节点 %s 有预设反馈但正文缺少 {{aduo}} 占位符" % [path, node_id])
			if body.contains("{{aduo}}"):
				_check(node.has("feedback_base"), "%s 节点 %s 有占位符但缺少 feedback_base" % [path, node_id])
			if node.has("next") and str(node.get("speaker", "")) == "阿朵":
				_check(node.has("feedback_base"), "%s 节点 %s 是阿朵分支但缺少 feedback_base" % [path, node_id])
			var choices: Array = node.get("choices", [])
			var seen_texts := {}
			for choice in choices:
				_check(choice is Dictionary, "%s 节点 %s 的选项不是对象" % [path, node_id])
				if not choice is Dictionary:
					continue
				var next := str(choice.get("next", ""))
				_check(nodes.has(next), "%s 节点 %s 的 next 指向不存在的 %s" % [path, node_id, next])
				var text := str(choice.get("text", ""))
				_check(not text.is_empty(), "%s 节点 %s 有空选项" % [path, node_id])
				_check(not seen_texts.has(text), "%s 节点 %s 的选项重复: %s" % [path, node_id, text])
				seen_texts[text] = true
				_check(choice.has("dimension"), "%s 节点 %s 的选项缺少 dimension" % [path, node_id])
				_check(str(choice.get("dimension", "")) in DIMENSIONS, "%s 节点 %s 的 dimension 未知" % [path, node_id])
				var score := int(choice.get("score", -1))
				_check(score >= 0 and score <= 2, "%s 节点 %s 的 score 越界: %s" % [path, node_id, score])
				var next_node: Variant = nodes.get(next, {})
				_check(next_node is Dictionary and next_node.has("feedback_base"), "%s 节点 %s 的选项缺少 AI 反馈预设: %s" % [path, node_id, next])
				if next_node is Dictionary:
					_check(str(next_node.get("text", "")).contains("{{aduo}}"), "%s 节点 %s 的 AI 反馈预设缺少占位符" % [path, next])
			if node.has("next"):
				_check(nodes.has(str(node["next"])), "%s 节点 %s 的 next 指向不存在的节点" % [path, node_id])
		# Every node should be reachable from the start; orphans silently never play.
		var reachable := _reachable_nodes(nodes, start)
		for node_id in nodes:
			_check(reachable.has(node_id), "%s 存在不可达节点 %s" % [path, node_id])
		# Final-choice wiring decides which other-side perspective is shown.
		if data.has("final_choice_node"):
			var final_node := str(data["final_choice_node"])
			_check(nodes.has(final_node), "%s 的 final_choice_node 不存在: %s" % [path, final_node])
			var perspectives: Dictionary = data.get("perspective_by_choice", {})
			_check(not perspectives.is_empty(), "%s 有 final_choice_node 却没有 perspective_by_choice" % path)
			for choice in nodes.get(final_node, {}).get("choices", []):
				var target := str(choice.get("next", ""))
				_check(perspectives.has(target), "%s 的终选分支 %s 没有对应视角" % [path, target])
				_check(not str(perspectives.get(target, "")).strip_edges().is_empty(), "%s 的视角文本为空: %s" % [path, target])
		var entry_choices: Array = nodes.get(start, {}).get("choices", [])
		_check(entry_choices.size() == 3, "%s 的开场应有 3 个选项" % path)


func _reachable_nodes(nodes: Dictionary, start: String) -> Dictionary:
	var reachable := {}
	var queue: Array[String] = [start]
	while not queue.is_empty():
		var node_id: String = queue.pop_front()
		if reachable.has(node_id) or not nodes.has(node_id):
			continue
		reachable[node_id] = true
		var node: Dictionary = nodes[node_id]
		if node.has("next"):
			queue.append(str(node["next"]))
		for choice in node.get("choices", []):
			queue.append(str(choice.get("next", "")))
	return reachable


func _test_aduo_data() -> void:
	var data := AduoDialogue.load_data()
	_check(not data.is_empty(), "阿朵对话数据为空")
	for layer_id in [AduoDialogue.LAYER_INTRO, AduoDialogue.LAYER_GUIDE, AduoDialogue.LAYER_CLOSING]:
		_check(data.has(layer_id), "阿朵缺少 %s 层" % layer_id)
		var layer := AduoDialogue.get_layer(layer_id)
		_check(not layer.is_empty(), "阿朵 %s 层为空" % layer_id)
		if layer.is_empty():
			continue
		var nodes: Dictionary = layer.get("nodes", {})
		var start := str(layer.get("start", ""))
		_check(nodes.has(start), "阿朵 %s 层的 start 不存在" % layer_id)
		var reachable := _reachable_nodes(nodes, start)
		for node_id in nodes:
			_check(reachable.has(node_id), "阿朵 %s 层有不可达节点 %s" % [layer_id, node_id])
			var node: Dictionary = nodes[node_id]
			_check(not node.has("choices"), "阿朵 %s 层不应有选项" % layer_id)
			_check(str(node.get("speaker", "")) == "阿朵", "阿朵 %s 层的说话人不是阿朵" % layer_id)
			_check(not str(node.get("text", "")).strip_edges().is_empty(), "阿朵 %s 层有空台词" % layer_id)


func _test_finale_data() -> void:
	var data := _load_json("res://training/data/finale.json")
	var beats: Array = data.get("beats", [])
	_check(beats.size() == 8, "终章应有 8 句台词，实际 %d" % beats.size())
	var previous := 6
	for index in beats.size():
		var beat: Dictionary = beats[index]
		_check(not str(beat.get("text", "")).strip_edges().is_empty(), "终章第 %d 句为空" % (index + 1))
		_check(str(beat.get("who", "")) in ["aduo", "narrator"], "终章第 %d 句的 who 未知" % (index + 1))
		var lights := int(beat.get("lights", -1))
		_check(lights >= 0 and lights <= 6, "终章第 %d 句的 lights 越界" % (index + 1))
		_check(lights <= previous, "终章第 %d 句的灯数不应回升" % (index + 1))
		previous = lights
	_check(int(beats[0].get("lights", -1)) == 6, "终章应从 6 盏灯开始")
	_check(int(beats[beats.size() - 1].get("lights", -1)) == 0, "终章结束时应全灭")
	_check(int(data.get("lights", 0)) == 6, "终章 lights 总数应为 6")
	_check(str(data.get("end", {}).get("goto", "")) == "menu", "终章结束应回到主菜单")


func _test_training_bank() -> void:
	var scenarios := TrainingBank.load_scenarios()
	_check(scenarios.size() >= 5, "训练题库少于 5 题")
	var ids := {}
	var dimensions := {}
	for scenario in scenarios:
		var id := str(scenario.get("id", ""))
		_check(not id.is_empty(), "训练题缺少 id")
		_check(not ids.has(id), "训练题 id 重复: %s" % id)
		ids[id] = true
		var dimension := str(scenario.get("dimension", ""))
		dimensions[dimension] = true
		_check(dimension in DIMENSIONS, "训练题维度未知: %s" % dimension)
		for key in ["title", "situation", "goal", "question"]:
			_check(not str(scenario.get(key, "")).strip_edges().is_empty(), "训练题 %s 缺少 %s" % [id, key])
	for dimension in DIMENSIONS:
		_check(dimensions.has(dimension), "训练题库缺少维度: %s" % dimension)
		var selected := TrainingBank.select_scenario([{"dimension": dimension, "score": 0}])
		_check(str(selected.get("dimension", "")) == dimension, "维度 %s 没有选到对应训练题" % dimension)
	var empty := TrainingBank.select_scenario([])
	_check(not empty.is_empty(), "没有薄弱维度时也应回退到一道题")
	var weak: Array[Dictionary] = [
		{"dimension": "empathy", "score": 0},
		{"dimension": "empathy", "score": 1},
		{"dimension": "emotion_regulation", "score": 2},
	]
	_check(TrainingBank.weakest_dimension(weak) == "empathy", "最低平均分维度判断错误")


func _test_layer_selection() -> void:
	var none := {"许乐乐": false, "方瑶": false}
	var only_xulele := {"许乐乐": true, "方瑶": false}
	var both := {"许乐乐": true, "方瑶": true}
	_check(AduoDialogue.select_layer(none, {"许乐乐": true, "方瑶": false}) == AduoDialogue.LAYER_INTRO, "开场层判断错误")
	_check(AduoDialogue.select_layer(only_xulele, {"许乐乐": true, "方瑶": true}) == AduoDialogue.LAYER_GUIDE, "引导层判断错误")
	_check(AduoDialogue.select_layer(both, {"许乐乐": true, "方瑶": true}) == AduoDialogue.LAYER_CLOSING, "打烊层判断错误")
	_check(AduoDialogue.select_layer({"许乐乐": false, "方瑶": true}, {"许乐乐": true, "方瑶": true}) == AduoDialogue.LAYER_INTRO, "防御性层判断错误")


func _test_offline_ai_contract() -> void:
	var saved_url := AIManager.api_url
	var saved_key := AIManager.api_key
	var saved_model := AIManager.api_model
	AIManager.api_url = ""
	AIManager.api_key = ""
	AIManager.api_model = ""
	_check(not AIManager.is_configured(), "清空配置后 is_configured 仍为 true")
	var reply: String = await AIManager.send_guided_reflection("测试", "对方也有难处", "没有留意", "想再听听", "")
	_check(reply == AIManager.UNAVAILABLE_REPLY, "未配置时结算阿朵应返回连接提示")
	var saved_offline := GameManager.offline_mode
	AIManager.api_url = "https://api.deepseek.com/chat/completions"
	AIManager.api_key = "test-key"
	AIManager.api_model = "deepseek-chat"
	GameManager.offline_mode = true
	_check(not AIManager.is_configured(), "离线模式下不应调用对话 AI")
	GameManager.offline_mode = false
	_check(AIManager.is_configured(), "在线且配置完整时应可用")
	GameManager.offline_mode = saved_offline
	AIManager.api_url = saved_url
	AIManager.api_key = saved_key
	AIManager.api_model = saved_model


func _test_asr_helpers() -> void:
	var saved_url := ASRManager.api_url
	var saved_key := ASRManager.api_key
	var saved_model := ASRManager.api_model
	var saved_language := ASRManager.language
	ASRManager.api_url = "http://127.0.0.1:9000/audio/transcriptions"
	ASRManager.api_key = ""
	ASRManager.api_model = "local-whisper"
	ASRManager.language = "zh"
	_check(ASRManager.is_configured(), "本地语音识别服务应无需 Key")
	ASRManager.api_url = "https://api.openai.com/v1/audio/transcriptions"
	_check(not ASRManager.is_configured(), "远程语音识别缺少 Key 时不应视为已配置")
	ASRManager.api_key = "test-key"
	_check(ASRManager.is_configured(), "远程语音识别有 Key 时应可用")
	_check(ASRManager._normalize_url("https://example.com") == "https://example.com/v1/audio/transcriptions", "ASR URL 补全错误")
	_check(ASRManager._normalize_url("http://localhost:9000/v1") == "http://localhost:9000/v1/audio/transcriptions", "ASR /v1 URL 补全错误")
	_check(ASRManager._normalize_url("http://localhost:9000/audio/transcriptions") == "http://localhost:9000/audio/transcriptions", "完整 ASR URL 不应再拼接")
	_check(ASRManager._normalize_url("127.0.0.1:9000") == "http://127.0.0.1:9000/v1/audio/transcriptions", "缺少协议的 ASR URL 应补 http://")
	var multipart: Dictionary = ASRManager._build_multipart(PackedByteArray([1, 2, 3, 4]), "test.wav")
	var body: PackedByteArray = multipart["body"]
	var body_text := body.get_string_from_utf8()
	_check(body_text.contains("name=\"model\""), "multipart 缺少 model 字段")
	_check(body_text.contains("name=\"language\""), "multipart 缺少 language 字段")
	_check(body_text.contains("filename=\"test.wav\""), "multipart 缺少文件名")
	_check(body_text.contains("audio/wav"), "multipart 缺少音频类型")
	_check(body.find(1) != -1 and body.find(4) != -1, "multipart 没有带上音频字节")
	var parsed: Dictionary = ASRManager._parse_transcription("{\"text\":\"你好\"}")
	_check(bool(parsed.get("success", false)) and str(parsed.get("text", "")) == "你好", "ASR 文本解析失败")
	parsed = ASRManager._parse_transcription("{\"error\":{\"message\":\"bad key\"}}")
	_check(not bool(parsed.get("success", true)) and str(parsed.get("error", "")).contains("bad key"), "ASR 错误解析失败")
	parsed = ASRManager._parse_transcription("{}")
	_check(not bool(parsed.get("success", true)), "ASR 空文本应失败")
	ASRManager.api_url = ""
	var unconfigured: Dictionary = await ASRManager.transcribe_file("res://training/data/finale.json")
	_check(not bool(unconfigured.get("success", true)), "未配置时 transcribe_file 应失败")
	_check(str(unconfigured.get("error", "")).contains("配置"), "未配置时的错误提示不明确")
	ASRManager.api_url = saved_url
	ASRManager.api_key = saved_key
	ASRManager.api_model = saved_model
	ASRManager.language = saved_language


func _test_asr_config_preservation() -> void:
	var saved_asr_url := ASRManager.api_url
	var saved_asr_key := ASRManager.api_key
	var saved_asr_model := ASRManager.api_model
	var saved_asr_language := ASRManager.language
	var saved_ai_url := AIManager.api_url
	var saved_ai_key := AIManager.api_key
	var saved_ai_model := AIManager.api_model
	var temp := "user://project_checks_ai_config.cfg"
	if FileAccess.file_exists(temp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	_check(ASRManager.save_config("http://localhost:9000/audio/transcriptions", "", "local-whisper", "zh", temp), "ASR 配置保存失败")
	_check(AIManager.save_config("https://api.deepseek.com", "sk-test", "deepseek-chat", temp), "AI 配置保存失败")
	var config := ConfigFile.new()
	_check(config.load(temp) == OK, "合并配置无法读取")
	_check(str(config.get_value("asr", "model", "")) == "local-whisper", "保存 AI 配置时丢失了 ASR 配置")
	_check(str(config.get_value("api", "model", "")) == "deepseek-chat", "保存 ASR 配置时丢失了 AI 配置")
	_check(str(config.get_value("asr", "url", "")) == "http://localhost:9000/audio/transcriptions", "ASR URL 未正确保存")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	ASRManager.api_url = saved_asr_url
	ASRManager.api_key = saved_asr_key
	ASRManager.api_model = saved_asr_model
	ASRManager.language = saved_asr_language
	AIManager.api_url = saved_ai_url
	AIManager.api_key = saved_ai_key
	AIManager.api_model = saved_ai_model


func _test_settlement_voice_ui() -> void:
	var settlement := SettlementManager.new()
	add_child(settlement)
	await get_tree().process_frame
	_check(settlement._voice_button != null, "反思表单缺少语音输入按钮")
	if settlement._voice_button:
		_check(settlement._voice_button.text.contains("语音"), "语音输入按钮文案不正确")
	settlement._on_choice_selected(SettlementManager.REFLECTION_OPTIONS[0])
	await get_tree().process_frame
	_check(settlement._reason_box.visible, "选择反思后应显示原因输入区")
	var saved_url := ASRManager.api_url
	var saved_key := ASRManager.api_key
	ASRManager.api_url = ""
	ASRManager.api_key = ""
	settlement._on_voice_input_pressed()
	_check(settlement._status.text.contains("配置"), "未配置 ASR 时应提示去配置")
	ASRManager.api_url = saved_url
	ASRManager.api_key = saved_key
	settlement._append_transcript("第一句")
	settlement._append_transcript("第二句")
	_check(settlement._reason_input.text == "第一句\n第二句", "语音转写追加文本错误")
	settlement.queue_free()
	await get_tree().process_frame


func _skip_dialogue_typing() -> void:
	DialogueManager._typing = false
	await get_tree().create_timer(0.1).timeout


func _test_dialogue_engine() -> void:
	var saved_url := AIManager.api_url
	var saved_key := AIManager.api_key
	var saved_model := AIManager.api_model
	AIManager.api_url = ""
	AIManager.api_key = ""
	AIManager.api_model = ""
	var selected: Array[String] = []
	var finished := [0]
	DialogueManager.choice_selected.connect(func(_node_id: String, text: String): selected.append(text))
	DialogueManager.dialogue_finished.connect(func(): finished[0] += 1)
	var data := _load_json("res://training/data/xulele_dialogue.json")
	DialogueManager.start_dialogue(data, "许乐乐")
	await _skip_dialogue_typing()
	_check(DialogueManager._current_id == "n1", "对话没有从 n1 开始")
	_check(DialogueManager._choices.get_child_count() == 3, "n1 应显示 3 个选项")
	DialogueManager._on_choice_pressed("n1_a", "没什么，跟同学借一支笔就行")
	await _skip_dialogue_typing()
	_check(not DialogueManager._full_text.contains("{{aduo}}"), "分支反馈占位符没有被替换")
	_check(DialogueManager._full_text.contains("阿朵："), "分支反馈缺少阿朵台词")
	_check(DialogueManager._full_text.contains("你有没有注意到"), "离线时应回退到预设反馈")
	DialogueManager._on_choice_pressed("n2")
	DialogueManager._on_choice_pressed("n2_b", "深呼吸几次，然后对自己说“我复习过了，尽力就好”")
	DialogueManager._on_choice_pressed("n3")
	DialogueManager._on_choice_pressed("n3_b", "可能是我心情变好了，做题时更专心，所以发挥得比较好")
	DialogueManager._on_choice_pressed("n4")
	DialogueManager._on_choice_pressed("end_a", "走过去安慰他，告诉他我也紧张过")
	DialogueManager._on_choice_pressed("end")
	await _skip_dialogue_typing()
	await get_tree().process_frame
	_check(finished[0] == 1, "线性对话没有触发 dialogue_finished")
	_check(selected.size() == 4, "对话应记录 4 次选择，实际 %d" % selected.size())
	_check(not DialogueManager.is_active(), "对话结束后面板应隐藏")
	_check(not GameManager.is_input_locked, "对话结束后应解锁输入")

	var original_completed := GameManager.story_completed.duplicate(true)
	GameManager.story_completed = {"许乐乐": true, "方瑶": true, "孙浩": false, "纪云月": false, "王一诺": false}
	var layer := AduoDialogue.select_layer(GameManager.story_completed, GameManager.story_unlocked)
	var adata := AduoDialogue.get_layer(layer)
	DialogueManager.start_dialogue(adata)
	await _skip_dialogue_typing()
	_check(DialogueManager._current_id == "c1", "打烊层没有从 c1 开始")
	DialogueManager._on_choice_pressed("c2")
	DialogueManager._on_choice_pressed("c3")
	await _skip_dialogue_typing()
	await get_tree().process_frame
	_check(finished[0] == 2, "打烊层没有正常结束")
	GameManager.story_completed = original_completed
	AIManager.api_url = saved_url
	AIManager.api_key = saved_key
	AIManager.api_model = saved_model


func _test_progress_roundtrip() -> void:
	var original_unlocked := GameManager.story_unlocked.duplicate(true)
	var original_completed := GameManager.story_completed.duplicate(true)
	var original_opening := GameManager.opening_seen
	var temp := "user://project_checks_save.cfg"
	if FileAccess.file_exists(temp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	GameManager.story_unlocked = {"许乐乐": true, "方瑶": true, "孙浩": false, "纪云月": false, "王一诺": false}
	GameManager.story_completed = {"许乐乐": true, "方瑶": true, "孙浩": false, "纪云月": false, "王一诺": false}
	GameManager.opening_seen = true
	GameManager.save_game(temp)
	var config := ConfigFile.new()
	_check(config.load(temp) == OK, "临时存档无法重新读取")
	_check(int(config.get_value("progress", "version", 0)) == SAVE_VERSION, "存档版本号未写入")
	_check(bool(config.get_value("completed", "许乐乐", false)), "存档未写入许乐乐完成状态")
	# Clear memory, then load the temporary file back.
	GameManager.story_unlocked = {"许乐乐": true, "方瑶": false, "孙浩": false, "纪云月": false, "王一诺": false}
	GameManager.story_completed = {"许乐乐": false, "方瑶": false, "孙浩": false, "纪云月": false, "王一诺": false}
	GameManager.opening_seen = false
	GameManager.load_game(temp)
	_check(GameManager.is_story_completed("许乐乐"), "读档后许乐乐完成状态丢失")
	_check(GameManager.is_story_completed("方瑶"), "读档后方瑶完成状态丢失")
	_check(GameManager.opening_seen, "读档后开场标记丢失")
	_check(GameManager.is_finale_available(), "两个故事完成后终章应可用")
	GameManager.story_completed["方瑶"] = false
	_check(not GameManager.is_finale_available(), "只完成一个故事时终章不应可用")
	GameManager.story_completed["方瑶"] = true
	# Build a legacy save that still uses 周小萌 and load it.
	var legacy := ConfigFile.new()
	legacy.set_value("stories", "周小萌", true)
	var legacy_path := "user://project_checks_legacy.cfg"
	_check(legacy.save(legacy_path) == OK, "旧版存档写入失败")
	GameManager.story_unlocked["纪云月"] = false
	GameManager.load_game(legacy_path)
	_check(GameManager.is_story_unlocked("纪云月"), "旧存档的周小萌没有迁移为纪云月")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy_path))
	# An old save that had 方瑶 unlocked must infer that 许乐乐 was completed.
	var old_unlock := ConfigFile.new()
	old_unlock.set_value("stories", "方瑶", true)
	var old_unlock_path := "user://project_checks_old_unlock.cfg"
	old_unlock.save(old_unlock_path)
	GameManager.load_game(old_unlock_path)
	_check(GameManager.is_story_completed("许乐乐"), "旧存档应推断许乐乐已完成")
	_check(not GameManager.is_story_completed("方瑶"), "旧存档不应推断方瑶已完成")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_unlock_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	GameManager.story_unlocked = original_unlocked
	GameManager.story_completed = original_completed
	GameManager.opening_seen = original_opening


func _test_reset_progress() -> void:
	var had_save := FileAccess.file_exists(GameManager.SAVE_PATH)
	var backup := PackedByteArray()
	if had_save:
		backup = FileAccess.get_file_as_bytes(GameManager.SAVE_PATH)
	var original_unlocked := GameManager.story_unlocked.duplicate(true)
	var original_completed := GameManager.story_completed.duplicate(true)
	var original_opening := GameManager.opening_seen
	GameManager.story_unlocked["方瑶"] = true
	GameManager.story_completed["许乐乐"] = true
	GameManager.story_completed["方瑶"] = true
	GameManager.opening_seen = true
	GameManager.reset_progress()
	_check(GameManager.is_story_unlocked("许乐乐"), "重置后许乐乐应保持解锁")
	_check(not GameManager.is_story_unlocked("方瑶"), "重置后方瑶应回到锁定")
	_check(not GameManager.is_story_completed("许乐乐"), "重置后完成状态应清空")
	_check(not GameManager.opening_seen, "重置后开场标记应清空")
	_check(not GameManager.is_finale_available(), "重置后终章不应可用")
	# Restore the player's real save exactly as it was.
	if had_save:
		var file := FileAccess.open(GameManager.SAVE_PATH, FileAccess.WRITE)
		_check(file != null, "无法恢复原存档")
		if file:
			file.store_buffer(backup)
			file.close()
		GameManager.load_game()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.SAVE_PATH))
		GameManager.story_unlocked = original_unlocked
		GameManager.story_completed = original_completed
		GameManager.opening_seen = original_opening


func _test_home_offline_gate() -> void:
	var saved_url := AIManager.api_url
	var saved_key := AIManager.api_key
	var saved_model := AIManager.api_model
	var saved_offline := GameManager.offline_mode
	GameManager.offline_mode = false
	AIManager.api_url = ""
	AIManager.api_key = ""
	AIManager.api_model = ""
	var packed: PackedScene = load("res://shared/scenes/Home.tscn")
	_check(packed != null, "首页场景无法加载")
	if packed == null:
		return
	var home = packed.instantiate()
	add_child(home)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not home._can_start(), "未连接 AI 且未选离线时不应能开始")
	_check(home._api_gate.visible, "连接失败时应显示 AI 检查面板")
	home._on_offline_pressed()
	_check(home._can_start(), "选择离线体验后应能开始")
	_check(not home._api_gate.visible, "选择离线体验后面板应关闭")
	_check(home._offline_badge.visible, "离线模式应有状态提示")
	home._on_start_pressed()
	_check(home._current_page == "mode", "离线模式下开始游戏应先进入模式选择页")
	home._on_training_mode_pressed()
	_check(GameManager.is_training_mode(), "选择训练模式后全局模式没有更新")
	_check(home._current_page == "topics", "选择训练模式后应进入主题页")
	home.queue_free()
	await get_tree().process_frame
	# The offline choice is remembered for the session, so returning Home should
	# not force the player through the AI gate again.
	_check(GameManager.offline_mode, "离线选择应保留在本次会话中")
	var home_again = packed.instantiate()
	add_child(home_again)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(home_again._can_start(), "回到首页后应仍可直接开始")
	_check(not home_again._api_gate.visible, "回到首页后不应再次弹出 AI 面板")
	home_again.queue_free()
	await get_tree().process_frame
	AIManager.api_url = saved_url
	AIManager.api_key = saved_key
	AIManager.api_model = saved_model
	GameManager.offline_mode = saved_offline


func _test_experience_modes() -> void:
	var saved_mode := GameManager.experience_mode
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	_check(GameManager.is_assessment_mode(), "测评模式没有正确启用")
	_check(not GameManager.is_training_mode(), "测评模式下不应同时处于训练模式")
	_check(GameManager.get_experience_mode_label() == "测评模式", "测评模式标签不正确")
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	_check(GameManager.is_training_mode(), "训练模式没有正确启用")
	_check(GameManager.get_experience_mode_label() == "训练模式", "训练模式标签不正确")
	GameManager.set_experience_mode(saved_mode)


func _test_finale_scene() -> void:
	var packed: PackedScene = load("res://training/scenes/Finale.tscn")
	_check(packed != null, "终章场景无法加载")
	if packed == null:
		return
	var finale = packed.instantiate()
	add_child(finale)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(finale._beats.size() == 8, "终章场景没有读到 8 句台词")
	_check(finale._beat_index == 0, "终章场景没有从第一句开始")
	_check(finale._lights_on == 6, "终章场景开局灯数不是 6")
	for index in 7:
		finale._advance()
		await get_tree().process_frame
	_check(finale._beat_index == 7, "终章场景没有推进到最后一句")
	_check(finale._lights_on == 0, "终章推进结束后灯应全灭")
	_check(not finale._ending, "最后一句之后不应自动结束")
	finale.queue_free()
	await get_tree().process_frame
	GameManager.set_input_locked(false)


func _test_store_props() -> void:
	var saved_mode := GameManager.experience_mode
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	var packed: PackedScene = load("res://shared/scenes/Main.tscn")
	_check(packed != null, "店内场景无法加载")
	if packed == null:
		return
	var store = packed.instantiate()
	add_child(store)
	await get_tree().process_frame
	await get_tree().physics_frame
	var props := get_tree().get_nodes_in_group("story_prop")
	_check(props.size() == 5, "店内应有 5 个故事道具，实际 %d" % props.size())
	for prop in props:
		var halo := prop.get_node_or_null("Halo") as Sprite2D
		_check(halo != null, "道具 %s 缺少光晕" % prop.name)
		var area := prop as InteractableArea
		_check(area != null and not area.prompt_text.is_empty(), "道具 %s 缺少提示文案" % prop.name)
		var slot := GameManager.STORY_NAMES.find(str(prop.get_meta("story_name", "")))
		_check(slot >= 0 and area.prompt_text.begins_with("按 E") and area.prompt_text.contains(GameManager.TRAINING_TITLES[slot]), "训练道具没有映射到对应故事：" + prop.name)
	_check(store._interactables.size() == 6, "店内应统一管理 5 个道具和阿朵，共 6 个交互区")
	var world_collision := store.get_node_or_null("WorldCollision")
	_check(world_collision != null, "店内缺少 WorldCollision")
	if world_collision:
		_check(world_collision.get_child_count() == 5, "店内应有 5 个环境碰撞体")
	_check(store.get_node_or_null("Aduo/FootCollision") != null, "阿朵缺少脚部碰撞体")
	var player := store.get_node_or_null("Player") as CharacterBody2D
	_check(player != null and player.collision_mask == 1, "玩家没有与 World 层碰撞")
	var first_shape := store.get_node_or_null("StoryProps/XuLeLe/Shape") as CollisionShape2D
	var interaction_circle: CircleShape2D
	if first_shape:
		interaction_circle = first_shape.shape as CircleShape2D
	_check(interaction_circle != null and is_equal_approx(interaction_circle.radius, 115.0), "交互范围没有合并碰撞修复版设置")
	store.queue_free()
	await get_tree().process_frame
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	var assessment_store = packed.instantiate()
	add_child(assessment_store)
	await get_tree().process_frame
	var assessment_prop := assessment_store.get_node_or_null("StoryProps/XuLeLe") as InteractableArea
	_check(assessment_prop != null and assessment_prop.prompt_text.contains("假期出游测评"), "测评模式没有给第一个物品接入出游故事")
	var assessment_title := assessment_store.get_node_or_null("Title") as Label
	_check(assessment_title != null and assessment_title.text.contains("测评模式"), "店内没有显示当前测评模式")
	assessment_store.queue_free()
	await get_tree().process_frame
	GameManager.set_experience_mode(saved_mode)
