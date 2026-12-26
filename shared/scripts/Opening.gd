extends Control

const CAMPUS_ART := preload("res://assets/bg/campus.png")
const STORE_SCENE := "res://shared/scenes/Main.tscn"
const ART_SIZE := Vector2(960, 600)

var _frame: Control
var _panorama: TextureRect
var _caption: Label
var _shop_button: Button
var _entering := false
var _ready_to_enter := false

func _ready() -> void:
	_build_scene()
	resized.connect(_layout_frame)
	_layout_frame()
	_play_intro()

func _build_scene() -> void:
	var background := ColorRect.new()
	background.color = Color("#1d2728")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_frame = Control.new()
	_frame.size = ART_SIZE
	_frame.clip_contents = true
	add_child(_frame)

	_panorama = TextureRect.new()
	_panorama.texture = CAMPUS_ART
	_panorama.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panorama.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panorama.position = Vector2.ZERO
	_panorama.size = Vector2(2880, 540)
	_panorama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_panorama)

	var caption_band := ColorRect.new()
	caption_band.position = Vector2(0, 540)
	caption_band.size = Vector2(960, 60)
	caption_band.color = Color("#243234")
	_frame.add_child(caption_band)

	_caption = Label.new()
	_caption.position = Vector2(28, 548)
	_caption.size = Vector2(904, 44)
	_caption.add_theme_font_size_override("font_size", 20)
	_caption.add_theme_color_override("font_color", Color("#f1f4ea"))
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_frame.add_child(_caption)

	_shop_button = Button.new()
	_shop_button.position = Vector2(400, 105)
	_shop_button.size = Vector2(550, 425)
	_shop_button.flat = true
	_shop_button.visible = false
	_shop_button.tooltip_text = "进入心灵便利店"
	_shop_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shop_button.pressed.connect(_enter_store)
	_frame.add_child(_shop_button)

func _layout_frame() -> void:
	var zoom: float = minf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	_frame.scale = Vector2.ONE * zoom
	_frame.position = (size - ART_SIZE * zoom) / 2.0

func _play_intro() -> void:
	_caption.text = "你好呀，%s！欢迎来到海城花园路明珠小学！" % GameManager.student_name("小朋友")
	var pan := create_tween()
	pan.tween_property(_panorama, "position:x", -1920.0, 4.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.0).timeout
	_caption.text = "操场东角，藏着一间和别处不一样的小店——心灵便利店。"
	await pan.finished
	_caption.text = "轻点小店，推门看看"
	_shop_button.visible = true
	_shop_button.grab_focus()
	_ready_to_enter = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _entering:
		GameManager.change_scene_with_fade("res://shared/scenes/Home.tscn")
		get_viewport().set_input_as_handled()
	elif _ready_to_enter and event.is_action_pressed("interact"):
		_enter_store()
		get_viewport().set_input_as_handled()

func _enter_store() -> void:
	if _entering:
		return
	_entering = true
	_shop_button.disabled = true
	_caption.text = "叮铃——  阿朵：进来看看吧。"
	GameManager.play_doorbell()
	GameManager.opening_seen = true
	GameManager.save_game()
	await get_tree().create_timer(1.0).timeout
	GameManager.change_scene_with_fade(STORE_SCENE)
