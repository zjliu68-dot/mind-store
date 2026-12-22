extends Node2D

const STORY_SCENES := {
	"许乐乐": "res://scenes/StoryXuLeLe.tscn",
	"方瑶": "res://scenes/StoryFangYao.tscn",
	"孙浩": "res://scenes/Main.tscn",
	"纪云月": "res://scenes/Main.tscn",
	"王一诺": "res://scenes/Main.tscn",
}
const FINALE_SCENE := "res://scenes/Finale.tscn"
const ASSESSMENT_SCENE := "res://scenes/AssessmentFull.tscn"
const ASSESSMENT_STORIES := {
	"许乐乐": {"id": "excursion", "label": "假期出游"},
	"方瑶": {"id": "teamwork", "label": "小组合作"},
	"孙浩": {"id": "moving", "label": "搬家交友"},
	"纪云月": {"id": "festival", "label": "校园艺术节"},
	"王一诺": {"id": "birthday", "label": "生日礼物"},
}
const PLACEHOLDER_HINTS := {
	"孙浩": "孙浩 · 一瓶没有开封的水。",
	"纪云月": "纪云月 · 一支笔帽被咬过的笔。",
	"王一诺": "王一诺 · 一颗薄荷糖，糖纸已经有点皱了。",
}
const HALO_ALPHA_READY := 0.78
const HALO_ALPHA_DONE := 0.30

var _talking_to_aduo := false
var _interactables: Array[InteractableArea] = []
var _active_interactable: InteractableArea


func _ready() -> void:
	_update_mode_chrome()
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


func _physics_process(_delta: float) -> void:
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
	if GameManager.is_finale_available():
		return "按 E 和阿朵说打烊的事"
	return "按 E 和阿朵说话"


func _setup_story_prop(prop: Node) -> void:
	var story_name := str(prop.get_meta("story_name", ""))
	var unlocked := GameManager.is_story_unlocked(story_name)
	var completed := GameManager.is_story_completed(story_name)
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
	if completed:
		if icon:
			icon.modulate = Color.WHITE
		halo.visible = true
		halo.modulate = Color(1.0, 0.9, 0.68, HALO_ALPHA_DONE)
		if label:
			label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.6))
	elif unlocked:
		if icon:
			icon.modulate = Color.WHITE
		halo.visible = true
		halo.modulate = Color(1.0, 0.9, 0.68, HALO_ALPHA_READY)
		_start_breathing(halo)
		if label:
			label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
	else:
		if icon:
			icon.modulate = Color(0.42, 0.47, 0.52, 0.85)
		halo.visible = false
		if label:
			label.add_theme_color_override("font_color", Color(0.62, 0.68, 0.72))
	if area:
		if completed:
			area.prompt_text = "按 E 重看%s故事" % story_name
		elif unlocked:
			area.prompt_text = "按 E 进入%s故事" % story_name
		else:
			area.prompt_text = "%s · 暂未开放" % story_name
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
	if not GameManager.is_story_unlocked(story_name):
		var hint := str(PLACEHOLDER_HINTS.get(story_name, "这里还暗着。"))
		GameManager.show_toast(hint)
		return
	print("进入%s故事" % story_name)
	var target_scene: String = STORY_SCENES.get(story_name, "")
	if target_scene != "" and target_scene != "res://scenes/Main.tscn":
		GameManager.change_scene_with_fade(target_scene)


func _on_ado_interacted() -> void:
	if _talking_to_aduo or DialogueManager.is_active() or GameManager.is_input_locked:
		return
	if GameManager.is_assessment_mode():
		GameManager.show_toast("货架上的五个物品分别对应五个测评故事。")
		return
	var layer := AduoDialogue.select_layer(GameManager.story_completed, GameManager.story_unlocked)
	var dialogue := AduoDialogue.get_layer(layer)
	if dialogue.is_empty():
		GameManager.show_toast("阿朵好像不在。")
		push_warning("阿朵对话数据缺失: " + layer)
		return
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
	GameManager.change_scene_with_fade("res://scenes/Home.tscn")


func _show_settlement_text(ui: InnerMonologueUI, text: String) -> void:
	await ui.show_monologue(text)
	GameManager.set_input_locked(false)
