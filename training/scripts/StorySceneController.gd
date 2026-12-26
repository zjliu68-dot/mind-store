extends Node2D

@export var story_name := "许乐乐"
@export_file("*.json") var dialogue_file := "res://training/data/xulele_dialogue.json"
@onready var camera: Camera2D = $Camera2D
var _story_data: Dictionary = {}
var _initial_choice := ""
var _initial_choice_node := ""
var _final_choice_node := ""
var _final_choice_target := ""
var _scored_choices: Array[Dictionary] = []
var _settlement_started := false


func _ready() -> void:
	GameManager.set_input_locked(true)
	var player := get_node_or_null("Player")
	if player:
		player.visible = false
	await get_tree().create_timer(0.25).timeout
	_story_data = DialogueManager.load_dialogue_from_json(dialogue_file)
	if _story_data.is_empty():
		push_error("无法开始故事: " + dialogue_file)
		GameManager.change_scene_with_fade("res://shared/scenes/Main.tscn", true)
		return
	# The node where the first scored choice lives defaults to the entry node.
	_initial_choice_node = str(_story_data.get("initial_choice_node", _story_data.get("start", "")))
	# Optional: the node whose choice selects the other-side perspective.
	_final_choice_node = str(_story_data.get("final_choice_node", ""))
	var opening := str(_story_data.get("opening", ""))
	if not opening.is_empty():
		var intro := InnerMonologueUI.new()
		add_child(intro)
		await intro.show_monologue(opening)
		intro.queue_free()
	DialogueManager.choice_selected.connect(_on_choice_selected)
	DialogueManager.dialogue_finished.connect(_on_dialogue_finished, CONNECT_ONE_SHOT)
	DialogueManager.start_dialogue(_story_data, story_name)


func _exit_tree() -> void:
	if DialogueManager.is_active():
		DialogueManager.abort()


func move_camera_to(target_position: Vector2, duration: float) -> void:
	if not camera:
		return
	var tween := create_tween()
	tween.tween_property(camera, "position", target_position, duration).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _on_dialogue_finished() -> void:
	if _settlement_started:
		return
	_settlement_started = true
	DialogueManager.choice_selected.disconnect(_on_choice_selected)
	var settlement := SettlementManager.new()
	add_child(settlement)
	settlement.start_settlement(story_name, _story_data, _initial_choice, _final_choice_target, _scored_choices)


func _on_choice_selected(node_id: String, choice_text: String) -> void:
	var node: Dictionary = _story_data.get("nodes", {}).get(node_id, {})
	for choice in node.get("choices", []):
		if str(choice.get("text", "")) == choice_text and choice.has("dimension"):
			_scored_choices.append({"dimension": choice["dimension"], "score": choice.get("score", 0), "text": choice_text})
			break
	if not _initial_choice_node.is_empty() and node_id == _initial_choice_node:
		_initial_choice = choice_text
	if not _final_choice_node.is_empty() and node_id == _final_choice_node:
		_final_choice_target = _find_choice_target(node_id, choice_text)


func _find_choice_target(node_id: String, choice_text: String) -> String:
	var node: Dictionary = _story_data.get("nodes", {}).get(node_id, {})
	for choice in node.get("choices", []):
		if str(choice.get("text", "")) == choice_text:
			return str(choice.get("next", ""))
	return ""
