import io
p = r"godot\scripts\title.gd"
src = io.open(p, encoding="utf-8").read()

# 1) 새 게임: 연출 먼저, 난이도는 연출 후에
old = """	match index:
		0:
			_open_difficulty()"""
new = """	match index:
		0:
			diff_pending = true
			_on_start_pressed()"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 2) 문 연출 끝: diff_pending이면 난이도 패널 오픈, 아니면 게임 씬으로
old = """		if door_timer > DOOR_TO_GAME_DELAY:
			get_tree().change_scene_to_file("res://scenes/game.tscn")
		return"""
new = """		if door_timer > DOOR_TO_GAME_DELAY:
			if diff_pending:
				if diff_panel == null or not diff_panel.visible:
					_open_difficulty()
			else:
				get_tree().change_scene_to_file("res://scenes/game.tscn")
		return"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 3) 난이도 선택 시: 연출은 이미 끝났으니 바로 게임 씬으로
old = """func _on_difficulty_picked(lv: int) -> void:
	GameState.difficulty = lv
	GameState.start_new_game()
	_close_difficulty()
	_on_start_pressed()"""
new = """func _on_difficulty_picked(lv: int) -> void:
	GameState.difficulty = lv
	GameState.start_new_game()
	_close_difficulty()
	if diff_pending:
		diff_pending = false
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	else:
		_on_start_pressed()"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 4) diff_pending 상태에서 ESC로 닫으면 타이틀 리셋 (문은 이미 열림)
old = """	if diff_panel != null and diff_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_difficulty()
			get_viewport().set_input_as_handled()
		return"""
new = """	if diff_panel != null and diff_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_difficulty()
			if diff_pending:
				diff_pending = false
				get_tree().reload_current_scene()
			get_viewport().set_input_as_handled()
		return"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 5) 플래그 변수 선언
old = "var cont_list: VBoxContainer"
new = "var cont_list: VBoxContainer\nvar diff_pending := false"
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("ok")
