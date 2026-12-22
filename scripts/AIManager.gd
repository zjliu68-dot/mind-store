extends Node

const MAX_CONTEXT := 10
const SAFE_REPLY := "阿朵停顿了一下：我们换个话题吧。"
const DISTRESS_REPLY := "我听见你现在很难受。先到一个安全的地方，找一位你信任的大人陪着你。"
const UNAVAILABLE_REPLY := "阿朵暂时无法连接，请检查 AI 服务设置后再试。"
const BLOCKED_WORDS := ["自残", "杀人", "色情", "暴力教唆"]
const DISTRESS_WORDS := ["不想活", "自杀", "伤害自己", "割腕", "家暴", "被打", "恐慌", "崩溃"]

signal text_generated(text: String)

var api_url := ""
var api_key := ""
var api_model := ""
var http_request: HTTPRequest
var _request_in_progress := false
var _feedback_cache: Dictionary = {}

func _ready() -> void:
	api_url = OS.get_environment("ADO_AI_API_URL")
	api_key = OS.get_environment("ADO_AI_API_KEY")
	api_model = OS.get_environment("ADO_AI_MODEL")
	_load_local_config()
	_load_user_config()
	api_url = _normalize_api_url(api_url)
	if api_url.contains("deepseek.com") and api_model == "flash":
		api_model = "deepseek-chat"
	api_key = _normalize_api_key(api_key)
	http_request = HTTPRequest.new()
	http_request.timeout = 20.0
	add_child(http_request)

func _load_local_config() -> void:
	var paths := [OS.get_executable_path().get_base_dir().path_join("ado_ai.local.json"), ProjectSettings.globalize_path("res://ado_ai.local.json")]
	for path in paths:
		if not FileAccess.file_exists(path):
			continue
		var config = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not config is Dictionary:
			continue
		if api_url.is_empty():
			api_url = str(config.get("api_url", ""))
		if api_key.is_empty():
			api_key = str(config.get("api_key", ""))
		if api_model.is_empty():
			api_model = str(config.get("api_model", ""))
		break

func _load_user_config() -> void:
	var path := "user://ado_ai.cfg"
	if not FileAccess.file_exists(path):
		return
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var saved_url := str(config.get_value("api", "url", ""))
	var saved_key := str(config.get_value("api", "key", ""))
	var saved_model := str(config.get_value("api", "model", ""))
	if not saved_url.is_empty():
		api_url = saved_url
	if not saved_key.is_empty():
		api_key = saved_key
	if not saved_model.is_empty():
		api_model = saved_model

func save_config(url: String, key: String, model: String = "", path: String = "user://ado_ai.cfg") -> bool:
	api_url = _normalize_api_url(url)
	api_key = _normalize_api_key(key)
	if not model.strip_edges().is_empty():
		api_model = model.strip_edges()
	var config := ConfigFile.new()
	# Load first so the [asr] section saved by ASRManager is preserved.
	config.load(path)
	config.set_value("api", "url", api_url)
	config.set_value("api", "key", api_key)
	config.set_value("api", "model", api_model)
	# A different model/key may rewrite feedback differently.
	_feedback_cache.clear()
	return config.save(path) == OK

func is_configured() -> bool:
	# Offline mode is an explicit player choice: never make the story wait on a
	# network call.  The AI configuration is still kept for the next session.
	if GameManager.offline_mode:
		return false
	return not api_url.is_empty() and not api_key.is_empty() and not api_model.is_empty()

## Generate one AI response through the configured Chat Completions compatible API.
## The returned dictionary is stable for callers: {success, text, error}.
func generate_text(prompt: String, system_prompt: String = "", max_tokens: int = 240) -> Dictionary:
	var user_text := prompt.strip_edges()
	if user_text.is_empty():
		return {"success": false, "text": "", "error": "prompt 不能为空"}
	if _contains_distress(user_text):
		return {"success": true, "text": DISTRESS_REPLY, "error": ""}
	if _contains_blocked(user_text):
		return {"success": true, "text": SAFE_REPLY, "error": ""}
	if not is_configured():
		return {"success": false, "text": "", "error": UNAVAILABLE_REPLY}
	if _request_in_progress:
		return {"success": false, "text": "", "error": "已有请求正在处理中"}
	_normalize_model_for_provider()
	_request_in_progress = true
	var messages: Array[Dictionary] = [{"role": "user", "content": user_text.left(4000)}]
	var payload := {"model": api_model, "messages": messages}
	if not system_prompt.strip_edges().is_empty():
		payload["messages"] = [{"role": "system", "content": system_prompt.left(4000)}] + messages
	if max_tokens > 0:
		payload["max_tokens"] = clampi(max_tokens, 1, 2048)
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + api_key])
	var result: Array = await _request_with_fallback(payload, headers)
	_request_in_progress = false
	var parsed := _parse_completion(result)
	if not parsed.get("success", false):
		return parsed
	var answer := str(parsed.get("text", "")).strip_edges()
	if _contains_blocked(answer) or _contains_distress(answer):
		answer = SAFE_REPLY
	answer = answer.left(2000)
	text_generated.emit(answer)
	return {"success": true, "text": answer, "error": ""}

func test_api() -> Dictionary:
	_normalize_model_for_provider()
	if _request_in_progress:
		return {"success": false, "message": "已有请求正在处理中，请稍后再试"}
	if not is_configured():
		return {"success": false, "message": "API 地址、密钥或模型未配置"}
	_request_in_progress = true
	var payload := {"model": api_model, "messages": [{"role": "user", "content": "请只回复：连接成功"}], "max_tokens": 16}
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + _normalize_api_key(api_key)])
	var previous_timeout := http_request.timeout
	http_request.timeout = 60.0
	var result: Array = await _request_with_fallback(payload, headers)
	http_request.timeout = previous_timeout
	_request_in_progress = false
	if result.size() < 2 or result[0] != HTTPRequest.RESULT_SUCCESS:
		return {"success": false, "message": _request_error_message(result)}
	var status := int(result[1])
	if status == 401:
		return {"success": false, "message": "API 返回 401：Key 无效或已过期，请重新生成 DeepSeek Key"}
	if status == 402:
		return {"success": false, "message": "API 返回 402：账户余额不足，请检查 DeepSeek API 账户余额"}
	if status == 403:
		return {"success": false, "message": "API 返回 403：Key 没有权限或账户额度不足"}
	if status == 404:
		return {"success": false, "message": "API 返回 404：接口地址不正确，已尝试切换标准 Chat Completions 地址"}
	if status < 200 or status >= 300:
		return {"success": false, "message": "API 返回 HTTP %s，请检查 API URL（Key 已发送）" % status}
	var body = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if not body is Dictionary:
		return {"success": false, "message": "API 返回格式不正确，请确认使用兼容 Chat Completions 的接口"}
	var choices: Variant = body.get("choices", [])
	if not choices is Array or choices.is_empty() or not choices[0] is Dictionary:
		return {"success": false, "message": "API 返回格式不正确，请确认使用兼容 Chat Completions 的接口"}
	var message: Dictionary = choices[0].get("message", {})
	if str(message.get("content", "")).strip_edges().is_empty():
		return {"success": false, "message": "API 返回空文本，请确认模型与接口配置"}
	return {"success": true, "message": "API 连接成功"}

func _request_error_message(result: Array) -> String:
	if result.is_empty():
		return "网络连接失败，请检查网络和 API 地址"
	var code := int(result[0])
	if code == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return "TLS 证书校验失败，请修复系统根证书后重试"
	if code == HTTPRequest.RESULT_CANT_RESOLVE:
		return "无法解析 API 域名，请检查网络或 DNS"
	if code == HTTPRequest.RESULT_TIMEOUT:
		return "连接 API 超时，请检查网络或代理设置"
	if code == HTTPRequest.RESULT_CANT_CONNECT or code == HTTPRequest.RESULT_CONNECTION_ERROR:
		return "无法连接 API，请检查网络、防火墙或代理设置"
	return "网络连接失败（错误码 %s），请检查网络和 API 地址" % code

func _request_test(url: String, headers: PackedStringArray, payload: Dictionary) -> Array:
	var error := http_request.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if error != OK:
		return [HTTPRequest.RESULT_CANT_CONNECT, 0]
	return await http_request.request_completed

func _request_with_fallback(payload: Dictionary, headers: PackedStringArray) -> Array:
	api_url = _normalize_api_url(api_url)
	var result: Array = await _request_test(api_url, headers, payload)
	if result.size() < 2 or int(result[1]) != 404:
		return result
	var alternate_url := _alternate_api_url(api_url)
	if alternate_url.is_empty():
		return result
	var alternate_result: Array = await _request_test(alternate_url, headers, payload)
	if alternate_result.size() >= 2 and int(alternate_result[1]) >= 200 and int(alternate_result[1]) < 300:
		api_url = alternate_url
		save_config(api_url, api_key, api_model)
		return alternate_result
	return result

func _normalize_api_key(value: String) -> String:
	var key := value.strip_edges()
	if key.to_lower().begins_with("bearer "):
		return key.substr(7).strip_edges()
	return key

func _normalize_api_url(value: String) -> String:
	var url := value.strip_edges().trim_suffix("/")
	if url.is_empty():
		return url
	if url.ends_with("/chat/completions"):
		return url
	if url.ends_with("/v1"):
		return url + "/chat/completions"
	if url.contains("deepseek.com"):
		return url + "/chat/completions"
	return url + "/v1/chat/completions"

func _normalize_model_for_provider() -> void:
	if api_url.contains("deepseek.com") and api_model.to_lower() in ["flash", "deepseek-flash"]:
		api_model = "deepseek-chat"

func _alternate_api_url(url: String) -> String:
	if url.ends_with("/v1/chat/completions"):
		return url.trim_suffix("/v1/chat/completions") + "/chat/completions"
	if url.ends_with("/chat/completions"):
		return url.trim_suffix("/chat/completions") + "/v1/chat/completions"
	return ""

func send_guided_reflection(story_name: String, story_context: String, initial_choice: String, second_choice: String, reason: String) -> String:
	if _contains_distress(reason):
		return DISTRESS_REPLY
	var prompt := "故事角色：%s\n另一方视角：%s\n玩家最初选择：%s\n看过另一方视角后的选择：%s\n玩家补充的话：%s" % [story_name, story_context.left(800), initial_choice.left(150), second_choice.left(150), reason.left(300)]
	return await _request_reply(_persona_prompt("结算阿朵"), [{"role": "user", "content": prompt}])

func send_training_reply(scenario: Dictionary, messages: Array[Dictionary]) -> String:
	var context := "当前训练场景：%s\n情境：%s\n练习目标：%s\n开场问题：%s\n请先回应玩家最近一句话，再根据场景追问一个具体问题。不要另造题目或透露评分。" % [str(scenario.get("title", "")), str(scenario.get("situation", "")), str(scenario.get("goal", "")), str(scenario.get("question", ""))]
	return await _request_reply(_persona_prompt("训练阿朵") + context, messages)

func polish_choice_feedback(story_name: String, node_id: String, scene_text: String, base_line: String, choice_text: String, score: int, dimension: String) -> String:
	var base := base_line.strip_edges()
	if base.is_empty() or not is_configured():
		return base
	var cache_key := "%s|%s|%s|%s" % [story_name, node_id, choice_text, base]
	if _feedback_cache.has(cache_key):
		return str(_feedback_cache[cache_key])
	var tier := "第0阶 未识别线索"
	if score >= 2:
		tier = "第2阶 深层识别"
	elif score == 1:
		tier = "第1阶 表面识别"
	var dimension_labels := {
		"emotion_recognition": "识别情绪",
		"emotion_regulation": "调节情绪",
		"emotion_understanding": "理解情绪",
		"emotion_expression": "表达情绪",
		"empathy": "共情",
	}
	var dimension_label: String = str(dimension_labels.get(dimension, dimension))
	var scene := scene_text.replace("{{aduo}}", "").replace("\n\n\n", "\n\n").strip_edges()
	var prompt := "故事角色：%s\n当前场景（旁白和内心独白）：%s\n玩家刚选择：%s\n这个选项的阶梯：%d 分（%s），训练维度：%s\n预设反馈话术：%s" % [
		story_name,
		scene.left(600),
		choice_text.left(150),
		score,
		tier,
		dimension_label,
		base,
	]
	var reply := await _request_reply(_persona_prompt("即时反馈阿朵"), [{"role": "user", "content": prompt}], 12.0)
	if reply == UNAVAILABLE_REPLY or reply == SAFE_REPLY or reply == DISTRESS_REPLY:
		return base
	var cleaned := _clean_feedback_line(reply)
	if cleaned.is_empty():
		return base
	for banned in ["第0阶", "第1阶", "第2阶", "第零阶", "0 分", "1 分", "2 分", "零分", "评分", "得分", "预设"]:
		if cleaned.contains(banned):
			return base
	_feedback_cache[cache_key] = cleaned
	return cleaned


func _clean_feedback_line(value: String) -> String:
	var line := value.strip_edges()
	for prefix in ["阿朵说：", "阿朵说:", "阿朵：", "阿朵:"]:
		if line.begins_with(prefix):
			line = line.substr(prefix.length()).strip_edges()
			break
	if line.begins_with("“") or line.begins_with("\""):
		line = line.substr(1).strip_edges()
	if line.ends_with("”") or line.ends_with("\""):
		line = line.substr(0, maxi(0, line.length() - 1)).strip_edges()
	line = line.replace("{{aduo}}", "").strip_edges()
	return line.left(140)


func _request_reply(system_prompt: String, messages: Array[Dictionary], timeout: float = 20.0) -> String:
	if messages.is_empty():
		return UNAVAILABLE_REPLY
	var latest := str(messages.back().get("content", ""))
	if _contains_distress(latest):
		return DISTRESS_REPLY
	if _contains_blocked(latest):
		return SAFE_REPLY
	if not is_configured():
		return UNAVAILABLE_REPLY
	if _request_in_progress:
		return UNAVAILABLE_REPLY
	_request_in_progress = true
	_normalize_model_for_provider()
	var recent := messages.slice(maxi(0, messages.size() - MAX_CONTEXT))
	var payload := {"model": api_model, "messages": [{"role": "system", "content": system_prompt}] + recent}
	var headers := PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + api_key])
	var previous_timeout := http_request.timeout
	http_request.timeout = timeout
	var result: Array = await _request_with_fallback(payload, headers)
	http_request.timeout = previous_timeout
	_request_in_progress = false
	if result.size() < 4 or result[0] != HTTPRequest.RESULT_SUCCESS or int(result[1]) < 200 or int(result[1]) >= 300:
		return UNAVAILABLE_REPLY
	var body = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if not body is Dictionary:
		return UNAVAILABLE_REPLY
	var choices: Array = body.get("choices", [])
	if choices.is_empty() or not choices[0] is Dictionary:
		return UNAVAILABLE_REPLY
	var message: Dictionary = choices[0].get("message", {})
	var answer := str(message.get("content", "")).strip_edges()
	if answer.is_empty():
		return UNAVAILABLE_REPLY
	if _contains_blocked(answer) or _contains_distress(answer):
		return SAFE_REPLY
	return answer.left(240)

func _parse_completion(result: Array) -> Dictionary:
	if result.size() < 4 or result[0] != HTTPRequest.RESULT_SUCCESS:
		return {"success": false, "text": "", "error": _request_error_message(result)}
	var status := int(result[1])
	if status < 200 or status >= 300:
		return {"success": false, "text": "", "error": "API 返回 HTTP %s" % status}
	var body = JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if not body is Dictionary:
		return {"success": false, "text": "", "error": "API 返回格式不正确"}
	var choices: Variant = body.get("choices", [])
	if not choices is Array or choices.is_empty() or not choices[0] is Dictionary:
		return {"success": false, "text": "", "error": "API 未返回可用文本"}
	var message: Dictionary = choices[0].get("message", {})
	var answer := str(message.get("content", "")).strip_edges()
	if answer.is_empty():
		return {"success": false, "text": "", "error": "API 返回空文本"}
	return {"success": true, "text": answer, "error": ""}

func _contains_blocked(value: String) -> bool:
	for word in BLOCKED_WORDS:
		if value.contains(word):
			return true
	return false

func _contains_distress(value: String) -> bool:
	for word in DISTRESS_WORDS:
		if value.contains(word):
			return true
	return false

func _persona_prompt(persona: String) -> String:
	var base := "你是心灵便利店店长阿朵，面对小学生。用自然、温和、具体的中文短句；先接住情绪，再轻轻提问，一次只问一个问题。不要评判对错、诊断、给医疗建议、逼迫透露隐私，或替家长老师下结论。玩家可以不回答。只输出阿朵说的话，不写角色名、旁白或系统说明。"
	var roles := {
		"结算阿朵": "这是选项结束后的过场回应。根据玩家的真实选择和故事中的另一方视角自主生成独特回应，不套用固定话术；不超过70字，回应感受后问一个开放问题。即使玩家跳过原因也要尊重其选择。",
		"训练阿朵": "这是独立的视角转换训练聊天。围绕给定题库场景与玩家对话，帮助玩家练习察觉情绪、理解他人视角和表达想法。每次不超过90字，先回应玩家，再问一个开放问题；不要公布答案或分数。",
		"即时反馈阿朵": "这是玩家做完故事选项后的即时反馈。系统会给一句预设话术，请以它为骨架做润色：优先保留预设话术的开头、关键词、判断方向、具体线索和句式；预设不提问就不要提问，预设提问就只保留一个问题（即使基础人设说“轻轻提问”，这一层也以预设句式为优先）；只补充或替换少量词语，把当前场景里已经出现的动作、表情、声音织进去，让语气更贴合此刻；不要整段重写，不要新增场景里没有的事实，不要提分数、评分、第几阶，不要评价玩家对错，不要写总结或大道理；不超过70字；只输出阿朵说的话。"
	}
	return base + str(roles.get(persona, ""))
