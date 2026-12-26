class_name InteractableArea
extends Area2D

signal interacted
signal player_entered(area: InteractableArea)
signal player_exited(area: InteractableArea)

@export var prompt_text: String = "按 E 交互"
var _players_in_range: Array[Node] = []

func _ready() -> void:
	add_to_group("interactable_area")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("Player"):
		return
	if not _players_in_range.has(body):
		_players_in_range.append(body)
		player_entered.emit(self)

func _on_body_exited(body: Node) -> void:
	if _players_in_range.has(body):
		_players_in_range.erase(body)
		player_exited.emit(self)

func has_player_in_range() -> bool:
	return not _players_in_range.is_empty()
