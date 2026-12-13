import io
p = r"C:\Work\ZERONA19\godot\scripts\title.gd"
src = io.open(p, encoding="utf-8").read()

# 1) vars
old = "var diff_panel: Panel\nvar diff_backdrop: ColorRect"
new = "var diff_panel: Panel\nvar diff_backdrop: ColorRect\nvar cont_panel: Panel\nvar cont_backdrop: ColorRect\nvar cont_list: VBoxContainer"
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 2) activate menu 1
old = '	1:\n			_show_status("저장된 게임이 없습니다")'
new = '	1:\n			_open_continue()'
assert src.count(old) == 1, "activate pattern"
src = src.replace(old, new, 1)

# 3) continue panel functions before _activate
funcs = '''func _open_continue() -> void:
	if cont_panel == null:
		cont_backdrop = ColorRect.new()
		cont_backdrop.color = Color(0.012, 0.02, 0.016, 0.96)
		cont_backdrop.position = Vector2.ZERO
		cont_backdrop.size = Vector2(1600, 900)
		cont_backdrop.z_index = 46
		cont_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(cont_backdrop)

		cont_panel = Panel.new()
		cont_panel.position = Vector2.ZERO
		cont_panel.size = Vector2(1600, 900)
		cont_panel.z_index = 47
		cont_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cont_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

		var head := Label.new()
		head.text = "이어하기"
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.position = Vector2(0, 60)
		head.size = Vector2(1600, 44)
		head.add_theme_font_override("font", menu_font)
		head.add_theme_font_size_override("font_size", 34)
		head.add_theme_color_override("font_color", COL_SET_CREAM)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cont_panel.add_child(head)
		var sub := Label.new()
		sub.text = "슬롯 1은 매일 시작 시 자동으로 덮어씌워지는 자동 저장입니다   ·   ESC: 돌아가기"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.position = Vector2(0, 112)
		sub.size = Vector2(1600, 24)
		sub.add_theme_font_override("font", settings_small_font)
		sub.add_theme_font_size_override("font_size", 15)
		sub.add_theme_color_override("font_color", COL_SET_NOTE)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cont_panel.add_child(sub)

		cont_list = VBoxContainer.new()
		cont_list.position = Vector2(430, 170)
		cont_list.size = Vector2(740, 640)
		cont_list.add_theme_constant_override("separation", 10)
		cont_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cont_panel.add_child(cont_list)
		add_child(cont_panel)
	_refresh_continue()
	cont_backdrop.visible = true
	cont_panel.visible = true

func _refresh_continue() -> void:
	for child in cont_list.get_children():
		child.queue_free()
	for n in range(1, GameState.SAVE_SLOTS + 1):
		var data: Dictionary = GameState.slot_info(n)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(740, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var head := "  슬롯 %d" % n
		if n == 1:
			head += " [자동 저장]"
		if data.is_empty():
			b.text = head + "   — 비어 있음 —"
			b.disabled = true
			b.add_theme_color_override("font_color", COL_SET_NOTE)
			b.add_theme_color_override("font_disabled_color", COL_SET_NOTE)
		else:
			var dname: String = GameState.DIFFICULTIES[int(data.get("difficulty", 1))].dname
			var when: String = str(data.get("saved_at", "")).substr(5, 11)
			b.text = "%s      %d일차 · %s · %s" % [head, int(data.get("day", 0)), dname, when]
			b.add_theme_color_override("font_color", COL_SET_CREAM if n > 1 else Color(0.95, 0.85, 0.55))
			b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
			b.pressed.connect(_on_continue_slot.bind(n))
		b.add_theme_font_override("font", settings_small_font)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_stylebox_override("normal", _settings_button_style(Color(0.055, 0.082, 0.068, 0.92), COL_SET_BOX_EDGE))
		b.add_theme_stylebox_override("hover", _settings_button_style(Color(0.13, 0.19, 0.15, 0.95), COL_SET_CREAM))
		b.add_theme_stylebox_override("pressed", _settings_button_style(Color(0.09, 0.14, 0.11, 0.95), COL_SET_CREAM))
		b.add_theme_stylebox_override("disabled", _settings_button_style(Color(0.04, 0.06, 0.05, 0.9), COL_SET_BOX_EDGE))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		cont_list.add_child(b)

func _on_continue_slot(n: int) -> void:
	if GameState.load_slot(n):
		_close_continue()
		_on_start_pressed()

func _close_continue() -> void:
	if cont_panel != null:
		cont_panel.visible = false
		cont_backdrop.visible = false

func _activate(index: int) -> void:'''
old = "func _activate(index: int) -> void:"
assert src.count(old) == 1
src = src.replace(old, funcs, 1)

# 4) ESC handling
old = '''func _unhandled_input(event: InputEvent) -> void:
	if diff_panel != null and diff_panel.visible:'''
new = '''func _unhandled_input(event: InputEvent) -> void:
	if cont_panel != null and cont_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_continue()
			get_viewport().set_input_as_handled()
		return
	if diff_panel != null and diff_panel.visible:'''
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("ok")
