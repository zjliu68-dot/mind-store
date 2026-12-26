extends Node

var _last_toast := ""


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var saved_mode := GameManager.experience_mode
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	GameManager.set_input_locked(false)
	GameManager.toast_requested.connect(_on_toast_requested)

	var store = load("res://shared/scenes/Main.tscn").instantiate()
	add_child(store)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var player := store.get_node("Player") as CharacterBody2D
	assert(player != null)
	player.global_position = Vector2(385, 445)
	Input.action_press("move_up")
	for _frame in range(45):
		await get_tree().physics_frame
	Input.action_release("move_up")
	assert(player.global_position.y >= 407.0)

	player.global_position = Vector2(288, 225)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(store._interactables.size() == 6)
	assert(store._active_interactable != null)

	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	store._unhandled_input(event)
	assert(_last_toast.contains("DCSE-J"))

	player.global_position = Vector2(390, 410)
	for _frame in range(3):
		await get_tree().physics_frame
	var aduo := store.get_node("Aduo") as InteractableArea
	assert(store._active_interactable == aduo)
	store._unhandled_input(event)
	assert(_last_toast.contains("测评入口"))

	assert(store.get_node("WorldCollision").get_child_count() == 5)
	assert(store.get_node("Aduo/FootCollision") != null)
	assert(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items")
	assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "keep")

	store.queue_free()
	await get_tree().process_frame
	GameManager.set_experience_mode(saved_mode)
	print("Store collision and interaction regression test passed")
	get_tree().quit()


func _on_toast_requested(text: String) -> void:
	_last_toast = text
