extends Node

const Avatar = preload("res://training/scripts/StudentAvatar.gd")
const TEMP_SAVE := "user://student_roundtrip_test.cfg"
const ROOM = preload("res://training/scenes/StudentRoom.tscn")

func _tap(pos: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = pos
		e.global_position = pos
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		get_viewport().push_input(e,true)

func _click(b: Control) -> void:
	_tap(b.get_global_rect().get_center())

func _ready() -> void:
	GameManager.partner_save_path = "user://student_partners_test.cfg"
	await get_tree().process_frame
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	# A pre-avatar save can enrol without losing collectibles.
	var cfg := ConfigFile.new()
	cfg.set_value("training_v2","stamps",["家庭经历"])
	cfg.set_value("training_v2","display",[-1,1,-1,-1,-1])
	cfg.set_value("training_v2","stars",[6])
	cfg.save(TEMP_SAVE)
	GameManager.load_game(TEMP_SAVE)
	assert(GameManager.student.is_empty())
	var room = ROOM.instantiate()
	add_child(room)
	await get_tree().process_frame
	assert(room.first_visit and room.editing)
	_tap(Vector2(818,540))
	assert(room.editing and room.nickname.has_focus())
	for character in "小雨":
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = character.unicode_at(0)
		get_viewport().push_input(key,true)
	await get_tree().process_frame
	print("Typed nickname field=", room.nickname.text," draft=", room.draft.name)
	assert(room.nickname.text == "小雨")
	_click(room.choices[1])
	assert(room.draft.look == 1 and room.draft.hair == 1)
	var boy_sheet: Image = room.preview.get_image()
	assert(boy_sheet.get_data() == room.choices[1].get_child(0).texture.atlas.get_image().get_data())
	assert(boy_sheet.get_data() != room.choices[0].get_child(0).texture.atlas.get_image().get_data())
	_click(room.tabs[1])
	_click(room.choices[4])
	_click(room.tabs[0])
	_click(room.choices[0])
	assert(room.draft.hair == 4 and room.draft.look == 0)
	_click(room.choices[1])
	assert(room.draft.hair == 4)
	_click(room.choices[0])
	_click(room.tabs[2])
	_click(room.choices[3])
	_click(room.tabs[3])
	_click(room.choices[2])
	_click(room.tabs[4])
	_click(room.choices[4])
	assert(room.draft.extra==0 and "校园日常" in room.hint.text)
	_click(room.choices[2])
	_click(room.tabs[5])
	_click(room.choices[4])
	assert(room.draft.bag==4 and room.turn==2)
	_tap(Vector2(652,202))
	_tap(Vector2(735,327))
	assert(room.turn==3 and room.moving)
	_tap(Vector2(818,540))
	assert(room.card.visible and not room.editing)
	assert(room.class_label.text=="明珠小学学生")
	_tap(Vector2(690,220))
	assert(room.classroom)
	_tap(Vector2(420,250))
	_tap(Vector2(205,320))
	_tap(Vector2(700,411))
	assert(room.class_label.text=="三年级  星星班")
	_tap(Vector2(690,220))
	_tap(Vector2(420,250))
	_tap(Vector2(215,411))
	assert(room.draft.grade==3 and room.draft.group==1)
	_tap(Vector2(287,451))
	assert(room.editing and room.draft.name=="小雨")
	assert(GameManager.student.is_empty())
	assert(GameManager.register_student(room.draft,TEMP_SAVE))
	GameManager.load_game(TEMP_SAVE)
	assert(GameManager.student==room.draft)
	assert(GameManager.training_stamps==["家庭经历"] and GameManager.campus_stars==[6])
	assert(GameManager.display_slots[1]==1)
	var sheet: Image = GameManager.student_texture().get_image()
	assert(sheet.get_data()==room.preview.get_image().get_data())
	assert(sheet.get_size()==Vector2i(192,224))
	for row in 4:
		for step in 4:
			assert(not sheet.get_region(Rect2i(step*48,row*56,48,56)).is_invisible())
	assert(sheet.get_region(Rect2i(0,0,48,56)).get_data()!=sheet.get_region(Rect2i(0,56,48,56)).get_data())
	room.queue_free()
	await get_tree().process_frame
	var existing = ROOM.instantiate()
	add_child(existing)
	await get_tree().process_frame
	assert(not existing.first_visit and not existing.editing)
	assert(existing.class_label.text=="三年级  星星班")
	_tap(Vector2(630,449))
	assert(existing.editing)
	_click(existing.choices[1])
	assert(existing.draft.hair == 1 and existing.draft.extra == 2)
	assert(existing.preview.get_image().get_data() == existing.choices[1].get_child(0).texture.atlas.get_image().get_data())
	for k in 10:
		_tap(Vector2(864,327))
		assert(existing.draft.look == 1)
		assert(existing.draft.name=="小雨")
		assert(existing.draft.outfit<4 and existing.draft.bag<5 and existing.draft.extra<4)
	assert(GameManager.student.bag==4)
	GameManager.training_stamps.assign(GameManager.TRAINING_TITLES)
	GameManager.campus_stars.assign([6,7,8])
	for key in Avatar.KEYS:
		for i in Avatar.STYLES[key].size():
			assert(existing._available(key,i))
	existing.queue_free()
	await get_tree().process_frame
	var invalid := Avatar.restore({"name":"小白","extra":99,"bag":5,"hair":-1},GameManager.TRAINING_TITLES,[],[])
	assert(invalid.grade==0 and invalid.group==0)
	assert(invalid.extra==0 and invalid.bag==1 and invalid.hair==4)
	assert(not Avatar.valid_name("[]") and not Avatar.valid_name("1234567"))
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	assert(GameManager.student_name()=="你")
	assert(GameManager.student_texture() == preload("res://assets/characters/player.png"))
	assert(not GameManager.register_student(invalid,TEMP_SAVE))
	var shop = preload("res://shared/scenes/Main.tscn").instantiate()
	add_child(shop)
	assert(not shop.has_node("TrainingShelf"))
	assert(shop.get_node("Player/Sprite2D").texture == preload("res://assets/characters/player.png"))
	shop.queue_free()
	GameManager._reset_runtime_state()
	assert(GameManager.student.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE))
	GameManager.load_game()
	print("Student test passed: creation, preview, locks, legacy save, changes and mode isolation")
	if FileAccess.file_exists(GameManager.partner_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.partner_save_path))
	get_tree().quit()
