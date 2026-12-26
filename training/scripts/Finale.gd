extends Node2D

const Cast = preload("res://training/scripts/SchoolCast.gd")

## Closing-time scene: no choices, no save writes, only the shop going dark.
## The player advances one beat at a time and the scene returns to the menu itself.

const DATA_PATH := "res://training/data/finale.json"
const STORE_ART := preload("res://assets/bg/store_interior.png")
const HOME_SCENE := "res://shared/scenes/Home.tscn"
const ART_SIZE := Vector2(960, 600)
const LIGHT_COUNT := 6
const SHELF_LIGHTS := [
	Vector2(240, 132),
	Vector2(336, 132),
	Vector2(432, 132),
	Vector2(528, 132),
	Vector2(624, 132),
]
const DOOR_LIGHT := Vector2(480, 58)
const COUNTER_LIGHT := Vector2(390, 345)
const ADUO_MOODS := ["neutral", "happy", "sad", "surprised"]

var _beats: Array = []
var _beat_index := -1
var _lights_on := LIGHT_COUNT
var _lights: Array[Sprite2D] = []
var _counter_light: Sprite2D
var _panel: Panel
var _speaker: Label
var _portrait: TextureRect
var _text: RichTextLabel
var _hint: Label
var _fade_layer: CanvasLayer
var _fade: ColorRect
var _click_player: AudioStreamPlayer
var _ending := false


func _ready() -> void:
	GameManager.set_input_locked(true)
	_build_world()
	_build_ui()
	_build_click_player()
	_load_beats()
	if _beats.is_empty():
		push_error("终章数据为空，无法播放: " + DATA_PATH)
		GameManager.change_scene_with_fade(HOME_SCENE, true)
		return
	await get_tree().process_frame
	_advance()


func _load_beats() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		return
	var raw: Variant = parsed.get("beats", [])
	if not raw is Array:
		return
	for item in raw:
		if item is Dictionary and not str(item.get("text", "")).is_empty():
			_beats.append(item)


func _input(event: InputEvent) -> void:
	if _ending:
		return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_advance()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()
	# Esc is deliberately ignored: the last few seconds are not an escape hatch.


func _advance() -> void:
	if _ending:
		return
	if _beat_index >= _beats.size() - 1:
		_start_ending()
		return
	_beat_index += 1
	_show_beat(_beats[_beat_index])


func _show_beat(beat: Dictionary) -> void:
	var who := str(beat.get("who", "narrator"))
	var is_aduo := who == "aduo"
	_speaker.text = "阿朵" if is_aduo else ""
	_speaker.visible = is_aduo
	var body := str(beat.get("text", ""))
	if not is_aduo:
		body = "—— " + body
	_text.text = body
	if is_aduo:
		var mood := str(beat.get("mood", "neutral"))
		if not ADUO_MOODS.has(mood):
			mood = "neutral"
		var portrait_path := "res://assets/portraits/aduo_%s.png" % mood
		if GameManager.is_training_mode():
			_portrait.texture = Cast.bust("阿朵",Cast.MOODS.get(mood,Cast.CALM))
		else:
			_portrait.texture = load(portrait_path) if ResourceLoader.exists(portrait_path) else null
		_portrait.visible = _portrait.texture != null
	else:
		_portrait.visible = false
	_text.position.x = 30.0 if not is_aduo else 132.0
	_text.size.x = 750.0 if not is_aduo else 650.0
	var target := clampi(int(beat.get("lights", _lights_on)), 0, LIGHT_COUNT)
	while _lights_on > target:
		_extinguish(LIGHT_COUNT - _lights_on)
		_lights_on -= 1
	_hint.text = "点击 / E 继续" if _beat_index < _beats.size() - 1 else "点击 / E 收好这一天"


func _extinguish(index: int) -> void:
	if index < 0 or index >= _lights.size():
		return
	var light := _lights[index]
	if not light.visible:
		return
	if _click_player and GameManager.audio_enabled:
		_click_player.play()
	var tween := create_tween()
	tween.tween_property(light, "modulate:a", 0.0, 0.25)


func _start_ending() -> void:
	if _ending:
		return
	_ending = true
	_hint.text = ""
	GameManager.set_input_locked(true)
	await get_tree().create_timer(0.6).timeout
	var lamp_out := create_tween()
	lamp_out.tween_property(_counter_light, "modulate:a", 0.0, 0.8)
	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 1.0, 0.8)
	await fade_in.finished
	await get_tree().create_timer(0.3).timeout
	GameManager.change_scene_with_fade(HOME_SCENE, true)


func _build_world() -> void:
	var background := ColorRect.new()
	background.color = Color("#080b10")
	background.size = ART_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var art := TextureRect.new()
	art.texture = STORE_ART
	art.position = Vector2(0, 30)
	art.size = Vector2(960, 540)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.z_index = 0
	add_child(art)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.05, 0.34)
	shade.size = ART_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = 1
	add_child(shade)

	var glow := _make_glow_texture()
	var light_layer := Node2D.new()
	light_layer.z_index = 2
	add_child(light_layer)
	for at in SHELF_LIGHTS:
		_lights.append(_make_light(glow, at, 1.25))
	_lights.append(_make_light(glow, DOOR_LIGHT, 1.9))
	for light in _lights:
		light_layer.add_child(light)

	_counter_light = _make_light(glow, COUNTER_LIGHT, 1.6)
	_counter_light.modulate = Color(1.0, 0.82, 0.58, 0.95)
	_counter_light.z_index = 3
	add_child(_counter_light)

	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)


func _make_light(texture: Texture2D, at: Vector2, scale_value: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	sprite.scale = Vector2.ONE * scale_value
	sprite.modulate = Color(1.0, 0.87, 0.62, 0.85)
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = material
	return sprite


func _make_glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.95))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	gradient.add_point(0.35, Color(1, 1, 1, 0.42))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	return texture


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)

	var title := Label.new()
	title.text = "打烊"
	title.position = Vector2(34, 26)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.62, 0.82))
	layer.add_child(title)

	_panel = Panel.new()
	_panel.position = Vector2(70, 414)
	_panel.size = Vector2(820, 166)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.08, 0.93)
	style.border_color = Color(0.55, 0.45, 0.32, 0.65)
	style.set_border_width_all(1)
	_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(_panel)

	_speaker = Label.new()
	_speaker.position = Vector2(24, 10)
	_speaker.add_theme_font_size_override("font_size", 20)
	_speaker.add_theme_color_override("font_color", Color(0.95, 0.78, 0.52))
	_speaker.visible = false
	_panel.add_child(_speaker)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(20, 48)
	_portrait.size = Vector2(96, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.visible = false
	_panel.add_child(_portrait)

	_text = RichTextLabel.new()
	_text.position = Vector2(30, 46)
	_text.size = Vector2(750, 86)
	_text.add_theme_font_size_override("normal_font_size", 18)
	_text.scroll_active = true
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_text)

	_hint = Label.new()
	_hint.position = Vector2(596, 138)
	_hint.size = Vector2(200, 20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color(0.75, 0.68, 0.58, 0.75))
	_panel.add_child(_hint)


func _build_click_player() -> void:
	_click_player = AudioStreamPlayer.new()
	_click_player.stream = _make_click_stream()
	_click_player.volume_db = -12.0
	add_child(_click_player)


func _make_click_stream() -> AudioStreamWAV:
	# A tiny synthesized switch click, so the finale needs no extra asset.
	var rate := 22050
	var frames := int(rate * 0.07)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for index in frames:
		var seconds := float(index) / float(rate)
		var envelope := exp(-seconds * 52.0)
		var wave := sin(TAU * 820.0 * seconds) * 0.65 + randf_range(-0.35, 0.35)
		data.encode_s16(index * 2, int(clampf(wave * envelope, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
