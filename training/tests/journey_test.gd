extends Node

func _ready() -> void:
	GameManager.partner_save_path = "user://journey_partners_test.cfg"
	await get_tree().process_frame
	GameManager.experience_mode = GameManager.MODE_TRAINING
	var save_path := "user://journey_roundtrip_test.cfg"
	var original := GameManager.training_stamps.duplicate()
	GameManager.training_stamps.clear()
	var seen := 0
	var exercises := 0
	for i in 5:
		GameManager.training_index = i
		var game = preload("res://training/scenes/TrainingJourney.tscn").instantiate()
		add_child(game)
		assert(game.story.title == GameManager.TRAINING_TITLES[i])
		while game.mode != "complete":
			await get_tree().process_frame
			if game.mode == "school":
				await _school_path(game)
				if game.answers.size() == 2:
					exercises += 1
				continue
			if game.mode == "practice":
				exercises += 1
				_practice(game.activity)
				assert(game.mode != "practice")
				continue
			if game.mode != "draft":
				_check_layout(game)
			match game.mode:
				"intro": game._next_page()
				"question", "draft":
					if i == 0 and game.index < 2:
						assert(game.school.world.is_visible_in_tree() and not game.stage.visible)
					seen += 1
					assert(game.current.id == seen)
					var order := [0,2,1] if seen == 18 else [0,1,2]
					for j in order:
						if game.mode == "draft":
							var p = game.activity
							assert(p.proceed.disabled)
							_click(p.buttons[j])
							assert(p.selection == j)
							_click(p.proceed)
							assert(game.mode in ["feedback","quiet"])
						else:
							game.actions[j].pressed.emit()
						if game.mode == "quiet":
							game.actions.front().pressed.emit()
						if i == 0 and game.index == 3:
							assert(game.school.world.reaction == j)
							game.school.menu.front().pressed.emit()
							assert(game.mode == "feedback")
						_check_layout(game)
						game.actions.front().pressed.emit()
						assert(game.actions.front().text == "回到现场")
						_check_layout(game)
						game.actions.front().pressed.emit()
						assert(game.answers.size() == game.index)
						assert(game.current.feedback[j].length() > 0)
						if j != order.back():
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
	assert(seen == 24 and exercises == 10)
	await _alternate_day()
	await _skip_checks()
	var store = preload("res://shared/scenes/Main.tscn").instantiate()
	add_child(store)
	assert(store._aduo_prompt().contains("打烊"))
	store.queue_free()
	GameManager.load_game()
	GameManager.training_stamps.assign(original)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Journey passed: 24 questions, 72 responses, 10 exercises")
	if FileAccess.file_exists(GameManager.partner_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.partner_save_path))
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
			assert(s.goal_ids == ["aduo"] and not s.paid)
			assert(map.possible == "aduo" and not map.controls.pens.visible)
			# Click the register itself. The direct aisle avoids Ji's interaction range.
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = Vector2(250,329)
			click.pressed = true
			get_viewport().push_input(click,true)
			click.pressed = false
			get_viewport().push_input(click,true)
			assert(map.destination == "aduo")
			for step in 100:
				if not map.active:
					break
				map._process(0.04)
				assert(map._valid(map.foot) and map.foot.x<=490)
			assert(not s.paid and s.menu[0].text.contains("付钱"))
			_click(s.menu[0])
			assert(s.paid and s.goal_ids == ["ji"])
			assert(map.possible == "ji" and not map.checkout)
			await _visit(map,"ji")
			var position_before: Vector2 = map.foot
			s.menu[0].pressed.emit()
			assert(map.is_visible_in_tree() and not game.stage.visible and not map.active)
			assert(map.foot == position_before and map.room == 0)
			# The clock, bag and Ji herself also respond to a direct click.
			for i in 3:
				_click(game.activity.shop_marks.get_child(i))
			assert(game.activity.chosen.size() == 3)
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
			assert(s.state == "trace")
			for k in 4:
				_click(s.menu[k])
			assert(s.trace_step == 4)
			_click(s.menu.back())
		3:
			assert(map.room == 2 and s.spare)
			s.menu.front().pressed.emit()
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
	var game = preload("res://training/scenes/TrainingJourney.tscn").instantiate()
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
	game.activity._finish(false)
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
	assert(school.state == "trace")
	_click(school.menu.back())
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

func _click(control: Control) -> void:
	assert(control.is_visible_in_tree())
	var p := control.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = p
		event.global_position = p
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event,true)

func _practice(p) -> void:
	match p.id:
		1,10,15,18:
			for b in p.buttons:
				_click(b)
		5:
			_click(p.buttons[0])
			_click(p.buttons[1])
			assert(p.chosen.size() == 2)
		9:
			_click(p.buttons[2])
			assert(p.proceed.disabled)
			_click(p.buttons[1])
		13,14:
			for b in p.buttons:
				var k: int = b.get_meta("card" if p.id == 13 else "part")
				_click(b)
				if p.chosen.is_empty():
					_click(p.pieces[(k+1)%3])
					assert(p.chosen.is_empty())
				_click(p.pieces[k])
		20:
			for b in p.buttons:
				_click(b)
	assert(not p.proceed.disabled)
	_click(p.proceed)

func _skip_checks() -> void:
	for chapter in range(1,5):
		GameManager.training_index = chapter
		var g = preload("res://training/scenes/TrainingJourney.tscn").instantiate()
		add_child(g)
		for step in 80:
			await get_tree().process_frame
			if g.mode == "complete":
				break
			match g.mode:
				"intro": g._next_page()
				"practice": _click(g.activity.skip_button)
				"draft":
					var p = g.activity
					if p.id == 14:
						assert(not p.item.options[2].contains("一直觉得你是故意的"))
					_click(p.buttons[1])
					_click(p.buttons[0])
					_click(p.proceed)
				"question":
					if g.current.id == 9:
						assert(g.prompt.contains("对不起"))
					g.actions[2].pressed.emit()
				"feedback": g.actions.back().pressed.emit()
				_: assert(false)
		assert(g.mode == "complete" and g.answers.size() == 5)
		assert(not g.stage.repaired)
		g.queue_free()
		await get_tree().process_frame
	print("Skipped activities and draft revisions passed")
