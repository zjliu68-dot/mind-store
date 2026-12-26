extends Node

func press_key(code: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = down
		get_viewport().push_input(ev,true)

func tap(pos: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = pos
		ev.pressed = down
		get_viewport().push_input(ev,true)

func _ready() -> void:
	GameManager.partner_save_path = "user://partner_partners_test.cfg"
	await get_tree().process_frame
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	var old := GameManager.Friends.new()
	old.restore({},["校园日常"],GameManager.TRAINING_TITLES,{},[])
	assert(0 in old.people and "pen" not in old.notes and 4 not in old.people)
	var saved := GameManager.Friends.new()
	saved.restore({"people":[-1,9,0],"notes":["pen","pen","bogus"]},[],GameManager.TRAINING_TITLES,{},[])
	assert(saved.people == [6,0] and saved.notes == ["pen"])
	GameManager._reset_runtime_state()
	var scene = preload("res://training/scenes/TrainingJourney.tscn")
	GameManager.training_index = 4
	var g = scene.instantiate()
	add_child(g)
	assert(g.mode == "practice" and 2 in GameManager.friends.people and 0 not in GameManager.friends.people)
	g.queue_free()
	await get_tree().process_frame
	GameManager.training_stamps.append("同伴矛盾")
	g = scene.instantiate()
	add_child(g)
	assert(g.mode == "intro")
	g.queue_free()
	await get_tree().process_frame
	GameManager.training_index = 0
	g = scene.instantiate()
	add_child(g)
	g.school._explore()
	g.school.world.foot = Vector2(610,360)
	g.school._interact("ji")
	assert(0 in GameManager.friends.people and "pen" not in GameManager.friends.notes)
	g.school._lend()
	assert("pen" in GameManager.friends.notes)
	var book = g.get_node("PartnerBook")
	await get_tree().process_frame
	press_key(KEY_P)
	assert(book.shade and not g.can_process())
	var pos: Vector2 = g.school.world.foot
	await get_tree().process_frame
	tap(Vector2(130,220))
	assert(book.selected == 0)
	tap(Vector2(218,273))
	assert(book.tab == 2 and book.filter_id == 0)
	press_key(KEY_ESCAPE)
	assert(not book.shade and g.can_process() and pos==g.school.world.foot)
	g.queue_free()
	await get_tree().process_frame
	GameManager.load_game(GameManager.partner_save_path)
	assert("pen" in GameManager.friends.notes)
	var c = preload("res://training/scenes/Campus.tscn").instantiate()
	add_child(c)
	await get_tree().process_frame
	press_key(KEY_P)
	book = c.get_node("PartnerBook")
	book._select(0)
	tap(Vector2(735,491))
	assert(c.target == 0 and not book.shade)
	c.queue_free()
	await get_tree().process_frame
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	var shop = preload("res://shared/scenes/Main.tscn").instantiate()
	add_child(shop)
	assert(not shop.has_node("PartnerBook"))
	print("Partner book passed: migration, introductions, choices, pause, stickers, travel and isolation")
	if FileAccess.file_exists(GameManager.partner_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.partner_save_path))
	get_tree().quit()
