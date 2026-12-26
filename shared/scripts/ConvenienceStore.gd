extends Node2D

const Cast = preload("res://training/scripts/SchoolCast.gd")

const JOURNEY := "res://training/scenes/TrainingJourney.tscn"
const FINALE_SCENE := "res://training/scenes/Finale.tscn"
const ASSESSMENT_SCENE := "res://assessment/scenes/AssessmentFull.tscn"
const ASSESSMENT_STORIES := {
	"许乐乐": {"id": "excursion", "label": "假期出游"},
	"方瑶": {"id": "teamwork", "label": "小组合作"},
	"孙浩": {"id": "moving", "label": "搬家交友"},
	"纪云月": {"id": "festival", "label": "校园艺术节"},
	"王一诺": {"id": "birthday", "label": "生日礼物"},
}
const HALO_ALPHA_READY := 0.78
const HALO_ALPHA_DONE := 0.30

var _talking_to_aduo := false
var _aduo_clock := 0.0
var _host: Sprite2D
var _interactables: Array[InteractableArea] = []
var _active_interactable: InteractableArea


func _ready() -> void:
	_update_mode_chrome()
	if GameManager.is_training_mode():
		$Player/Sprite2D.texture = GameManager.student_texture()
		$Player/Sprite2D.scale = Vector2(1.5,1.5)
		$Player/Sprite2D.offset = Vector2(0,-24)
		_host = $Aduo/Sprite2D
		_host.texture = Cast.SHEET
		_host.hframes = 16
		_host.vframes = Cast.CAST.size()
		_host.scale = Vector2(1.75,1.75)
		_host.offset = Vector2(0,-23)
		$Aduo/Label.add_theme_constant_override("outline_size",4)
		$Aduo/Label.add_theme_color_override("font_outline_color",Color("472f38"))
		add_child(preload("res://training/scripts/TrainingShelf.gd").new())
		var book := preload("res://training/scripts/PartnerBook.gd").new()
		book.attach(self,Vector2(803,139),_can_read,_find_partner)
		GameManager.remember_partner("shop")
		if not GameManager.student.is_empty():
			book.welcome()
	if not GameManager.pending_settlement_text.is_empty():
		var ui := InnerMonologueUI.new()
		add_child(ui)
		var settlement_text := GameManager.pending_settlement_text
		GameManager.pending_settlement_text = ""
		_show_settlement_text(ui, settlement_text)
	for prop in get_tree().get_nodes_in_group("story_prop"):
		_setup_story_prop(prop)
	for npc in get_tree().get_nodes_in_group("ado_npc"):
		var area := npc as InteractableArea
		if area:
			area.prompt_text = _aduo_prompt()
			area.interacted.connect(_on_ado_interacted)
	for node in get_tree().get_nodes_in_group("interactable_area"):
		var area := node as InteractableArea
		if area == null:
			continue
		_interactables.append(area)
		area.player_entered.connect(_on_interaction_range_changed)
		area.player_exited.connect(_on_interaction_range_changed)
	_refresh_active_interactable()


func _physics_process(delta: float) -> void:
	if _host:
		_aduo_clock += delta
		var greeting := _talking_to_aduo or _active_interactable == $Aduo
		_host.frame = Cast.frame(0,Cast.HAPPY if greeting else Cast.CALM,_aduo_clock)
		_host.offset.y = -23 + roundf(sin(_aduo_clock*2.6))
	if GameManager.is_input_locked or DialogueManager.is_active():
		_clear_active_interactable()
		return
	_refresh_active_interactable()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if GameManager.is_input_locked or DialogueManager.is_active():
		return
	_refresh_active_interactable()
	if _active_interactable == null:
		return
	get_viewport().set_input_as_handled()
	_active_interactable.interacted.emit()


func _exit_tree() -> void:
	if DialogueManager.is_active():
		DialogueManager.abort()
	GameManager.hide_interaction_prompt()


func _update_mode_chrome() -> void:
	var title := get_node_or_null("Title") as Label
	if title:
		title.text = "心灵便利店 · %s" % GameManager.get_experience_mode_label()
		if GameManager.is_training_mode():
			title.text += "     %s   ·   印章 %d / 5" % [GameManager.student_name("同学"),GameManager.training_stamps.size()]
			$Help.text = "点击货架  /  方向键移动  E 互动"


func _on_interaction_range_changed(_area: InteractableArea) -> void:
	_refresh_active_interactable()


func _refresh_active_interactable() -> void:
	var players := get_tree().get_nodes_in_group("Player")
	if players.is_empty():
		_clear_active_interactable()
		return
	var player := players[0] as Node2D
	if player == null:
		_clear_active_interactable()
		return
	var nearest: InteractableArea
	var nearest_distance_squared := INF
	for area in _interactables:
		if not is_instance_valid(area) or not area.has_player_in_range():
			continue
		var distance_squared := area.global_position.distance_squared_to(player.global_position)
		if distance_squared < nearest_distance_squared:
			nearest = area
			nearest_distance_squared = distance_squared
	if nearest == _active_interactable:
		if nearest:
			GameManager.show_interaction_prompt(nearest.prompt_text)
		return
	_active_interactable = nearest
	if _active_interactable:
		GameManager.show_interaction_prompt(_active_interactable.prompt_text)
	else:
		GameManager.hide_interaction_prompt()


func _clear_active_interactable() -> void:
	_active_interactable = null
	GameManager.hide_interaction_prompt()


func _aduo_prompt() -> String:
	if GameManager.is_assessment_mode():
		return "按 E 了解测评模式"
	if GameManager.training_stamps.size() == 5:
		return "按 E 和阿朵说打烊的事"
	return "按 E 和阿朵说话"


func _setup_story_prop(prop: Node) -> void:
	var story_name := str(prop.get_meta("story_name", ""))
	var index := GameManager.STORY_NAMES.find(story_name)
	var icon := prop.get_node_or_null("Icon") as Sprite2D
	var label := prop.get_node_or_null("Label") as Label
	var halo := _ensure_halo(prop)
	if label:
		# The shelf is beige; an outline keeps every state readable.
		label.add_theme_constant_override("outline_size", 4)
		label.add_theme_color_override("font_outline_color", Color(0.09, 0.08, 0.1, 0.85))
	var area := prop as InteractableArea
	if GameManager.is_assessment_mode():
		var assessment: Dictionary = ASSESSMENT_STORIES.get(story_name, {})
		if icon:
			icon.modulate = Color.WHITE
			halo.visible = true
		halo.modulate = Color(0.6, 0.9, 1.0, HALO_ALPHA_READY)
		if label:
			label.text = str(assessment.get("label", story_name))
			label.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0))
		if area:
			area.prompt_text = "按 E 进入%s测评" % str(assessment.get("label", story_name))
			area.interacted.connect(_on_story_interacted.bind(story_name))
		return
	if index < 0:
		return
	var title: String = GameManager.TRAINING_TITLES[index]
	var done := GameManager.training_stamps.has(title)
	halo.visible = true
	halo.modulate = Color("87eaca") if done else Color("ffcc76")
	if not done:
		_start_breathing(halo)
	if label:
		label.text = title
		label.add_theme_color_override("font_color", Color("a6ffe2") if done else Color("ffe59a"))
	if area:
		area.prompt_text = "按 E %s《%s》  ·  印章 %d/5" % ["重温" if done else "进入", title, GameManager.training_stamps.size()]
		area.interacted.connect(_on_story_interacted.bind(story_name))


func _ensure_halo(prop: Node) -> Sprite2D:
	var existing := prop.get_node_or_null("Halo") as Sprite2D
	if existing:
		return existing
	var halo := Sprite2D.new()
	halo.name = "Halo"
	halo.texture = _make_glow_texture()
	halo.scale = Vector2(1.5, 1.5)
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = material
	prop.add_child(halo)
	prop.move_child(halo, 0)
	return halo


func _start_breathing(halo: Sprite2D) -> void:
	var tween := halo.create_tween().set_loops()
	tween.tween_property(halo, "modulate:a", 1.0, 1.25).set_trans(Tween.TRANS_SINE)
	tween.tween_property(halo, "modulate:a", HALO_ALPHA_READY - 0.2, 1.25).set_trans(Tween.TRANS_SINE)


func _make_glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.9))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	gradient.add_point(0.4, Color(1, 1, 1, 0.36))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 96
	texture.height = 96
	return texture


func _on_story_interacted(story_name: String) -> void:
	if DialogueManager.is_active() or GameManager.is_input_locked:
		return
	if GameManager.is_assessment_mode():
		var visitor := get_tree().get_first_node_in_group("Player") as Node2D
		if visitor:
			GameManager.assessment_origin = visitor.global_position
		GameManager.selected_assessment_story = str(ASSESSMENT_STORIES.get(story_name, {}).get("id", ""))
		GameManager.change_scene_with_fade(ASSESSMENT_SCENE)
		return
	GameManager.training_index = GameManager.STORY_NAMES.find(story_name)
	GameManager.change_scene_with_fade(JOURNEY)


func _on_ado_interacted() -> void:
	if _talking_to_aduo or DialogueManager.is_active() or GameManager.is_input_locked:
		return
	if GameManager.is_assessment_mode():
		GameManager.show_toast("货架上的五个物品分别对应五个测评故事。")
		return
	var remaining := []
	for title in GameManager.TRAINING_TITLES:
		if not GameManager.training_stamps.has(title):
			remaining.append(title)
	var layer := AduoDialogue.LAYER_CLOSING if remaining.is_empty() else AduoDialogue.LAYER_INTRO
	var greeting := "五枚印章都齐了！陪我把店里的灯一盏盏关掉吧。"
	if not remaining.is_empty():
		greeting = "团团在店门口等你！点左下角打开校园故事地图，或靠近货架按 E。你有 %d 枚印章啦，要去看看《%s》吗？" % [GameManager.training_stamps.size(), remaining.front()]
	if not GameManager.student.is_empty():
		greeting = GameManager.student_name()+"，"+greeting
	var dialogue := {"start":"welcome", "nodes":{"welcome":{"speaker":"阿朵","mood":"happy","text":greeting,"next":"bye"}, "bye":{"speaker":"阿朵","text":"准备好了，就出发吧。"}}}
	_talking_to_aduo = true
	DialogueManager.dialogue_finished.connect(_on_aduo_dialogue_finished.bind(layer), CONNECT_ONE_SHOT)
	DialogueManager.start_dialogue(dialogue)


func _on_aduo_dialogue_finished(layer: String) -> void:
	_talking_to_aduo = false
	if layer == AduoDialogue.LAYER_CLOSING:
		# The fade takes half a second; keep E from starting the closing again.
		GameManager.set_input_locked(true)
		GameManager.change_scene_with_fade(FINALE_SCENE)


func _on_home_pressed() -> void:
	if DialogueManager.is_active():
		DialogueManager.abort()
	GameManager.set_input_locked(false)
	GameManager.change_scene_with_fade("res://shared/scenes/Home.tscn")


func _show_settlement_text(ui: InnerMonologueUI, text: String) -> void:
	await ui.show_monologue(text)
	GameManager.set_input_locked(false)


func _can_read() -> bool:
	return not GameManager.is_input_locked and not DialogueManager.is_active() and not get_node("TrainingShelf").shade

func _find_partner(id: int) -> void:
	if id == 5:
		_on_ado_interacted()
	else:
		GameManager.partner_destination = id
		get_node("TrainingShelf")._campus()
