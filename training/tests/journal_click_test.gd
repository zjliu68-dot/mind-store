extends Node

func _click(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event, true)

func _ready() -> void:
	GameManager.partner_save_path = "user://journal_click_partners_test.cfg"
	await get_tree().process_frame
	GameManager.experience_mode = GameManager.MODE_TRAINING
	GameManager.training_index = 1
	var game = preload("res://training/scenes/TrainingJourney.tscn").instantiate()
	add_child(game)
	game.answers.append({"text":"有点得意，觉得这回总算是我赢了。"})
	game._reflect()
	var form := game.get_child(-1) as SettlementManager
	var notes := form.get_child(-1) as InnerMonologueUI
	await get_tree().create_timer(1.0).timeout
	assert(notes._label.text.begins_with("我的手记"))
	_click(Vector2(800,527))
	await get_tree().create_timer(1.25).timeout
	if not notes._label.text.begins_with("阿朵"):
		push_error("Click on the journal continue control did not advance")
		get_tree().quit(1)
		return
	_click(Vector2(272,403))
	await get_tree().create_timer(0.45).timeout
	assert(form._panel.visible)
	assert(not notes._panel.visible)
	print("Journal and follow-up mouse clicks passed")
	if FileAccess.file_exists(GameManager.partner_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.partner_save_path))
	get_tree().quit()
