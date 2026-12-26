extends Node

func _tap(pos: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		get_viewport().push_input(event,true)

func _click(b: Button) -> void:
	_tap(b.get_global_rect().get_center())

func _ready() -> void:
	GameManager.partner_save_path = "user://campus_partners_test.cfg"
	await get_tree().process_frame
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	var test_path := "user://campus_training_test.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("training_v2","stamps",["校园日常"])
	legacy.save(test_path)
	GameManager.load_game(test_path)
	assert(GameManager.training_stamps == ["校园日常"])
	assert(GameManager.display_slots.count(-1) == 5)
	GameManager._reset_runtime_state()
	var campus = preload("res://training/scenes/Campus.tscn").instantiate()
	campus.save_path = test_path
	add_child(campus)
	await get_tree().process_frame
	_tap(Vector2(86,38))
	assert(campus.modal != null)
	assert(campus.modal.get_child(0).next == 0)
	_click(campus.primary)
	assert(campus.target == 0 and not campus.path.is_empty())
	GameManager.training_stamps.assign(["校园日常","家庭经历","同伴矛盾","关心他人"])
	campus._directory()
	assert(campus.modal.get_child(0).next == 4)
	var guide_key := InputEventKey.new()
	guide_key.keycode = KEY_E
	guide_key.physical_keycode = KEY_E
	guide_key.pressed = true
	get_viewport().push_input(guide_key,true)
	assert(campus.target == 4)
	GameManager.training_stamps.assign(GameManager.TRAINING_TITLES)
	campus._directory()
	assert(campus.modal.get_child(0).next == -1)
	GameManager.training_stamps.clear()
	campus._directory()
	_click(campus.modal.get_child(0).stops[0])
	assert(campus.target == 0 and campus.modal == null)
	for id in [0,1,2,3,4,6,7,8]:
		if id != 0:
			campus._walk(id)
		for frame in 400:
			if campus.modal:
				break
			campus._process(0.04)
			assert(campus._clear(campus.foot))
		assert(campus.modal != null and campus.foot.distance_to(campus.SPOTS[id]) < 24, "Unreachable point %d at %s" % [id,campus.foot])
		if id == 6:
			campus.meter.position.x = 425
			_click(campus.primary)
			campus._process(0.7)
		elif id == 7:
			_click(campus.pieces[0])
			_click(campus.pieces[2])
		elif id == 8:
			campus._process(0)
			for fish in campus.pieces.duplicate():
				_click(fish)
				if campus.challenge < 0:
					break
		if id >= 6:
			assert(id in GameManager.campus_stars)
		campus._close()
		await get_tree().process_frame
	assert(GameManager.campus_stars.size() == 3)
	campus.queue_free()
	await get_tree().process_frame
	GameManager.training_stamps.assign(GameManager.TRAINING_TITLES)
	GameManager.campus_echoes[0] = "一起复习吧"
	var store = preload("res://shared/scenes/Main.tscn").instantiate()
	add_child(store)
	await get_tree().process_frame
	var shelf = store.get_node("TrainingShelf")
	shelf.save_path = test_path
	_tap(Vector2(846,531))
	assert(shelf.shade and GameManager.is_input_locked)
	for slot in shelf.slots:
		_click(slot)
	assert(GameManager.display_slots == [0,1,2,3,4])
	_click(shelf.items[2])
	_click(shelf.slots[4])
	GameManager.load_game(test_path)
	assert(GameManager.display_slots == [0,1,4,3,2])
	assert(GameManager.campus_stars == [6,7,8])
	assert(GameManager.campus_echoes[0] == "一起复习吧")
	_click(shelf.slots[1])
	assert(GameManager.display_slots[1] == -1)
	_click(shelf.slots[1])
	assert(GameManager.display_slots[1] == 1)
	_tap(Vector2(830,97))
	assert(not shelf.shade and not GameManager.is_input_locked)
	store.queue_free()
	await get_tree().process_frame
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	var assessment = preload("res://shared/scenes/Main.tscn").instantiate()
	add_child(assessment)
	assert(not assessment.has_node("TrainingShelf"))
	assessment.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	GameManager.load_game()
	print("Campus passed: mouse input, paths, mini-games, shelf, save and assessment isolation")
	if FileAccess.file_exists(GameManager.partner_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.partner_save_path))
	get_tree().quit()
