extends Node

## Speech-to-text for the reflection form.
## Uses an OpenAI-compatible POST /audio/transcriptions endpoint, so it works
## with OpenAI Whisper, faster-whisper-server, whisper.cpp server, etc.

const DEFAULT_URL := "https://api.openai.com/v1/audio/transcriptions"
const DEFAULT_MODEL := "whisper-1"
const DEFAULT_LANGUAGE := "zh"
const CONFIG_PATH := "user://ado_ai.cfg"
const MAX_AUDIO_BYTES := 20 * 1024 * 1024

const NOT_CONFIGURED := "还没有配置语音识别服务。请在首页「语音输入设置」里填写地址和 Key。"
const UNAVAILABLE := "语音识别暂时不可用。可以先打字，或把原因录下来。"
const BUSY := "正在识别上一段语音，请稍等。"
const TOO_LARGE := "录音太长了，换一段短一点的试试。"

var api_url := ""
var api_key := ""
var api_model := ""
var language := ""
var http_request: HTTPRequest
var _request_in_progress := false


func _ready() -> void:
	api_url = OS.get_environment("ADO_ASR_API_URL")
	api_key = OS.get_environment("ADO_ASR_API_KEY")
	api_model = OS.get_environment("ADO_ASR_MODEL")
	language = OS.get_environment("ADO_ASR_LANGUAGE")
	_load_local_config()
	# Defaults are applied before the user config so an explicitly saved empty
	# URL can disable voice input.
	if api_url.is_empty():
		api_url = DEFAULT_URL
	if api_model.is_empty():
		api_model = DEFAULT_MODEL
	if language.is_empty():
		language = DEFAULT_LANGUAGE
	_load_user_config()
	api_url = _normalize_url(api_url)
	api_key = _normalize_key(api_key)
	if api_model.is_empty():
		api_model = DEFAULT_MODEL
	http_request = HTTPRequest.new()
	http_request.timeout = 30.0
	add_child(http_request)


func _load_local_config() -> void:
	var paths := [
		OS.get_executable_path().get_base_dir().path_join("ado_ai.local.json"),
		ProjectSettings.globalize_path("res://ado_ai.local.json"),
	]
	for path in paths:
		if not FileAccess.file_exists(path):
			continue
		var config = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not config is Dictionary:
			continue
		if api_url.is_empty():
			api_url = str(config.get("asr_url", ""))
		if api_key.is_empty():
			api_key = str(config.get("asr_key", ""))
		if api_model.is_empty():
			api_model = str(config.get("asr_model", ""))
		if language.is_empty():
			language = str(config.get("asr_language", ""))
		break


func _load_user_config() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	if config.has_section_key("asr", "url"):
		api_url = str(config.get_value("asr", "url", ""))
	if config.has_section_key("asr", "key"):
		api_key = str(config.get_value("asr", "key", ""))
	if config.has_section_key("asr", "model"):
		api_model = str(config.get_value("asr", "model", ""))
	if config.has_section_key("asr", "language"):
		language = str(config.get_value("asr", "language", ""))


func save_config(url: String, key: String, model: String, language_code: String, path: String = CONFIG_PATH) -> bool:
	api_url = _normalize_url(url)
	api_key = _normalize_key(key)
	api_model = model.strip_edges()
	if api_model.is_empty():
		api_model = DEFAULT_MODEL
	language = language_code.strip_edges()
	var config := ConfigFile.new()
	# Load first so the [api] section saved by AIManager is preserved.
	config.load(path)
	config.set_value("asr", "url", api_url)
	config.set_value("asr", "key", api_key)
	config.set_value("asr", "model", api_model)
	config.set_value("asr", "language", language)
	return config.save(path) == OK


func is_configured() -> bool:
	if api_url.strip_edges().is_empty() or api_model.strip_edges().is_empty():
		return false
	if not api_key.strip_edges().is_empty():
		return true
	return _is_local_url(api_url)


func transcribe_file(path: String) -> Dictionary:
	if not is_configured():
		return _failure(NOT_CONFIGURED)
	if not FileAccess.file_exists(path):
		return _failure("找不到录音文件。")
	var data := FileAccess.get_file_as_bytes(path)
	if data.is_empty():
		return _failure("录音是空的，请重新录。")
	return await transcribe_audio(data, path.get_file())


## Public so tests (and future callers) can transcribe an in-memory WAV.
func transcribe_audio(data: PackedByteArray, filename: String = "speech.wav") -> Dictionary:
	if not is_configured():
		return _failure(NOT_CONFIGURED)
	if data.is_empty():
		return _failure("录音是空的，请重新录。")
	if data.size() > MAX_AUDIO_BYTES:
		return _failure(TOO_LARGE)
	if _request_in_progress:
		return _failure(BUSY)
	_request_in_progress = true
	var multipart := _build_multipart(data, filename)
	var headers := PackedStringArray([
		"Content-Type: multipart/form-data; boundary=" + str(multipart["boundary"]),
		"Accept: application/json",
	])
	if not api_key.strip_edges().is_empty():
		headers.append("Authorization: Bearer " + api_key)
	var request_error := http_request.request_raw(api_url, headers, HTTPClient.METHOD_POST, multipart["body"])
	if request_error != OK:
		_request_in_progress = false
		return _failure("无法发起语音识别请求（错误码 %s）。" % request_error)
	var result: Array = await http_request.request_completed
	_request_in_progress = false
	return _parse_result(result)


func _build_multipart(data: PackedByteArray, filename: String) -> Dictionary:
	var boundary := "AdoASR%s%s" % [str(Time.get_ticks_usec()), str(randi())]
	var body := PackedByteArray()
	body.append_array(_text_part(boundary, "model", api_model))
	if not language.strip_edges().is_empty():
		body.append_array(_text_part(boundary, "language", language.strip_edges()))
	body.append_array(_text_part(boundary, "response_format", "json"))
	var safe_name := filename.strip_edges().replace("\"", "_").replace("\r", "").replace("\n", "")
	if safe_name.is_empty():
		safe_name = "speech.wav"
	body.append_array((
		"--%s\r\nContent-Disposition: form-data; name=\"file\"; filename=\"%s\"\r\nContent-Type: audio/wav\r\n\r\n"
		% [boundary, safe_name]
	).to_utf8_buffer())
	body.append_array(data)
	body.append_array(("\r\n--%s--\r\n" % boundary).to_utf8_buffer())
	return {"boundary": boundary, "body": body}


func _text_part(boundary: String, field: String, value: String) -> PackedByteArray:
	return (
		"--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n%s\r\n"
		% [boundary, field, value]
	).to_utf8_buffer()


func _parse_result(result: Array) -> Dictionary:
	if result.size() < 2:
		return _failure(UNAVAILABLE)
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS:
		return _failure(_request_error_message(result))
	var status := int(result[1])
	if status == 401:
		return _failure("语音识别 Key 无效或已过期。")
	if status == 403:
		return _failure("语音识别 Key 没有权限，或账户额度不足。")
	if status == 404:
		return _failure("语音识别接口地址不正确，请检查 URL。")
	if status == 413:
		return _failure(TOO_LARGE)
	if status == 429:
		return _failure("语音识别请求太频繁或额度不足，请稍后再试。")
	if status < 200 or status >= 300:
		return _failure("语音识别服务返回 HTTP %s。" % status)
	if result.size() < 4:
		return _failure("语音识别服务没有返回内容。")
	return _parse_transcription((result[3] as PackedByteArray).get_string_from_utf8())


func _parse_transcription(raw: String) -> Dictionary:
	var body = JSON.parse_string(raw)
	if not body is Dictionary:
		return _failure("语音识别服务返回格式不正确。")
	if body.has("error"):
		var error_value: Variant = body["error"]
		var message := "语音识别失败。"
		if error_value is Dictionary:
			message = str(error_value.get("message", message))
		return _failure(message)
	var raw_text: Variant = body.get("text", "")
	if not raw_text is String:
		raw_text = body.get("transcription", "")
	var text := str(raw_text).strip_edges() if raw_text is String else ""
	if text.is_empty():
		var results: Variant = body.get("results", [])
		if results is Array and not results.is_empty() and results[0] is Dictionary:
			var nested: Variant = results[0].get("text", "")
			if nested is String:
				text = nested.strip_edges()
	if text.is_empty():
		return _failure("语音识别没有返回文字，请再说一次。")
	return {"success": true, "text": text, "error": ""}


func _failure(message: String) -> Dictionary:
	return {"success": false, "text": "", "error": message}


func _request_error_message(result: Array) -> String:
	if result.is_empty():
		return "语音识别请求失败。"
	var code := int(result[0])
	if code == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return "语音识别服务的 TLS 证书校验失败。"
	if code == HTTPRequest.RESULT_CANT_RESOLVE:
		return "无法解析语音识别服务域名，请检查网络或 DNS。"
	if code == HTTPRequest.RESULT_TIMEOUT:
		return "语音识别超时，请检查网络或稍后再试。"
	if code == HTTPRequest.RESULT_CANT_CONNECT or code == HTTPRequest.RESULT_CONNECTION_ERROR:
		return "无法连接语音识别服务，请检查网络或地址。"
	return "语音识别请求失败（错误码 %s）。" % code


func _normalize_url(value: String) -> String:
	var url := value.strip_edges().trim_suffix("/")
	if url.is_empty():
		return ""
	if not url.contains("://"):
		url = "http://" + url
	if url.ends_with("/audio/transcriptions"):
		return url
	if url.ends_with("/v1"):
		return url + "/audio/transcriptions"
	return url + "/v1/audio/transcriptions"


func _normalize_key(value: String) -> String:
	var key := value.strip_edges()
	if key.to_lower().begins_with("bearer "):
		return key.substr(7).strip_edges()
	return key


func _is_local_url(url: String) -> bool:
	var host := _host(url)
	if host == "localhost" or host == "127.0.0.1" or host == "::1" or host == "0.0.0.0":
		return true
	if host.ends_with(".local"):
		return true
	if host.begins_with("192.168.") or host.begins_with("10."):
		return true
	if host.begins_with("172."):
		var second := int(host.get_slice(".", 1))
		return second >= 16 and second <= 31
	return false


func _host(url: String) -> String:
	var without_scheme := url
	var scheme_index := url.find("://")
	if scheme_index >= 0:
		without_scheme = url.substr(scheme_index + 3)
	if without_scheme.begins_with("["):
		var bracket := without_scheme.find("]")
		if bracket > 0:
			without_scheme = without_scheme.substr(1, bracket - 1)
	var slash_index := without_scheme.find("/")
	if slash_index >= 0:
		without_scheme = without_scheme.substr(0, slash_index)
	var colon_index := without_scheme.find(":")
	if colon_index >= 0:
		without_scheme = without_scheme.substr(0, colon_index)
	return without_scheme.to_lower()
