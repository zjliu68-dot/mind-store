extends Node

func _ready() -> void:
	await get_tree().process_frame
	GameManager.experience_mode = GameManager.MODE_TRAINING
	var save_path := "user://journey_roundtrip_test.cfg"
	var original := GameManager.training_stamps.duplicate()
	GameManager.training_stamps.clear()
	var seen := 0
	var exercises := 0
	for i in 5:
		GameManager.training_index = i
		var game = preload("res://scenes/TrainingJourney.tscn").instantiate()
		add_child(game)
		assert(game.story.title == GameManager.TRAINING_TITLES[i])
		while game.mode != "complete":
			await get_tree().process_frame
			if game.mode == "school":
				await _school_path(game)
				if game.answers.size() == 2:
					exercises += 1
				continue
			_check_layout(game)
			match game.mode:
				"intro": game._next_page()
				"task":
					if game.stage.step == 3:
						exercises += 1
						game._question()
					else:
						game._try_task(game.stage.step)
				"question":
					seen += 1
					assert(game.current.id == seen)
					for j in 3:
						game.actions[j].pressed.emit()
						if i == 0 and game.index == 3:
							assert(game.school.world.reaction == j)
							game.school.menu.front().pressed.emit()
							assert(game.mode == "feedback")
						_check_layout(game)
						assert(game.answers.size() == game.index)
						assert(game.current.feedback[j].length() > 0)
						if j < 2:
							game._question()
					game._commit()
				_: assert(false)
		_check_layout(game)
		assert(game.answers.size() == game.story.items.size())
		if i == 0:
			assert("孙浩" in game.school.diary() and "备用笔" in game.school.diary())
		GameManager.training_stamps.append(game.story.title)
		GameManager.save_game(save_path)
		GameManager.load_game(save_path)
		assert(GameManager.training_stamps.size() == i+1)
		game.queue_free()
		await get_tree().process_frame
	assert(seen == 24 and exercises == 5)
	await _alternate_day()
	var store = preload("res://scenes/Main.tscn").instantiate()
	add_child(store)
	assert(store._aduo_prompt().contains("打烊"))
	store.queue_free()
	GameManager.load_game()
	GameManager.training_stamps.assign(original)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Journey passed: 24 questions, 72 responses, 5 exercises")
	get_tree().quit()

func _check_layout(game) -> void:
	var panel: Panel = game.panel
	assert(game.text_area.position.y >= 224)
	assert(game.text_area.position.y + panel.size.y <= 580)
	for b in game.actions:
		assert(panel.size.y >= b.position.y+b.size.y)
		assert(panel.size.x >= b.position.x+b.size.x)
		for label in b.get_children():
			if label is Label:
				assert(label.position.y + label.size.y <= b.size.y + 1)
	for l in panel.get_children():
		if l is Label:
			for b in game.actions:
				assert(not l.get_rect().intersects(b.get_rect()),"Overlap at " + str(game.current.id)+" "+game.mode)
	if game.mode == "question":
		assert(game.actions.size() == 3)

func _school_path(game) -> void:
	var s = game.school
	var map = s.world
	match game.answers.size():
		0:
			s.menu[0].pressed.emit()
			await _visit(map,"pens")
			s.menu[0].pressed.emit()
			await _visit(map,"ji")
			s.menu[0].pressed.emit()
			await _visit(map,"aduo")
			s.menu[0].pressed.emit()
		1:
			await _visit(map,"ji")
			s.menu[0].pressed.emit()
			s.menu[0].pressed.emit()
			assert(map.lent)
			s.menu[0].pressed.emit()
			await _visit(map,"aduo")
			s.menu[0].pressed.emit()
		2:
			s.menu[0].pressed.emit()
			await _visit(map,"door")
			assert(map.room == 1)
			s._bag()
			s.menu[0].pressed.emit()
			s.menu[0].pressed.emit()
			assert(s.state == "breath")
			s._inhale()
			s._process(0.4)
			s._release()
			s._process(1.0)
			assert(s.state == "dialog")
			s.menu[0].pressed.emit()
			await _visit(map,"friend")
			s.menu[0].pressed.emit()
			await _visit(map,"desk")
			s.menu[0].pressed.emit()
		3:
			assert(map.room == 2)
			await _visit(map,"bench")
			s.menu[0].pressed.emit()
func _visit(map, id: String) -> void:
	assert(map.active)
	map.controls[id].pressed.emit()
	for i in 150:
		if not map.active or map.destination.is_empty():
			break
		map._process(0.04)
		assert(map._valid(map.foot))
	assert(map.destination.is_empty())
	if id == "door":
		assert(map.room == 1)
	else:
		assert(map.foot.distance_to(map.targets[id].point)<50)
	await get_tree().process_frame

func _alternate_day() -> void:
	GameManager.training_index = 0
	var game = preload("res://scenes/TrainingJourney.tscn").instantiate()
	add_child(game)
	var school = game.school
	var map = school.world
	await get_tree().process_frame
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.keycode = KEY_E
	e.pressed = true
	get_viewport().push_input(e,true)
	assert(school.state == "explore")
	var origin: Vector2 = map.foot
	Input.action_press("move_left")
	map._process(0.03)
	Input.action_release("move_left")
	assert(map.foot.x < origin.x)
	await _visit(map,"ji")
	school.menu[0].pressed.emit()
	await _visit(map,"pens")
	school.menu[1].pressed.emit()
	await _visit(map,"aduo")
	school.menu[0].pressed.emit()
	game._respond(0)
	game._commit()
	await _visit(map,"aduo")
	school.menu[0].pressed.emit()
	game._respond(0)
	game._commit()
	school.menu[0].pressed.emit()
	await _visit(map,"door")
	await _visit(map,"desk")
	school.menu[0].pressed.emit()
	school.menu[1].pressed.emit()
	await _visit(map,"desk")
	school.menu[0].pressed.emit()
	game._respond(1)
	game._commit()
	await _visit(map,"track")
	school.menu[0].pressed.emit()
	game._respond(1)
	school.menu[0].pressed.emit()
	game._commit()
	assert(game.mode == "complete")
	assert(school.diary() == "我在小店买了一支杏黄铅笔。最后我走向了操场。")
	game.queue_free()
	await get_tree().process_frame
	print("Alternative day and keyboard checks passed")
