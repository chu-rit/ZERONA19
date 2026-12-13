import io

# 1) GameState: 이전 음량 기억용 변수
p = r"godot\scripts\game_state.gd"
src = io.open(p, encoding="utf-8").read()
old = "var difficulty := 1"
new = "var difficulty := 1\nvar bgm_saved_volume := 0.5\nvar sfx_saved_volume := 0.5"
assert src.count(old) == 1
src = src.replace(old, new, 1)
io.open(p, "w", encoding="utf-8", newline="\n").write(src)

# 2) title.gd
p = r"godot\scripts\title.gd"
src = io.open(p, encoding="utf-8").read()

old = "var bgm_pct: Label\nvar sfx_pct: Label"
new = "var bgm_pct: Label\nvar sfx_pct: Label\nvar bgm_mute_btn: Button\nvar sfx_mute_btn: Button"
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 퍼센트 폭 줄이고 뮤트 버튼 추가
old = """	var pct := _settings_label("0%", 18, COL_SET_PCT, Rect2(543, y - 2.0, 90, 30), menu_font)
	parent.add_child(pct)
	if is_bgm:
		bgm_segs = segs
		bgm_pct = pct
	else:
		sfx_segs = segs
		sfx_pct = pct"""
new = """	var pct := _settings_label("0%", 18, COL_SET_PCT, Rect2(541, y - 2.0, 52, 30), menu_font)
	parent.add_child(pct)
	var mute := Button.new()
	mute.position = Vector2(600, y - 1.0)
	mute.size = Vector2(88, 32)
	mute.focus_mode = Control.FOCUS_NONE
	mute.add_theme_font_override("font", settings_small_font)
	mute.add_theme_font_size_override("font_size", 14)
	mute.add_theme_color_override("font_color", COL_SET_TEXT)
	mute.add_theme_stylebox_override("normal", _settings_button_style(COL_SET_BTN_FILL, COL_SET_BTN_EDGE))
	mute.add_theme_stylebox_override("hover", _settings_button_style(Color(0.20, 0.29, 0.23), Color(0.56, 0.80, 0.59)))
	mute.add_theme_stylebox_override("pressed", _settings_button_style(Color(0.11, 0.17, 0.13), Color(0.56, 0.80, 0.59)))
	mute.pressed.connect(func() -> void: _on_mute_pressed(is_bgm))
	parent.add_child(mute)
	if is_bgm:
		bgm_segs = segs
		bgm_pct = pct
		bgm_mute_btn = mute
	else:
		sfx_segs = segs
		sfx_pct = pct
		sfx_mute_btn = mute"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 뮤트 버튼 동작 + 갱신 함수
old = "func _on_level_pressed(is_bgm: bool, v: float) -> void:"
new = """func _refresh_mute_buttons() -> void:
	if bgm_mute_btn != null:
		bgm_mute_btn.text = "음소거" if GameState.bgm_volume > 0.0 else "소리 켜기"
	if sfx_mute_btn != null:
		sfx_mute_btn.text = "음소거" if GameState.sfx_volume > 0.0 else "소리 켜기"

func _on_mute_pressed(is_bgm: bool) -> void:
	if is_bgm:
		if GameState.bgm_volume > 0.0:
			GameState.bgm_saved_volume = GameState.bgm_volume
			_on_level_pressed(true, 0.0)
		else:
			_on_level_pressed(true, GameState.bgm_saved_volume)
	else:
		if GameState.sfx_volume > 0.0:
			GameState.sfx_saved_volume = GameState.sfx_volume
			_on_level_pressed(false, 0.0)
		else:
			_on_level_pressed(false, GameState.sfx_saved_volume)
	_refresh_mute_buttons()

func _on_level_pressed(is_bgm: bool, v: float) -> void:"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# _refresh_settings_ui 끝에 뮤트 버튼 갱신 추가
old = """		sfx_pct.text = "%d%%" % roundi(GameState.sfx_volume * 100.0)
	_refresh_fs_btn()"""
new = """		sfx_pct.text = "%d%%" % roundi(GameState.sfx_volume * 100.0)
	_refresh_mute_buttons()
	_refresh_fs_btn()"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("ok")
